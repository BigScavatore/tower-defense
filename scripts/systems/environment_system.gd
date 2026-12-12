extends Node
## Sistema Ambiente degli asteroidi. Ispirato agli esperimenti de "La logica del fallimento"
## (Dörner): poche variabili collegate, con effetti collaterali, ritardati e non lineari.
##
## GHIACCIO (internamente: "ponds", "aquifer")
## - Reattori, Fregate laser e Fonderie si raffreddano col ghiaccio di una lastra entro il raggio;
##   senza ghiaccio si surriscaldano (rendimento ridotto).
## - Le lastre si riformano a ogni ondata in proporzione alla riserva del nucleo dell'asteroide.
## - Spianare una lastra libera una casella, ma abbassa la riserva e la stabilità.
## - Consumare più ghiaccio di quanto se ne riforma abbassa la riserva (sovrasfruttamento).
## DETRITI ORBITALI (internamente: "pollution")
## - Li lasciano Trivelle, Fonderie e i demoni distrutti (di più se esplosi dalla Cannoniera).
## - Le Fregate laser li vaporizzano. Oltre una soglia si moltiplicano da soli (effetto Kessler).
## - Oltre una soglia i micrometeoriti danneggiano tutte le strutture; oltre un'altra i demoni
##   si corazzano con i rottami (più vita).
## STABILITÀ dell'asteroide
## - Le Trivelle (e lo spianamento del ghiaccio) la consumano; riposa se non si trivella.
## - Sotto una soglia ci sono scosse che danneggiano strutture a caso; sotto un'altra si aprono
##   fratture permanenti, che inghiottono ciò che c'è sopra.
## Ogni effetto viene registrato con le decisioni che l'hanno causato (Stats.consequences).

const RESERVE_STEPS := [70.0, 40.0, 15.0]


func _ready() -> void:
	EventBus.request_fill_pond.connect(fill_pond)
	EventBus.structure_built.connect(_on_built)
	EventBus.structure_removed.connect(func(_s): call_deferred("update_cooling"))
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.prep_started.connect(_on_prep)
	EventBus.wave_ended.connect(_on_wave_ended)
	EventBus.sector_opened.connect(func(_id): init_state())
	call_deferred("init_state")


func _map() -> GameMap:
	return GameState.world.map


func _sector_name(sec: StringName) -> String:
	return _map().sectors[sec].display_name if _map().sectors.has(sec) else String(sec)


## Crea lo stato iniziale di lastre e asteroidi (solo ciò che manca: compatibile col salvataggio).
func init_state() -> void:
	var b := GameState.balance
	for s in _map().sectors.values():
		if not GameState.env.has(s.id):
			GameState.env[s.id] = {"aquifer": 100.0, "pollution": 0.0, "stability": 100.0, "flags": {}}
		GameState.env[s.id].merge({"stability": 100.0}, false)
		for p in s.water:
			var c := Vector2i(p)
			if not GameState.ponds.has(c):
				GameState.ponds[c] = {"volume": b.pond_capacity, "filled": false}
	update_cooling()
	_map().repaint()


# --- raffreddamento --------------------------------------------------------------------------

## Lastra di ghiaccio più piena entro il raggio di raffreddamento (o null se nessuna basta).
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


## Lastre (anche esaurite o spianate) entro il raggio: servono per spiegare le cause.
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


# --- decisioni ---------------------------------------------------------------------------------

func _on_built(s: Node) -> void:
	var d: StructureData = s.data
	if GameState.loading:
		return
	var cell := {"cell": [s.cell.x, s.cell.y]}
	if d.water_use > 0.0:
		Stats.log_decision("water", "costruito %s (consuma %d di ghiaccio a ondata)" % [Advisor.label(s), int(d.water_use)], s.sector, cell)
	if d.pollution > 0.0:
		Stats.log_decision("pollute", "costruito %s (detriti +%d a ondata)" % [Advisor.label(s), int(d.pollution)], s.sector, cell)
	if d.splash_radius > 0.0:
		Stats.log_decision("pollute", "costruita %s (le esplosioni lasciano detriti)" % Advisor.label(s), s.sector, cell)
	if d.id == &"mine":
		Stats.log_decision("drill", "costruita %s (stabilità −%d a ondata)" % [Advisor.label(s), int(GameState.balance.drill_instability)], s.sector, cell)
	update_cooling()


func _on_enemy_killed(enemy: Node, killer: Node) -> void:
	var b := GameState.balance
	var sec := _map().sector_of(_map().world_to_cell(enemy.position))
	if sec == &"" or not GameState.env.has(sec):
		return
	var explosive: bool = killer != null and is_instance_valid(killer) and "data" in killer and killer.data.splash_radius > 0.0
	GameState.env[sec]["pollution"] = minf(GameState.env[sec]["pollution"] + (b.explosive_kill_debris if explosive else b.kill_debris), 100.0)


