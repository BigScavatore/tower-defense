extends SceneTree
## Cattura uno screenshot della scena principale dopo qualche secondo di ondata.
## Uso: xvfb-run godot --path . -s tests/screenshot.gd -- <file.png> [secondi_di_ondata]

func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://shot.png"
	var secs := float(args[1]) if args.size() > 1 else 6.0
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var gs = root.get_node("GameState")
	var mg = gs.defs[&"machinegun"]
	for c in [Vector2i(19, 14), Vector2i(20, 18), Vector2i(17, 19)]:
		if gs.world.map.build_block_reason(c, mg) == "":
			gs.world.place_structure(mg, c)
	if main.has_method("screenshot_setup"):
		main.screenshot_setup()
	gs.start_wave()
	var t := 0.0
	while t < secs:
		await process_frame
		t += get_root().get_process_delta_time()
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	quit()
