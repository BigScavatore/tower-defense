extends SceneTree
## Cattura uno screenshot della scena principale dopo qualche secondo di ondata.
## Uso: xvfb-run godot --path . -s tests/screenshot.gd -- <file.png> [secondi_di_ondata]

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://shot.png"
	var secs := float(args[1]) if args.size() > 1 else 6.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://savegame.json"))
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var gs = root.get_node("GameState")
	var mg = gs.defs[&"machinegun"]
	for c in [Vector2i(19, 14), Vector2i(20, 18), Vector2i(17, 19)]:
		if gs.world.map.build_block_reason(c, mg) == "":
			gs.world.place_structure(mg, c)
	var scenario := args[2] if args.size() > 2 else "wave"
	var bus = root.get_node("EventBus")
	if scenario == "wave" or scenario == "select":
		gs.start_wave()
	if scenario == "select":
		var t = gs.world.map.structure_at(Vector2i(20, 18))
		t.health = 40.0
		bus.request_select.emit(gs.world.map.structure_at(Vector2i(20, 18)))
	if scenario == "network":
		gs.money += 2000
		gs.world.place_structure(gs.defs[&"generator"], Vector2i(29, 22))
		for c in [Vector2i(29, 21), Vector2i(30, 21), Vector2i(28, 21)]:
			gs.world.place_structure(gs.defs[&"laser"], c)
		gs.world.place_structure(gs.defs[&"pylon"], Vector2i(26, 21))
		gs.world.place_structure(gs.defs[&"laser"], Vector2i(17, 15))
		bus.request_mode.emit(2, null)
		scenario = "build_mouse"
	if scenario == "supply":
		gs.money += 2000
		gs.world.place_structure(gs.defs[&"depot"], Vector2i(17, 16))
		gs.world.place_structure(gs.defs[&"factory"], Vector2i(19, 16))
		gs.world.place_structure(gs.defs[&"cannon"], Vector2i(17, 14))
		gs.world.place_structure(gs.defs[&"cannon"], Vector2i(26, 14))
		main.set_layer("supply")
		gs.start_wave()
	if scenario.begins_with("heat"):
		for w in 2:
			Engine.time_scale = 6.0
			gs.start_wave()
			while gs.phase == gs.Phase.WAVE:
				await process_frame
		Engine.time_scale = 1.0
		for i in int(scenario.substr(4)):
			bus.request_layer.emit("heat")
	if scenario == "report" or scenario.begins_with("overview"):
		gs.money += 500
		gs.world.place_structure(gs.defs[&"depot"], Vector2i(17, 16))
		gs.world.place_structure(gs.defs[&"cannon"], Vector2i(17, 14))
		gs.world.place_structure(gs.defs[&"laser"], Vector2i(28, 21))
		for w in 2:
			Engine.time_scale = 6.0
			gs.start_wave()
			while gs.phase == gs.Phase.WAVE:
				await process_frame
		Engine.time_scale = 1.0
		if scenario.begins_with("overview"):
			bus.request_overview.emit()
			var ov = main.get_node("UI/HUD").get_children().filter(func(c): return c.has_method("open_overview"))[0]
			ov._tabs.current_tab = int(scenario.substr(8))
	if scenario == "env" or scenario == "envtab":
		gs.unlock(&"energy")
		gs.unlock(&"environment")
		gs.money += 1000
		bus.request_fill_pond.emit(Vector2i(19, 15))
		gs.world.place_structure(gs.defs[&"generator"], Vector2i(21, 16))
		gs.world.place_structure(gs.defs[&"laser"], Vector2i(31, 12))
		gs.ponds[Vector2i(26, 22)]["volume"] = 10.0
		gs.env[&"center"]["pollution"] = 40.0
		gs.world.map.repaint()
		gs.begin_prep()
		main.get_node("Camera").position = gs.world.map.cell_to_world(Vector2i(23, 17))
		bus.request_mode.emit(0, null)
		bus.terrain_selected.emit(Vector2i(20, 19))
		bus.engineer_says.emit("", "")
		main.get_node("Camera")._set_zoom(0)
		if scenario == "envtab":
			bus.request_overview.emit()
			var ov = main.get_node("UI/HUD").get_children().filter(func(c): return c.has_method("open_overview"))[0]
			ov._tabs.current_tab = 4
	if scenario == "near":
		main.get_node("Camera")._set_zoom(3)
		main.get_node("Camera").position = gs.world.map.cell_to_world(Vector2i(19, 15))
		gs.start_wave()
	if scenario == "far":
		main.get_node("Camera")._set_zoom(0)
		gs.start_wave()
	if scenario == "sector":
		gs.wave = 5
		gs.begin_prep()
		bus.sector_hover.emit(&"north")
	if scenario == "air":
		for f in [&"energy", &"ammo", &"wear", &"air"]:
			gs.unlock(f)
		gs.world.map.open_sector(&"east")
		gs.world.place_structure(gs.defs[&"antiair"], Vector2i(26, 19))
		gs.wave = 12
		gs.start_wave()
	if scenario == "build":
		bus.request_mode.emit(1, gs.defs[&"cannon"])
		scenario = "build_mouse"
	if scenario == "build_mouse":
		var cam: Camera2D = main.get_node("Camera")
		var cell := Vector2i(20, 15)
		var wp: Vector2 = gs.world.map.cell_to_world(cell)
		var sp: Vector2 = (wp - cam.get_screen_center_position()) * cam.zoom + root.get_visible_rect().size * 0.5
		root.warp_mouse(sp)
	var t := 0.0
	while t < secs:
		await process_frame
		t += get_root().get_process_delta_time()
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	quit()
