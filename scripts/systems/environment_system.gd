extends Node
## Sistema Ambiente: acqua, falda e inquinamento per settore. Ispirato agli esperimenti di
## "La logica del fallimento" (Dörner): le scelte hanno effetti collaterali e ritardati.
##
## - Generatori, Laser e Fabbriche si raffreddano con l'acqua di una pozza entro il raggio;
##   senz'acqua si surriscaldano (rendimento ridotto).
## - Le pozze si ricaricano a ogni ondata in proporzione alla falda del settore.
## - Riempire una pozza libera una casella ma abbassa la falda e toglie un filtro naturale.
## - Consumare più acqua di quanta se ne ricarica abbassa la falda (sovrasfruttamento).
## - Miniere e Fabbriche inquinano; le pozze con acqua filtrano. Oltre una soglia l'acqua
##   corrode chi la usa; oltre un'altra i demoni che entrano dal settore mutano.
## Ogni effetto viene registrato insieme alle decisioni che l'hanno causato (Stats.consequences).

const AQUIFER_STEPS := [70.0, 40.0, 15.0]


func _ready() -> void:
	EventBus.request_fill_pond.connect(fill_pond)
	EventBus.structure_built.connect(_on_built)
	EventBus.structure_removed.connect(func(_s): call_deferred("update_cooling"))
	EventBus.prep_started.connect(_on_prep)
	EventBus.wave_ended.connect(_on_wave_ended)
	EventBus.sector_opened.connect(func(_id): init_state())
	call_deferred("init_state")


func _map() -> GameMap:
	return GameState.world.map


## Crea lo stato iniziale di pozze e settori (solo ciò che manca: compatibile col salvataggio).
func init_state() -> void:
	var b := GameState.balance
	for s in _map().sectors.values():
		if not GameState.env.has(s.id):
			GameState.env[s.id] = {"aquifer": 100.0, "pollution": 0.0, "flags": {}}
		for p in s.water:
			var c := Vector2i(p)
			if not GameState.ponds.has(c):
				GameState.ponds[c] = {"volume": b.pond_capacity, "filled": false}
	update_cooling()
	_map().repaint()


# --- raffreddamento --------------------------------------------------------------------------

## Pozza più piena entro il raggio di raffreddamento (o null se nessuna ha abbastanza acqua).
func pond_for(pos: Vector2, need: float) -> Variant:
	var r := GameState.balance.cooling_radius * GameMap.TILE
	var best: Variant = null
	var best_v := -1.0
	for c in GameState.ponds:
		var p: Dictionary = GameState.ponds[c]
		if p["filled"] or p["volume"] < need:
			continue
		if pos.distance_to(_map().cell_to_world(c)) <= r and p["volume"] > best_v:
			best = c
			best_v = p["volume"]
	return best


## Pozze (anche vuote o riempite) entro il raggio: servono per spiegare le cause.
func ponds_near(pos: Vector2) -> Array:
	var r := GameState.balance.cooling_radius * GameMap.TILE
	var out: Array = []
	for c in GameState.ponds:
		if pos.distance_to(_map().cell_to_world(c)) <= r:
			out.append(c)
	return out


func update_cooling() -> void:
	for s in GameState.structures:
		if s.data.water_use <= 0.0:
			continue
		var p = pond_for(s.center(), s.data.water_use)
		s.cooled = p != null
		s.cool_pond = p if p != null else Vector2i(-1, -1)


func _on_built(s: Node) -> void:
	var d: StructureData = s.data
	if GameState.loading:
		return
	if d.water_use > 0.0:
		Stats.log_decision("water", "costruito %s (consuma %d acqua a ondata)" % [Advisor.label(s), int(d.water_use)], s.sector,
			{"cell": [s.cell.x, s.cell.y]})
	if d.pollution > 0.0:
		Stats.log_decision("pollute", "costruita %s (inquina +%d a ondata)" % [Advisor.label(s), int(d.pollution)], s.sector)
	update_cooling()


func _on_prep(_w: int) -> void:
	update_cooling()
	if not GameState.is_unlocked(&"environment"):
		return
	# Surriscaldamenti: registra la catena di cause la prima volta che succede.
	for s in GameState.structures:
		if s.data.water_use <= 0.0:
			continue
		if s.cooled:
			s.set_meta("overheat_logged", false)
			continue
		if s.get_meta("overheat_logged", false):
			continue
		s.set_meta("overheat_logged", true)
		Stats.log_effect("%s surriscaldato: rendimento −%d%% finché non ha acqua." % [Advisor.label(s),
			int((1.0 - GameState.balance.overheat_efficiency) * 100)], s.sector, _overheat_causes(s))
	EventBus.environment_changed.emit()


