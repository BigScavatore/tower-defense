extends Node
## Registro statistiche: libro dei conti per voce, scheda di ogni struttura, storico per ondata.

const INCOME_KEYS := [&"taglie", &"miniere"]
const EXPENSE_KEYS := [&"manutenzione", &"munizioni", &"trasporto", &"riparazioni"]
const INVEST_KEYS := [&"costruzione", &"rimborsi", &"bonifiche"]
const KEY_NAMES := {
	&"taglie": "Taglie", &"miniere": "Trivelle", &"manutenzione": "Manutenzione",
	&"munizioni": "Munizioni", &"trasporto": "Trasporto", &"riparazioni": "Riparazioni",
	&"costruzione": "Costruzioni", &"rimborsi": "Rimborsi demolizioni", &"bonifiche": "Ghiaccio spianato",
}

## voce -> importo, per il periodo in corso (entrate positive, uscite negative).
var ledger: Dictionary = {}
## Conti dell'ultima ondata chiusa.
var last_ledger: Dictionary = {}
## Storico globale: [{wave, ledger, operating, income, costs}]
var history: Array = []
## uid -> scheda della struttura
var records: Dictionary = {}
## Mappa di calore: tipo ("pass", "death", "breach") -> {Vector2i: valore}
var heat: Dictionary = {"pass": {}, "death": {}, "breach": {}}
## Registro delle conseguenze: decisioni ed effetti a lungo termine, in ordine di tempo.
## {id, wave, kind ("decision"/"effect"), cat, text, sector, causes: [testi]}
var consequences: Array = []
var _next_cons := 1


func _ready() -> void:
	EventBus.enemy_damaged.connect(_on_enemy_damaged)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.structure_built.connect(_on_structure_built)
	EventBus.structure_removed.connect(func(s): record(s.uid)["removed"] = true)
	# Il periodo contabile di un'ondata comprende la sua preparazione e la manutenzione finale.
	EventBus.wave_closed.connect(_on_wave_closed)


func reset() -> void:
	last_ledger.clear()
	ledger.clear()
	history.clear()
	records.clear()
	heat = {"pass": {}, "death": {}, "breach": {}}
	consequences = []
	_next_cons = 1


func record(uid: int) -> Dictionary:
	if not records.has(uid):
		records[uid] = {"damage": 0.0, "kills": 0, "spent": 0.0, "time": {}, "energy": 0.0,
			"ammo": 0.0, "ammo_money": 0.0, "money": {}, "history": [], "prev": {},
			"def": "", "built_wave": 0, "removed": false}
	return records[uid]


func _on_structure_built(s: Node) -> void:
	var r := record(s.uid)
	r["def"] = String(s.data.id)
	if r["built_wave"] == 0:
		r["built_wave"] = GameState.wave


func record_money(category: StringName, amount: float, uid := 0) -> void:
	ledger[category] = ledger.get(category, 0.0) + amount
	if uid != 0:
		var r := record(uid)
		r["money"][category] = r["money"].get(category, 0.0) + amount
		if amount < 0.0:
			r["spent"] += -amount


## Tempo passato da una torre in ciascuno stato (attiva / energia / munizioni / bersagli / ferma).
func add_time(uid: int, reason: StringName, dt: float) -> void:
	var t: Dictionary = record(uid)["time"]
	t[reason] = t.get(reason, 0.0) + dt


func add_energy(uid: int, amount: float) -> void:
	record(uid)["energy"] += amount


func add_ammo(uid: int, amount: float) -> void:
	record(uid)["ammo"] += amount


## Costo delle munizioni ricevute da una torre (pagato dalla fabbrica, attribuito alla torre).
func add_ammo_money(uid: int, amount: float) -> void:
	record(uid)["ammo_money"] += amount


## Costo totale attribuito a una struttura: costruzione, manutenzione, riparazioni, trasporto,
## munizioni ricevute (e, per le fabbriche, munizioni prodotte).
func total_cost(uid: int) -> float:
	var r := record(uid)
	return r["spent"] + r["ammo_money"]


## Costo per uccisione; INF se nessuna uccisione.
func cost_per_kill(uid: int) -> float:
	var r := record(uid)
	return total_cost(uid) / r["kills"] if r["kills"] > 0 else INF


func upkeep_paid(uid: int) -> float:
	return -record(uid)["money"].get(&"manutenzione", 0.0)


func _on_enemy_damaged(_enemy: Node, source: Node, amount: float) -> void:
	if source != null and is_instance_valid(source) and "uid" in source:
		record(source.uid)["damage"] += amount


