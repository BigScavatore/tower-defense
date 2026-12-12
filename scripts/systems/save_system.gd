extends Node
## Salvataggio e caricamento della partita (una sola, persistente) in JSON.
## Salva automaticamente all'inizio di ogni fase di preparazione.

const PATH := "user://savegame.json"
const VERSION := 1

var loading := false


func _ready() -> void:
	EventBus.prep_started.connect(func(_w): if not loading: save_game())


static func has_save() -> bool:
	return FileAccess.file_exists(PATH)


static func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


# --- salvataggio ----------------------------------------------------------------

func save_game() -> void:
	if GameState.phase == GameState.Phase.GAMEOVER:
		return
	var map: GameMap = GameState.world.map
	var structs: Array = []
	for s in GameState.structures:
		if s.data.category == StructureData.Category.BASE:
			structs.append({"id": "base", "uid": s.uid, "stock": s.stock, "stock_unit_cost": s.stock_unit_cost})
			continue
		structs.append({"id": String(s.data.id), "x": s.cell.x, "y": s.cell.y, "uid": s.uid,
			"health": s.health, "ammo": s.ammo, "stock": s.stock, "stock_unit_cost": s.stock_unit_cost})
	var heat := {}
	for k in Stats.heat:
		var g := {}
		for c in Stats.heat[k]:
			g["%d,%d" % [c.x, c.y]] = Stats.heat[k][c]
		heat[k] = g
	var data := {
		"version": VERSION,
		"money": GameState.money, "wave": GameState.wave, "base_health": GameState.base_health,
		"flags": GameState.flags.keys().map(func(f): return String(f)),
		"seen_steps": GameState.seen_steps.keys().map(func(f): return String(f)),
		"red_streak": GameState.red_streak, "pending_sector_choice": GameState.pending_sector_choice,
		"next_uid": GameState.next_uid,
		"open_sectors": map.open_sectors.keys().map(func(f): return [String(f), map.open_sectors[f]]),
		"structures": structs,
		"env": GameState.env,
		"ponds": GameState.ponds.keys().map(func(c): return [c.x, c.y, GameState.ponds[c]["volume"], GameState.ponds[c]["filled"]]),
		"consequences": Stats.consequences,
		"cracks": map.cracks.keys().map(func(c): return [c.x, c.y]),
		"stats": {"records": Stats.records, "ledger": Stats.ledger, "last_ledger": Stats.last_ledger,
			"history": Stats.history, "heat": heat},
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Impossibile salvare: " + str(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data))
	f.close()


# --- caricamento ----------------------------------------------------------------

## Carica la partita salvata. Restituisce false se non c'è o è illeggibile.
func load_game() -> bool:
	if not has_save():
		return false
	var txt := FileAccess.get_file_as_string(PATH)
	var data = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != VERSION:
		push_warning("Salvataggio non valido: si comincia una nuova partita.")
		return false
	loading = true
	GameState.loading = true
	EventBus.request_select.emit(null)
	var world: GameWorld = GameState.world
	var map: GameMap = world.map
	world.clear_structures()
	world.clear_enemies()
	GameState.reset()
	Stats.reset()
	GameState.money = float(data["money"])
	GameState.wave = int(data["wave"])
	GameState.base_health = int(data["base_health"])
	GameState.flags = {}
	for f in data["flags"]:
		GameState.flags[StringName(f)] = true
	for f in data["seen_steps"]:
		GameState.seen_steps[StringName(f)] = true
	GameState.red_streak = int(data["red_streak"])
	GameState.pending_sector_choice = bool(data["pending_sector_choice"])
	for sec in data.get("env", {}):
		var e: Dictionary = data["env"][sec]
		GameState.env[StringName(sec)] = {"aquifer": float(e["aquifer"]), "pollution": float(e["pollution"]),
			"stability": float(e.get("stability", 100.0)), "flags": e.get("flags", {})}
	for p in data.get("ponds", []):
		GameState.ponds[Vector2i(int(p[0]), int(p[1]))] = {"volume": float(p[2]), "filled": bool(p[3])}
	for e in data.get("consequences", []):
		e["wave"] = int(e["wave"])
		e["id"] = int(e["id"])
		Stats.consequences.append(e)
	Stats._next_cons = Stats.consequences.size() + 1
	map.reset_sectors()
	map.cracks.clear()
	for c in data.get("cracks", []):
		map.cracks[Vector2i(int(c[0]), int(c[1]))] = true
	for x in data["open_sectors"]:
		map.open_sectors[StringName(x[0])] = int(x[1])
	map.repaint()
	var st: Dictionary = data["stats"]
	for k in st["records"]:
		Stats.records[int(k)] = _fix_record(st["records"][k])
	Stats.ledger = _sn_keys(st["ledger"])
	Stats.last_ledger = _sn_keys(st["last_ledger"])
	for h in st["history"]:
		h["ledger"] = _sn_keys(h["ledger"])
		h["wave"] = int(h["wave"])
		Stats.history.append(h)
	for k in st["heat"]:
		var g := {}
		for key in st["heat"][k]:
			var p: PackedStringArray = key.split(",")
			g[Vector2i(int(p[0]), int(p[1]))] = float(st["heat"][k][key])
		Stats.heat[k] = g
	for s in data["structures"]:
		if s["id"] == "base":
			world.place_base()
			world.base.uid = int(s["uid"])
			world.base.stock = float(s["stock"])
			world.base.stock_unit_cost = float(s["stock_unit_cost"])
			continue
		var d: StructureData = GameState.defs.get(StringName(s["id"]))
		if d == null:
			continue
		var obj := world.place_structure(d, Vector2i(int(s["x"]), int(s["y"])), false, int(s["uid"]))
		obj.health = float(s["health"])
		obj.ammo = float(s["ammo"])
		obj.stock = float(s["stock"])
		obj.stock_unit_cost = float(s["stock_unit_cost"])
	GameState.next_uid = int(data["next_uid"])
	EventBus.money_changed.emit(GameState.money)
	EventBus.base_health_changed.emit(GameState.base_health, GameState.balance.base_max_health)
	loading = false
	GameState.loading = false
	return true


static func _sn_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[StringName(k)] = d[k]
	return out


static func _fix_record(r: Dictionary) -> Dictionary:
	r["kills"] = int(r["kills"])
	r["built_wave"] = int(r.get("built_wave", 0))
	r["time"] = _sn_keys(r["time"])
	r["money"] = _sn_keys(r["money"])
	var hist: Array = []
	for h in r["history"]:
		h["time"] = _sn_keys(h["time"])
		h["wave"] = int(h["wave"])
		h["kills"] = int(h["kills"])
		hist.append(h)
	r["history"] = hist
	if r["prev"].has("time"):
		r["prev"]["time"] = _sn_keys(r["prev"]["time"])
		r["prev"]["kills"] = int(r["prev"]["kills"])
	return r