func _overheat_causes(s: Structure) -> Array:
	var causes: Array = []
	var near := ponds_near(s.center())
	if near.is_empty():
		causes.append("nessuna pozza entro %s caselle" % StructureInfo._n(GameState.balance.cooling_radius))
	var filled_near := 0
	for c in near:
		var p: Dictionary = GameState.ponds[c]
		if p["filled"]:
			filled_near += 1
		elif p["volume"] < s.data.water_use:
			causes.append("la pozza (%d,%d) è quasi prosciugata" % [c.x, c.y])
	causes.append_array(Stats.decisions_for(s.sector, ["fill"], 2, func(e):
		var cc: Array = e.get("cell", [])
		return cc.size() == 2 and s.center().distance_to(_map().cell_to_world(Vector2i(cc[0], cc[1]))) <= GameState.balance.cooling_radius * GameMap.TILE))
	var aq: float = GameState.env.get(s.sector, {}).get("aquifer", 100.0)
	if aq < 70.0:
		causes.append("falda del settore al %d%%: le pozze si ricaricano poco" % int(aq))
	# chi consuma acqua dalle stesse pozze (vicino a questa struttura)
	var reach := GameState.balance.cooling_radius * 2.0 * GameMap.TILE
	causes.append_array(Stats.decisions_for(s.sector, ["water"], 2, func(e):
		var cc: Array = e.get("cell", [])
		return cc.size() == 2 and s.center().distance_to(_map().cell_to_world(Vector2i(cc[0], cc[1]))) <= reach))
	return causes.slice(0, 5)


# --- azione: riempire una pozza ----------------------------------------------------------------

func fill_pond(cell: Vector2i) -> void:
	var p: Dictionary = GameState.ponds.get(cell, {})
	var b := GameState.balance
	if p.is_empty() or p["filled"] or not GameState.can_afford(b.fill_pond_cost):
		return
	var sector := _map().sector_of(cell)
	if not _map().is_open(cell) or _map().structure_at(cell) != null:
		return
	GameState.spend(b.fill_pond_cost, &"bonifiche")
	p["filled"] = true
	p["volume"] = 0.0
	var e: Dictionary = GameState.env[sector]
	e["aquifer"] = maxf(e["aquifer"] - b.fill_aquifer_loss, 0.0)
	Stats.log_decision("fill", "riempita la pozza (%d,%d) per costruire (falda −%d%%)" % [cell.x, cell.y, int(b.fill_aquifer_loss)],
		sector, {"cell": [cell.x, cell.y]})
	_check_aquifer(sector)
	update_cooling()
	_map().repaint()
	EventBus.environment_changed.emit()
	EventBus.terrain_selected.emit(Vector2i(-1, -1))


# --- dinamica di fine ondata -----------------------------------------------------------------

