extends SceneTree
## Test automatico: avvia la scena principale, costruisce qualche torre e gioca alcune ondate.
## Uso: godot --headless --path . -s tests/smoke_test.gd

var main: Node
var failures := 0


func _initialize() -> void:
	_run()


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		failures += 1
		printerr("  FAIL ", msg)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func play_wave(max_frames := 20000) -> void:
	var gs = root.get_node("GameState")
	gs.start_wave()
	var f := 0
	while gs.phase == gs.Phase.WAVE and f < max_frames:
		await physics_frame
		f += 1


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(5)
	var gs = root.get_node("GameState")
	var Stats = root.get_node("Stats")
	var world = gs.world
	Engine.time_scale = 4.0
	check(world != null, "mondo creato")
	check(world.base != null, "Base piazzata")
	var mg = gs.defs[&"machinegun"]
	var placed := 0
	for c in [Vector2i(20, 16), Vector2i(20, 18), Vector2i(17, 19), Vector2i(22, 20)]:
		if world.map.build_block_reason(c, mg) == "" and gs.can_afford(mg.cost):
			world.place_structure(mg, c)
			placed += 1
	check(placed >= 3, "piazzate %d mitragliere" % placed)
	check(world.map.build_block_reason(Vector2i(18, 15), mg) != "", "percorso non costruibile")
	var bus = root.get_node("EventBus")
	var ctrl = main
	bus.request_mode.emit(1, null)
	check(ctrl.mode == 1, "modalità Costruisci")
	bus.request_mode.emit(3, null)
	check(ctrl.mode == 3, "modalità Demolisci")
	bus.request_mode.emit(0, null)
	var victim = world.map.structure_at(Vector2i(17, 19))
	if victim:
		var m0: float = gs.money
		bus.request_demolish.emit(victim)
		await frames(2)
		check(gs.money > m0 and world.map.structure_at(Vector2i(17, 19)) == null, "demolizione con rimborso")
		world.place_structure(mg, Vector2i(17, 19))
	gs.base_health = 999
	var money_before: float = gs.money
	gs.start_wave()
	await frames(30)
	bus.request_pause.emit(true)
	check(paused, "pausa attiva")
	bus.request_pause.emit(false)
	bus.request_speed.emit(3)
	check(Engine.time_scale == 3.0, "velocità x3")
	while gs.phase == gs.Phase.WAVE:
		await physics_frame
	check(gs.wave == 2, "ondata 1 completata (ora prossima = %d)" % gs.wave)
	check(gs.money > money_before, "taglie incassate (%d -> %d)" % [money_before, gs.money])
	await play_wave()
	await play_wave()
	# --- energia ---
	var gen = gs.defs[&"generator"]
	var laser = gs.defs[&"laser"]
	gs.money += 1000
	var far := Vector2i(29, 21)
	var l1 = world.place_structure(laser, far)
	await frames(20)
	check(not l1.powered, "laser lontano dalla rete: non collegato")
	var g1 = world.place_structure(gen, Vector2i(29, 22))
	await frames(20)
	check(l1.powered and l1.energy_ratio > 0.99, "laser collegato al generatore (%.2f)" % l1.energy_ratio)
	var lasers := [l1]
	for c in [Vector2i(30, 21), Vector2i(30, 22), Vector2i(28, 22)]:
		lasers.append(world.place_structure(laser, c))
	await frames(20)
	check(l1.energy_ratio < 0.99 and l1.energy_ratio > 0.3, "domanda > offerta: cadenza ridotta (%.2f)" % l1.energy_ratio)
	var p1 = world.place_structure(gs.defs[&"pylon"], Vector2i(26, 21))
	await frames(20)
	var mgx = world.place_structure(mg, Vector2i(26, 23))
	await frames(20)
	check(mgx.powered, "mitragliera collegata tramite traliccio")
	# --- munizioni ---
	var cn = world.place_structure(gs.defs[&"cannon"], Vector2i(17, 14))
	await frames(10)
	check(not cn.in_depot_range, "cannone lontano: fuori dal raggio dei depositi")
	var dp = world.place_structure(gs.defs[&"depot"], Vector2i(17, 16))
	var fc = world.place_structure(gs.defs[&"factory"], Vector2i(19, 16))
	await frames(10)
	check(cn.in_depot_range, "cannone nel raggio del deposito")
	cn.ammo = 0.0
	gs.start_wave()
	await frames(200)
	check(Stats.record(cn.uid)["ammo_money"] > 0.0, "cannone rifornito dal deposito (valore %.1f)" % Stats.record(cn.uid)["ammo_money"])
	check(Stats.record(fc.uid)["spent"] > fc.data.cost, "la fabbrica ha prodotto munizioni (spesa %.1f)" % Stats.record(fc.uid)["spent"])
	check(Stats.ledger.get(&"trasporto", 0.0) < 0.0, "costo di trasporto registrato (%.2f)" % Stats.ledger.get(&"trasporto", 0.0))
	check(Stats.ledger.get(&"munizioni", 0.0) < 0.0, "costo munizioni registrato (%.2f)" % Stats.ledger.get(&"munizioni", 0.0))
	while gs.phase == gs.Phase.WAVE:
		await physics_frame
	# --- economia e usura ---
	var econ = main.get_node("Systems/EconomySystem")
	var mine = gs.defs[&"mine"]
	check(world.map.build_block_reason(Vector2i(20, 20), mine) != "", "miniera solo su giacimento")
	var mn = world.place_structure(mine, Vector2i(17, 17))
	check(mn != null, "miniera su giacimento")
	var m1: float = gs.money
	var up: float = econ.upkeep_total()
	print("  forecast=", econ.forecast(), " upkeep=", up)
	await play_wave()
	check(Stats.last_ledger.get(&"miniere", 0.0) > 0.0, "reddito miniere (%.0f)" % Stats.last_ledger.get(&"miniere", 0.0))
	check(Stats.last_ledger.get(&"manutenzione", 0.0) <= -up + 0.01, "manutenzione pagata (%.0f)" % Stats.last_ledger.get(&"manutenzione", 0.0))
	var worn = world.map.structure_at(Vector2i(20, 18))
	check(worn.health < worn.data.max_health, "usura per i colpi (%.1f)" % worn.health)
	worn.health = 30.0
	check(worn.wear_efficiency() < 1.0, "efficienza ridotta sotto il 50%")
	var rc: int = load("res://scripts/rules.gd").repair_cost(worn)
	var m2: float = gs.money
	bus.request_repair.emit(worn)
	check(worn.health == worn.data.max_health and gs.money == m2 - rc, "riparazione (costo %d)" % rc)
	worn.health = 0.0
	check(not worn.is_working(), "a 0% la struttura si ferma")
	worn.health = worn.data.max_health
	# bilancio in rosso
	gs.money = -50
	gs.red_streak = 2
	gs.start_wave()
	await frames(2)
	var stopped := GameState_count_shutdown(gs)
	check(stopped > 0, "in rosso da 2 ondate: %d strutture ferme" % stopped)
	while gs.phase == gs.Phase.WAVE:
		await physics_frame
	check(GameState_count_shutdown(gs) == 0, "in preparazione le strutture ripartono")
	gs.money += 500
	# --- statistiche e panoramica ---
	check(Stats.history.size() >= 5, "storico per ondata (%d ondate)" % Stats.history.size())
	var any_hist := false
	for uid in Stats.records:
		if Stats.records[uid]["history"].size() > 0:
			any_hist = true
	check(any_hist, "storico per struttura")
	var ov = main.get_node("UI/HUD").get_children().filter(func(c): return c.has_method("open_overview"))[0]
	bus.request_overview.emit()
	await process_frame
	check(ov.visible and paused, "panoramica aperta e gioco in pausa")
	for i in 4:
		ov._tabs.current_tab = i
		await process_frame
	var probs = load("res://scripts/systems/advisor.gd").problems([])
	print("  problemi rilevati: ", probs.size())
	ov.go_to(gs.structures[1])
	await process_frame
	check(not ov.visible and not paused and main.selected == gs.structures[1], "clic su riga: chiude e seleziona")
	print("Base: ", gs.base_health, "  soldi: ", int(gs.money), "  ondata: ", gs.wave)
	Engine.time_scale = 1.0
	if failures == 0:
		print("SMOKE TEST OK")
	else:
		printerr("SMOKE TEST: %d errori" % failures)
	quit(1 if failures else 0)


func GameState_count_shutdown(gs) -> int:
	var n := 0
	for s in gs.structures:
		if s.shutdown:
			n += 1
	return n