func _on_enemy_killed(_enemy: Node, killer: Node) -> void:
	if killer != null and is_instance_valid(killer) and "uid" in killer:
		record(killer.uid)["kills"] += 1


# --- chiusura ondata e storico ------------------------------------------------

func _totals(uid: int) -> Dictionary:
	var r := record(uid)
	return {"damage": r["damage"], "kills": r["kills"], "cost": total_cost(uid), "time": r["time"].duplicate(),
		"ammo": r["ammo"], "energy": r["energy"], "upkeep": upkeep_paid(uid)}


func _on_wave_closed(w: int) -> void:
	for uid in records:
		var r: Dictionary = records[uid]
		if r["removed"] and r["prev"].get("closed", false):
			continue
		var now := _totals(uid)
		var prev: Dictionary = r["prev"]
		var dtime := {}
		for k in now["time"]:
			dtime[k] = now["time"][k] - prev.get("time", {}).get(k, 0.0)
		r["history"].append({"wave": w, "damage": now["damage"] - prev.get("damage", 0.0),
			"kills": now["kills"] - prev.get("kills", 0), "cost": now["cost"] - prev.get("cost", 0.0),
			"time": dtime, "ammo": now["ammo"] - prev.get("ammo", 0.0),
			"energy": now["energy"] - prev.get("energy", 0.0), "upkeep": now["upkeep"] - prev.get("upkeep", 0.0)})
		now["closed"] = r["removed"]
		r["prev"] = now
	var income := 0.0
	var costs := 0.0
	for k in ledger:
		if k in INVEST_KEYS:
			continue
		if ledger[k] > 0:
			income += ledger[k]
		else:
			costs += -ledger[k]
	history.append({"wave": w, "ledger": ledger.duplicate(), "operating": operating_balance(ledger),
		"income": income, "costs": costs})
	last_ledger = ledger.duplicate()
	ledger.clear()


## Dati dell'ultima ondata chiusa per una struttura (vuoto se non c'era).
func last_wave(uid: int) -> Dictionary:
	var h: Array = record(uid)["history"]
	if h.is_empty() or history.is_empty() or h.back()["wave"] != history.back()["wave"]:
		return {}
	return h.back()


## Saldo operativo di un libro dei conti (escluse costruzioni e rimborsi, che sono investimenti).
static func operating_balance(l: Dictionary) -> float:
	var t := 0.0
	for k in l:
		if not k in INVEST_KEYS:
			t += l[k]
	return t


## % di tempo inattivo e motivo principale da un dizionario di tempi.
static func idle_from_time(t: Dictionary) -> Array:
	var total := 0.0
	for k in t:
		total += t[k]
	if total <= 0.0:
		return [0.0, &""]
	var idle := 0.0
	var worst: StringName = &""
	var worst_v := 0.0
	for k in t:
		if k == &"attiva":
			continue
		idle += t[k]
		if t[k] > worst_v:
			worst_v = t[k]
			worst = k
	return [idle / total, worst]


# --- registro delle conseguenze ----------------------------------------------------------

## Registra una decisione che potrà avere effetti a lungo termine (cat: "fill", "pollute", "water").
func log_decision(cat: String, text: String, sector: StringName, extra := {}) -> void:
	var e := {"id": _next_cons, "wave": GameState.wave, "kind": "decision", "cat": cat, "text": text,
		"sector": String(sector), "causes": []}
	e.merge(extra)
	_next_cons += 1
	consequences.append(e)


## Registra un effetto con le decisioni che l'hanno causato.
func log_effect(text: String, sector: StringName, causes: Array) -> Dictionary:
	var e := {"id": _next_cons, "wave": GameState.wave, "kind": "effect", "cat": "", "text": text,
		"sector": String(sector), "causes": causes}
	_next_cons += 1
	consequences.append(e)
	EventBus.consequence_logged.emit(e)
	return e


## Le decisioni più recenti di certe categorie in un settore, come testo "Ondata N: ...".
func decisions_for(sector: StringName, cats: Array, max_n := 3, filter := Callable()) -> Array:
	var out: Array = []
	for i in range(consequences.size() - 1, -1, -1):
		var e: Dictionary = consequences[i]
		if e["kind"] != "decision" or e["sector"] != String(sector) or not e["cat"] in cats:
			continue
		if filter.is_valid() and not filter.call(e):
			continue
		out.append("Ondata %d: %s" % [e["wave"], e["text"]])
		if out.size() >= max_n:
			break
	return out