func _on_wave_ended(_w: int) -> void:
	var b := GameState.balance
	var demand := {}    # settore -> acqua consumata
	var unlocked := GameState.is_unlocked(&"environment")
	# 1. consumo d'acqua e corrosione
	if unlocked:
		for s in GameState.structures:
			if s.data.water_use <= 0.0 or not s.cooled or not s.is_working():
				continue
			var c: Vector2i = s.cool_pond
			if not GameState.ponds.has(c):
				continue
			var p: Dictionary = GameState.ponds[c]
			p["volume"] = maxf(p["volume"] - s.data.water_use, 0.0)
			var sec: StringName = _map().water_cells.get(c, s.sector)
			demand[sec] = demand.get(sec, 0.0) + s.data.water_use
			if GameState.env[sec]["pollution"] >= b.polluted_threshold and GameState.is_unlocked(&"wear"):
				s.health = maxf(s.health - b.corrosion_wear, 0.0)
				if not s.get_meta("corrosion_logged", false):
					s.set_meta("corrosion_logged", true)
					Stats.log_effect("%s corroso dall'acqua inquinata (−%d stato a ondata)." % [Advisor.label(s), int(b.corrosion_wear)],
						sec, ["inquinamento del settore %d (soglia %d)" % [int(GameState.env[sec]["pollution"]), int(b.polluted_threshold)]]
						+ Stats.decisions_for(sec, ["pollute", "fill"], 3))
	# 2. ricarica delle pozze dalla falda, sovrasfruttamento
	for sec in GameState.env:
		var e: Dictionary = GameState.env[sec]
		var recharge_total := 0.0
		for c in GameState.ponds:
			if _map().water_cells.get(c) != sec:
				continue
			var p: Dictionary = GameState.ponds[c]
			if p["filled"]:
				continue
			var was_ok: bool = p["volume"] >= b.pond_capacity * 0.15
			var add: float = b.pond_recharge * e["aquifer"] / 100.0
			p["volume"] = minf(p["volume"] + add, b.pond_capacity)
			recharge_total += add
			if was_ok and p["volume"] < b.pond_capacity * 0.15 and unlocked:
				Stats.log_effect("La pozza (%d,%d) si è prosciugata." % [c.x, c.y], sec,
					["consumo d'acqua del settore %d a ondata, ricarica %d" % [int(demand.get(sec, 0.0)), int(recharge_total)]]
					+ Stats.decisions_for(sec, ["water", "fill"], 3))
		var over: float = demand.get(sec, 0.0) - recharge_total
		if over > 0.0:
			e["aquifer"] = maxf(e["aquifer"] - over * b.overdraw_aquifer_factor, 0.0)
		elif unlocked:
			e["aquifer"] = minf(e["aquifer"] + b.aquifer_regen, 100.0)
		_check_aquifer(sec, demand.get(sec, 0.0), recharge_total)
	# 3. inquinamento
	for s in GameState.structures:
		if s.data.pollution > 0.0 and s.is_working():
			GameState.env[s.sector]["pollution"] += s.data.pollution
	for sec in GameState.env:
		var e: Dictionary = GameState.env[sec]
		var healthy := 0
		for c in GameState.ponds:
			if _map().water_cells.get(c) == sec and not GameState.ponds[c]["filled"] and GameState.ponds[c]["volume"] >= b.pond_capacity * 0.3:
				healthy += 1
		e["pollution"] = clampf(e["pollution"] - b.pollution_decay - b.pond_filter * healthy, 0.0, 100.0)
		_check_pollution(sec, healthy)
	update_cooling()
	_map().repaint()
	EventBus.environment_changed.emit()


func _flag(sec: StringName, key: String) -> bool:
	var f: Dictionary = GameState.env[sec]["flags"]
	if f.get(key, false):
		return false
	f[key] = true
	return true


func _sector_name(sec: StringName) -> String:
	return _map().sectors[sec].display_name if _map().sectors.has(sec) else String(sec)


func _check_aquifer(sec: StringName, demand := 0.0, recharge := 0.0) -> void:
	var aq: float = GameState.env[sec]["aquifer"]
	for step in AQUIFER_STEPS:
		if aq < step and _flag(sec, "aq%d" % int(step)):
			var causes: Array = Stats.decisions_for(sec, ["fill"], 3)
			if demand > recharge:
				causes.push_front("sovrasfruttamento: consumate %d unità d'acqua contro %d di ricarica" % [int(demand), int(recharge)])
			Stats.log_effect("Falda di %s scesa sotto il %d%%: le pozze si ricaricano più lentamente." % [_sector_name(sec), int(step)],
				sec, causes)


func _check_pollution(sec: StringName, healthy: int) -> void:
	var b := GameState.balance
	var pol: float = GameState.env[sec]["pollution"]
	var causes: Array = Stats.decisions_for(sec, ["pollute"], 3)
	var fills := Stats.decisions_for(sec, ["fill"], 2)
	if not fills.is_empty():
		causes.append("meno pozze a filtrare (%d con acqua)" % healthy)
		causes.append_array(fills)
	if pol >= b.polluted_threshold and _flag(sec, "polluted"):
		Stats.log_effect("L'acqua di %s è inquinata: corrode le strutture che la usano." % _sector_name(sec), sec, causes)
	if pol >= b.mutation_threshold and _flag(sec, "mutation"):
		Stats.log_effect("I demoni che entrano da %s mutano nel veleno: vita +%d%% e oltre." % [_sector_name(sec),
			int(maxf(pol - b.mutation_threshold, 1.0) * b.mutation_hp_per_point * 100)], sec, causes)
