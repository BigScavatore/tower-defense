class_name DataLoader
## Carica tutte le risorse .tres di una cartella (funziona anche dopo l'esportazione).


static func load_dir(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("Cartella dati mancante: " + dir_path)
		return out
	var files := dir.get_files()
	files.sort()
	for f in files:
		var name := f.trim_suffix(".remap")
		if name.ends_with(".tres") or name.ends_with(".res"):
			var res = load(dir_path.path_join(name))
			if res != null:
				out.append(res)
	return out