## Spiana una lastra di ghiaccio: la casella diventa una piattaforma costruibile.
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
	e["stability"] = maxf(e["stability"] - b.fill_instability, 0.0)
	Stats.log_decision("fill", "spianata la lastra di ghiaccio (%d,%d) per costruire (riserva −%d%%)" % [cell.x, cell.y, int(b.fill_aquifer_loss)],
		sector, {"cell": [cell.x, cell.y]})
	_check_reserve(sector)
	update_cooling()
	_map().repaint()
	EventBus.environment_changed.emit()
	EventBus.terrain_selected.emit(Vector2i(-1, -1))


# --- inizio della preparazione: surriscaldamenti ------------------------------------------

func _on_prep(_w: int) -> void:
	update_cooling()
	if not GameState.is_unlocked(&"environment"):
		return
	for s in GameState.structures:
		if s.data.water_use <= 0.0:
			continue
		if s.cooled:
			s.set_meta("overheat_logged", false)
			continue
		if s.get_meta("overheat_logged", false):
			continue
		s.set_meta("overheat_logged", true)
		Stats.log_effect("%s surriscaldato: rendimento −%d%% finché non ha ghiaccio." % [Advisor.label(s),
			int((1.0 - GameState.balance.overheat_efficiency) * 100)], s.sector, _overheat_causes(s))
	EventBus.environment_changed.emit()


func _near_filter(s: Structure, reach: float) -> Callable:
	return func(e):
		var cc: Array = e.get("cell", [])
		return cc.size() == 2 and s.center().distance_to(_map().cell_to_world(Vector2i(cc[0], cc[1]))) <= reach


func _overheat_causes(s: Structure) -> Array:
	var causes: Array = []
	var b := GameState.balance
	var near := ponds_near(s.center())
	if near.is_empty():
		causes.append("nessuna lastra di ghiaccio entro %s caselle" % StructureInfo._n(b.cooling_radius))
	for c in near:
		var p: Dictionary = GameState.ponds[c]
		if not p["filled"] and p["volume"] < s.data.water_use:
			causes.append("la lastra (%d,%d) è quasi esaurita" % [c.x, c.y])
	causes.append_array(Stats.decisions_for(s.sector, ["fill"], 2, _near_filter(s, b.cooling_radius * GameMap.TILE)))
	var aq: float = GameState.env.get(s.sector, {}).get("aquifer", 100.0)
	if aq < 70.0:
		causes.append("riserva di ghiaccio dell'asteroide al %d%%: il ghiaccio si riforma piano" % int(aq))
	causes.append_array(Stats.decisions_for(s.sector, ["water"], 2, _near_filter(s, b.cooling_radius * 2.0 * GameMap.TILE)))
	return causes.slice(0, 5)


# --- fine ondata: la dinamica dell'ambiente ---------------------------------------------------

func _on_wave_ended(_w: int) -> void:
	var b := GameState.balance
	var demand := {}
	var unlocked := GameState.is_unlocked(&"environment")
	# 1. consumo di ghiaccio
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
	# 2. il ghiaccio si riforma dalla riserva; sovrasfruttamento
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
				Stats.log_effect("La lastra di ghiaccio (%d,%d) si è esaurita." % [c.x, c.y], sec,
					["consumo di ghiaccio dell'asteroide %d a ondata, ne riforma %d" % [int(demand.get(sec, 0.0)), int(recharge_total)]]
					+ Stats.decisions_for(sec, ["water", "fill"], 3))
		var over: float = demand.get(sec, 0.0) - recharge_total
		if over > 0.0:
			e["aquifer"] = maxf(e["aquifer"] - over * b.overdraw_aquifer_factor, 0.0)
		elif unlocked:
			e["aquifer"] = minf(e["aquifer"] + b.aquifer_regen, 100.0)
		_check_reserve(sec, demand.get(sec, 0.0), recharge_total)
	# 3. detriti orbitali: sorgenti, pulizia dei laser, effetto Kessler
	var drills := {}
	for s in GameState.structures:
		if not s.is_working():
			continue
		if s.data.pollution > 0.0:
			GameState.env[s.sector]["pollution"] += s.data.pollution
		if s.data.id == &"laser" and s.powered:
			GameState.env[s.sector]["pollution"] -= b.laser_debris_clean
		if s.data.id == &"mine":
			drills[s.sector] = drills.get(s.sector, 0) + 1
	for sec in GameState.env:
		var e: Dictionary = GameState.env[sec]
		var deb: float = maxf(e["pollution"] - b.pollution_decay, 0.0)
		if deb >= b.kessler_threshold:
			deb *= 1.0 + b.kessler_growth
			if _flag(sec, "kessler"):
				Stats.log_effect("Effetto Kessler attorno a %s: i detriti si scontrano e si moltiplicano da soli." % _sector_name(sec),
					sec, ["detriti oltre %d" % int(b.kessler_threshold)] + Stats.decisions_for(sec, ["pollute"], 3))
		e["pollution"] = clampf(deb, 0.0, 100.0)
		_check_debris(sec)
	# 4. stabilità dell'asteroide: trivelle, scosse, fratture
	for sec in GameState.env:
		var e: Dictionary = GameState.env[sec]
		var n: int = drills.get(sec, 0)
		if n > 0:
			e["stability"] = maxf(e["stability"] - b.drill_instability * n, 0.0)
		else:
			e["stability"] = minf(e["stability"] + b.stability_regen, 100.0)
		_stability_effects(sec)
	# 5. micrometeoriti sulle strutture dei settori pieni di detriti
	if GameState.is_unlocked(&"wear"):
		for s in GameState.structures:
			var e: Dictionary = GameState.env.get(s.sector, {})
			if s.data.category != StructureData.Category.BASE and e.get("pollution", 0.0) >= b.polluted_threshold:
				s.health = maxf(s.health - b.corrosion_wear, 0.0)
	update_cooling()
	_map().repaint()
	EventBus.environment_changed.emit()


