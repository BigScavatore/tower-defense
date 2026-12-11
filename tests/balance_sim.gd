extends SceneTree
## Simulazione di bilanciamento: un "giocatore automatico" semplice gioca fino a N ondate
## e stampa l'andamento (soldi, vita Base, saldo, nemici passati).
## Uso: godot --headless --path . -s tests/balance_sim.gd -- [ondate] [settore]

var main: Node
var gs: Node
var bus: Node
var world: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var max_wave := int(args[0]) if args.size() > 0 else 15
	var pick: String = args[1] if args.size() > 1 else "south"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://savegame.json"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	gs = root.get_node("GameState")
	bus = root.get_node("EventBus")
	world = gs.world
	var stats = root.get_node("Stats")
	var leaked := [0]
	bus.enemy_reached_base.connect(func(_e): leaked[0] += 1)
	print("ondata | soldi | base | saldo | taglie | manut | munizioni+trasp | strutture | passati")
	while gs.wave <= max_wave and gs.phase != gs.Phase.GAMEOVER:
		if gs.pending_sector_choice:
			var opts = main.get_node("Systems/SectorSystem").options()
			var id = opts[0]["id"]
			for o in opts:
				if String(o["id"]) == pick:
					id = o["id"]
			bus.request_open_sector.emit(id)
		_plan()
		leaked[0] = 0
		Engine.time_scale = 3.0
		var w: int = gs.wave
		gs.start_wave()
		while gs.phase == gs.Phase.WAVE:
			await physics_frame
		Engine.time_scale = 1.0
		var h: Dictionary = stats.history.back() if not stats.history.is_empty() else {}
		var l: Dictionary = h.get("ledger", {})
		print("%6d | %5d | %4d | %5d | %6d | %5d | %15d | %9d | %d" % [w, gs.money, gs.base_health, h.get("operating", 0),
			l.get(&"taglie", 0), l.get(&"manutenzione", 0), l.get(&"munizioni", 0) + l.get(&"trasporto", 0),
			gs.structures.size(), leaked[0]])
		if args.size() > 2:
			for st in gs.structures:
				var lw = stats.last_wave(st.uid)
				if st.data.is_tower() and not lw.is_empty():
					var t = {}
					for k in lw["time"]:
						t[k] = int(lw["time"][k])
					print("     ", st.data.id, "#", st.uid, " k=", lw["kills"], " dmg=", int(lw["damage"]), " ", t, " pow=", st.powered, " dep=", st.in_depot_range)
	print("FINE: ondata ", gs.wave, " base ", gs.base_health, (" GAME OVER" if gs.phase == gs.Phase.GAMEOVER else ""))
	quit()


func _path_cells() -> Array:
	var out: Array = []
	for lane in world.map.active_lanes():
		for p in lane["points"]:
			out.append(p)
	return out


func _cells() -> Array:
	var out: Array = []
	for sid in world.map.open_sectors:
		var r: Rect2i = world.map.sectors[sid].rect
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				out.append(Vector2i(x, y))
	return out


func _coverage(c: Vector2i, rng: float, pts: Array) -> int:
	var p: Vector2 = world.map.cell_to_world(c)
	var n := 0
	for q in pts:
		if p.distance_to(q) <= rng * 64.0:
			n += 1
	return n


func _best_cell(d, pts: Array, need_power: bool, need_depot: bool) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_s := -1.0
	var Log = load("res://scripts/systems/logistics.gd")
	for c in _cells():
		if world.map.build_block_reason(c, d) != "":
			continue
		var s := float(_coverage(c, maxf(d.fire_range, 1.0), pts))
		# niente caselle attaccate al percorso (usura da contatto)
		var adj := false
		for q in pts:
			if world.map.cell_to_world(c).distance_to(q) < 68.0:
				adj = true
		if adj:
			s *= 0.6
		var center: Vector2 = world.map.cell_to_world(c)
		if need_power and not Log.nearest_power_node(center)["in_range"]:
			s *= 0.3
		if need_depot and d.uses_ammo() and not Log.nearest_depot(center)["in_range"]:
			s *= 0.3
		if s > best_s:
			best_s = s
			best = c
	return best


