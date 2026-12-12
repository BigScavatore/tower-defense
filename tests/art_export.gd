extends SceneTree
## Genera tutti gli sprite segnaposto e li salva come PNG (per vederli o come base per la
## grafica definitiva). Uso: godot --headless --path . -s tests/art_export.gd -- <cartella>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://art"
	DirAccess.make_dir_recursive_absolute(out)
	var Art = load("res://scripts/view/art.gd")
	var DL = load("res://scripts/data/data_loader.gd")
	var t0 := Time.get_ticks_msec()
	var texs := {"tiles": Art.tiles(), "portrait_engineer": Art.portrait(), "icon_lock": Art.lock_icon()}
	for k in Art.DECOR_KINDS:
		texs["decor_" + k] = Art.decor(k)
	for n in ["energy", "ammo", "wrench", "stop"]:
		texs["icon_" + n] = Art.icon(n)
	for d in DL.load_dir("res://data/structures/"):
		texs[d.sprite_name] = Art.structure(d)
	for d in DL.load_dir("res://data/enemies/"):
		texs[d.sprite_name] = Art.enemy(d, false)
		texs[d.sprite_name + "_hurt"] = Art.enemy(d, true)
	print("generati %d sprite in %d ms" % [texs.size(), Time.get_ticks_msec() - t0])
	for k in texs:
		var img: Image = texs[k].get_image()
		img.clear_mipmaps()
		img.save_png(out.path_join(k + ".png"))
	quit()
