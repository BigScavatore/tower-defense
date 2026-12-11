extends Node
## Registro statistiche: libro dei conti per voce e scheda di ogni struttura.

## voce -> importo, per l'ondata in corso (entrate positive, uscite negative).
var ledger: Dictionary = {}
## Conti dell'ultima ondata chiusa (per previsioni e rapporto).
var last_ledger: Dictionary = {}
## uid -> scheda della struttura
var records: Dictionary = {}


func _ready() -> void:
	EventBus.enemy_damaged.connect(_on_enemy_damaged)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	# Il periodo contabile di un'ondata comprende la sua preparazione e la manutenzione finale.
	EventBus.wave_closed.connect(_on_wave_closed)


func _on_wave_closed(_w: int) -> void:
	last_ledger = ledger.duplicate()
	ledger.clear()


## Saldo operativo di un libro dei conti (escluse costruzioni e rimborsi, che sono investimenti).
static func operating_balance(l: Dictionary) -> float:
	var t := 0.0
	for k in l:
		if k != &"costruzione" and k != &"rimborsi":
			t += l[k]
	return t


func reset() -> void:
	last_ledger.clear()
	ledger.clear()
	records.clear()


func record(uid: int) -> Dictionary:
	if not records.has(uid):
		records[uid] = {"damage": 0.0, "kills": 0, "spent": 0.0, "time": {}, "energy": 0.0, "ammo": 0.0, "ammo_money": 0.0, "money": {}}
	return records[uid]


func record_money(category: StringName, amount: float, uid := 0) -> void:
	ledger[category] = ledger.get(category, 0.0) + amount
	if uid != 0:
		var r := record(uid)
		r["money"][category] = r["money"].get(category, 0.0) + amount
		if amount < 0.0:
			r["spent"] += -amount


func _on_enemy_damaged(_enemy: Node, source: Node, amount: float) -> void:
	if source != null and is_instance_valid(source) and "uid" in source:
		record(source.uid)["damage"] += amount


func _on_enemy_killed(_enemy: Node, killer: Node) -> void:
	if killer != null and is_instance_valid(killer) and "uid" in killer:
		record(killer.uid)["kills"] += 1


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