func _near_cell(d, target: Vector2, max_tiles: float) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := INF
	for c in _cells():
		if world.map.build_block_reason(c, d) != "":
			continue
		var dist: float = world.map.cell_to_world(c).distance_to(target)
		if dist <= max_tiles * 64.0 and dist < bd:
			bd = dist
			best = c
	return best


func _build(id: StringName, c: Vector2i) -> bool:
	var d = gs.defs[id]
	if c.x < 0 or not gs.can_afford(d.cost):
		return false
	world.place_structure(d, c)
	return true


func _plan() -> void:
	var pts := _path_cells()
	var Log = load("res://scripts/systems/logistics.gd")
	# riparazioni
	if gs.is_unlocked(&"wear"):
		for s in gs.structures:
			if s.data.category != 2 and s.health_pct() < 0.5:
				bus.request_repair.emit(s)
	# energia: collega le torri scollegate e copri il deficit
	if gs.is_unlocked(&"energy"):
		for s in gs.structures.duplicate():
			if s.data.energy_use > 0 and not s.powered:
				_build(&"generator", _near_cell(gs.defs[&"generator"], s.center(), 3.0))
				main.get_node("Systems/EnergySystem").recompute()
		var es = main.get_node("Systems/EnergySystem")
		es.recompute()
		for net in es.networks:
			if net["ratio"] < 0.95 and not net["consumers"].is_empty():
				_build(&"generator", _near_cell(gs.defs[&"generator"], net["consumers"][0].center(), 3.0))
				es.recompute()
	# munizioni: depositi per le torri fuori raggio, fabbrica per ogni deposito
	if gs.is_unlocked(&"ammo"):
		main.get_node("Systems/AmmoSystem").update_ranges()
		for s in gs.structures.duplicate():
			if s.data.uses_ammo() and not s.in_depot_range:
				_build(&"depot", _near_cell(gs.defs[&"depot"], s.center(), 3.0))
				main.get_node("Systems/AmmoSystem").update_ranges()
		for d in gs.structures.duplicate():
			if d.data.id == &"depot":
				var has := false
				for f in gs.structures:
					if f.data.is_factory() and f.center().distance_to(d.center()) <= f.data.factory_radius * 64.0:
						has = true
				if not has:
					_build(&"factory", _near_cell(gs.defs[&"factory"], d.center(), 2.0))
		# miniere sui giacimenti liberi
		for c in world.map.ore_cells:
			if gs.money > 150 and world.map.build_block_reason(c, gs.defs[&"mine"]) == "":
				_build(&"mine", c)
	# torri con i soldi rimasti (riserva per la manutenzione)
	var reserve: float = 10.0 + (main.get_node("Systems/EconomySystem").upkeep_total() if gs.is_unlocked(&"wear") else 0.0) * 0.5
	var flyers := 0
	var info = main.get_node("Systems/WaveSystem").build_wave(gs.wave)
	for x in info:
		if x["enemy"].flying:
			flyers += 1
	var aa: int = gs.structures.filter(func(s): return s.data.id == &"antiair").size()
	var n := 0
	while n < 10:
		n += 1
		var id: StringName = &"machinegun"
		var count: int = gs.structures.size()
		if flyers > 0 and aa < 1 + flyers / 5:
			id = &"antiair"
			aa += 1
		elif count % 3 == 0:
			id = &"cannon"
		elif gs.is_unlocked(&"energy") and count % 4 == 1:
			id = &"laser"
		var d = gs.defs[id]
		if gs.money - d.cost < reserve:
			break
		_build(id, _best_cell(d, pts, gs.is_unlocked(&"energy"), gs.is_unlocked(&"ammo")))