func _flag(sec: StringName, key: String) -> bool:
	var f: Dictionary = GameState.env[sec]["flags"]
	if f.get(key, false):
		return false
	f[key] = true
	return true


func _check_reserve(sec: StringName, demand := 0.0, recharge := 0.0) -> void:
	var aq: float = GameState.env[sec]["aquifer"]
	for step in RESERVE_STEPS:
		if aq < step and _flag(sec, "aq%d" % int(step)):
			var causes: Array = Stats.decisions_for(sec, ["fill"], 3)
			if demand > recharge:
				causes.push_front("sovrasfruttamento: consumate %d unità di ghiaccio, se ne sono riformate %d" % [int(demand), int(recharge)])
			Stats.log_effect("Riserva di ghiaccio di %s sotto il %d%%: le lastre si riformano più lentamente." % [_sector_name(sec), int(step)],
				sec, causes)


func _check_debris(sec: StringName) -> void:
	var b := GameState.balance
	var deb: float = GameState.env[sec]["pollution"]
	var causes: Array = Stats.decisions_for(sec, ["pollute"], 3)
	var lasers := GameState.structures.filter(func(s): return s.sector == sec and s.data.id == &"laser").size()
	if lasers == 0:
		causes.append("nessuna Fregata laser a ripulire l'orbita")
	if deb >= b.polluted_threshold and _flag(sec, "polluted"):
		Stats.log_effect("Orbita di %s piena di detriti: i micrometeoriti danneggiano le strutture." % _sector_name(sec), sec, causes)
	if deb >= b.mutation_threshold and _flag(sec, "mutation"):
		Stats.log_effect("I demoni che arrivano da %s si corazzano con i rottami: più vita." % _sector_name(sec), sec, causes)


func _stability_effects(sec: StringName) -> void:
	var b := GameState.balance
	var e: Dictionary = GameState.env[sec]
	var st: float = e["stability"]
	if st >= b.tremor_threshold or not _map().is_open(Vector2i(_map().sectors[sec].rect.get_center())):
		return
	var causes: Array = Stats.decisions_for(sec, ["drill", "fill"], 3)
	causes.push_front("stabilità di %s al %d%%" % [_sector_name(sec), int(st)])
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.wave * 101 + String(sec).hash()
	# scosse: strutture a caso danneggiate
	var pool: Array = GameState.structures.filter(func(s): return s.sector == sec and s.data.category != StructureData.Category.BASE)
	var hit_names: Array = []
	for i in b.tremor_hits:
		if pool.is_empty():
			break
		var s: Structure = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		s.health = maxf(s.health - b.tremor_damage, 0.0)
		hit_names.append(Advisor.label(s))
	if not hit_names.is_empty():
		Stats.log_effect("Scossa su %s: danneggiati %s." % [_sector_name(sec), ", ".join(hit_names)], sec, causes)
	# fratture permanenti
	if st < b.fracture_threshold:
		var map := _map()
		var r: Rect2i = map.sectors[sec].rect
		var cands: Array = []
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				if map.space_cells.has(c) or map.path_cells.has(c) or map.water_cells.has(c) or map.ore_cells.has(c) or map.cracks.has(c):
					continue
				var occ = map.structure_at(c)
				if occ != null and occ.data.category == StructureData.Category.BASE:
					continue
				cands.append(c)
		if not cands.is_empty():
			var c: Vector2i = cands[rng.randi_range(0, cands.size() - 1)]
			var lost := ""
			var occ = map.structure_at(c)
			if occ != null:
				lost = " e ha inghiottito %s" % Advisor.label(occ)
				GameState.world.remove_structure(occ)
			map.cracks[c] = true
			Stats.log_effect("Si è aperta una frattura su %s in (%d,%d)%s." % [_sector_name(sec), c.x, c.y, lost], sec, causes)
