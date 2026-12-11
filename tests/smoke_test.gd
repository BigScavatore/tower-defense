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
	var world = gs.world
	Engine.time_scale = 4.0
	check(world != null, "mondo creato")
	check(world.base != null, "Base piazzata")
	var mg = gs.defs[&"machinegun"]
	var placed := 0
	for c in [Vector2i(19, 14), Vector2i(20, 18), Vector2i(17, 19), Vector2i(22, 20)]:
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
	print("Base: ", gs.base_health, "  soldi: ", int(gs.money), "  ondata: ", gs.wave)
	Engine.time_scale = 1.0
	if failures == 0:
		print("SMOKE TEST OK")
	else:
		printerr("SMOKE TEST: %d errori" % failures)
	quit(1 if failures else 0)
