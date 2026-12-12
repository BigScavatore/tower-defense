class_name GameMap
extends Node2D
## Griglia della mappa: settori, percorsi, giacimenti, caselle occupate.
## Solo dati e domande sulla griglia; il disegno del terreno è affidato al TileMapLayer.

const TILE := 64
## GRASS/GRASS2 = superficie dell'asteroide, PATH = rotta dei demoni, VOID = spazio profondo,
## WATER.. = depositi di ghiaccio (pieno, scarso, esaurito, coperto di detriti, spianato),
## LANE = rotta che attraversa il vuoto, TRAIL_SPACE = rotta futura nel vuoto, CRACK = frattura.
enum Tile { GRASS, GRASS2, PATH, ORE, VOID, TRAIL, WATER, WATER_LOW, DRY, POLLUTED, FILLED, LANE, TRAIL_SPACE, CRACK }
const SECTORS_DIR := "res://data/sectors/"
## Caselle di cornice decorativa attorno ai settori.
const MARGIN := 3

## id -> SectorData
var sectors: Dictionary = {}
## id -> ondata in cui il settore è stato aperto (0 = aperto dall'inizio).
## L'ingresso nemico di un settore diventa attivo dall'ondata successiva all'apertura.
var open_sectors: Dictionary = {}
var bounds := Rect2i()
var path_cells: Dictionary = {}
var ore_cells: Dictionary = {}
var water_cells: Dictionary = {}
## Caselle di spazio aperto dentro il rettangolo di un settore (fuori dalla sagoma dell'asteroide).
var space_cells: Dictionary = {}
## Fratture aperte dall'instabilità dell'asteroide (non più costruibili).
var cracks: Dictionary = {}
## Vector2i -> struttura che occupa la casella
var occupied: Dictionary = {}

@onready var terrain: TileMapLayer = $Terrain
@onready var locked_overlay: Node2D = $Overlay


func setup() -> void:
	sectors.clear()
	for s in DataLoader.load_dir(SECTORS_DIR):
		sectors[s.id] = s
		bounds = s.rect if bounds.size == Vector2i.ZERO else bounds.merge(s.rect)
	# cornice di terra di nessuno attorno alla mappa
	bounds = bounds.grow(MARGIN)
	reset_sectors()
	_build_tileset()
	_paint()


func reset_sectors() -> void:
	open_sectors.clear()
	occupied.clear()
	for s in sectors.values():
		if s.start_open:
			open_sectors[s.id] = 0
	path_cells.clear()
	ore_cells.clear()
	water_cells.clear()
	for s in sectors.values():
		for c in expand_path(s.path):
			path_cells[c] = true
		for p in s.ore:
			ore_cells[Vector2i(p)] = true
		for p in s.water:
			water_cells[Vector2i(p)] = s.id
	_carve_asteroids()
	if locked_overlay:
		locked_overlay.queue_redraw()


## Ogni settore è un asteroide dalla sagoma irregolare: le caselle fuori sono spazio aperto.
## Rotte, giacimenti, ghiaccio e Base restano sempre sull'asteroide (o su un ponte di rotta).
func _carve_asteroids() -> void:
	space_cells.clear()
	var base_cell := GameState.balance.base_cell
	for s in sectors.values():
		var r: Rect2i = s.rect
		var cx := r.position.x + r.size.x * 0.5
		var cy := r.position.y + r.size.y * 0.5
		var rx := r.size.x * 0.5 - 1.1
		var ry := r.size.y * 0.5 - 0.9
		var seed_v := float(String(s.id).hash() % 1000)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				if path_cells.has(c) or ore_cells.has(c) or water_cells.has(c):
					continue
				if Rect2i(base_cell, Vector2i(2, 2)).grow(1).has_point(c):
					continue
				var dx := (x + 0.5 - cx) / rx
				var dy := (y + 0.5 - cy) / ry
				var ang := atan2(dy, dx)
				var radius := 1.0 + 0.10 * sin(3.0 * ang + seed_v) + 0.05 * sin(7.0 * ang + seed_v * 0.37)
				var v := pow(pow(absf(dx), 2.6) + pow(absf(dy), 2.6), 1.0 / 2.6)
				if v > radius:
					space_cells[c] = true


func is_space(c: Vector2i) -> bool:
	return sector_of(c) == &"" or space_cells.has(c)


func open_sector(id: StringName) -> void:
	if not sectors.has(id) or open_sectors.has(id):
		return
	open_sectors[id] = GameState.wave
	repaint()


## L'ingresso del settore è già attivo?
func lane_active(id: StringName) -> bool:
	return open_sectors.has(id) and (open_sectors[id] == 0 or GameState.wave > open_sectors[id])


func locked_sectors() -> Array:
	return sectors.values().filter(func(s): return not open_sectors.has(s.id))


func _build_tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = Art.tiles()
	src.texture_region_size = Vector2i(TILE, TILE)
	for i in Tile.size():
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	terrain.tile_set = ts


## Ridisegna il terreno: i percorsi attivi sono strada, quelli futuri un sentiero tratteggiato.
func repaint() -> void:
	_paint()
	if locked_overlay:
		locked_overlay.queue_redraw()


func _paint() -> void:
	terrain.clear()
	var active := {}
	for lane in active_lanes():
		for p in lane["points"]:
			active[world_to_cell(p)] = true
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var c := Vector2i(x, y)
			if sector_of(c) == &"":
				terrain.set_cell(c, 0, Vector2i(Tile.VOID, 0))
				continue
			var t := Tile.GRASS if posmod(x * 7 + y * 13 + (x * y) % 5, 9) != 0 else Tile.GRASS2
			if space_cells.has(c):
				t = Tile.VOID
			if cracks.has(c):
				t = Tile.CRACK
			if path_cells.has(c):
				if space_cells_or_edge(c):
					t = Tile.LANE if active.has(c) else Tile.TRAIL_SPACE
				else:
					t = Tile.PATH if active.has(c) else Tile.TRAIL
			elif ore_cells.has(c):
				t = Tile.ORE
			elif water_cells.has(c):
				t = _water_tile(c)
			terrain.set_cell(c, 0, Vector2i(t, 0))


## Una casella di rotta è "nel vuoto" se ha spazio aperto su due lati opposti.
func space_cells_or_edge(c: Vector2i) -> bool:
	var h := is_space(c + Vector2i.LEFT) and is_space(c + Vector2i.RIGHT)
	var v := is_space(c + Vector2i.UP) and is_space(c + Vector2i.DOWN)
	return h or v


func _water_tile(c: Vector2i) -> int:
	var p: Dictionary = GameState.ponds.get(c, {})
	if p.is_empty():
		return Tile.WATER
	if p["filled"]:
		return Tile.FILLED
	var cap := GameState.balance.pond_capacity
	if p["volume"] < cap * 0.15:
		return Tile.DRY
	var e: Dictionary = GameState.env.get(water_cells[c], {})
	if e.get("pollution", 0.0) >= GameState.balance.polluted_threshold:
		return Tile.POLLUTED
	return Tile.WATER if p["volume"] >= cap * 0.5 else Tile.WATER_LOW


func is_pond(c: Vector2i) -> bool:
	return water_cells.has(c) and not GameState.ponds.get(c, {}).get("filled", false)


static func expand_path(points: PackedVector2Array) -> Array:
	var out: Array = []
	for i in range(points.size() - 1):
		var a := Vector2i(points[i])
		var b := Vector2i(points[i + 1])
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c := a
		out.append(c)
		while c != b:
			c += step
			out.append(c)
	return out


# --- domande sulla griglia ---------------------------------------------------

func cell_to_world(c: Vector2i) -> Vector2:
	return Vector2(c * TILE) + Vector2(TILE, TILE) * 0.5


func world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))


func sector_of(c: Vector2i) -> StringName:
	for s in sectors.values():
		if s.rect.has_point(c):
			return s.id
	return &""


func is_open(c: Vector2i) -> bool:
	return open_sectors.has(sector_of(c))


## Restituisce "" se si può costruire, altrimenti il motivo (per l'anteprima).
func build_block_reason(c: Vector2i, d: StructureData) -> String:
	for y in d.size.y:
		for x in d.size.x:
			var cc := c + Vector2i(x, y)
			if sector_of(cc) == &"":
				return "Fuori mappa"
			if space_cells.has(cc):
				return "Spazio aperto: fuori dall'asteroide"
			if cracks.has(cc):
				return "Frattura dell'asteroide"
			if not is_open(cc):
				return "Asteroide non ancora raggiunto"
			if path_cells.has(cc):
				return "Sul percorso" if active_path_cell(cc) else "Percorso futuro"
			if occupied.has(cc):
				return "Casella occupata"
			if is_pond(cc):
				return "Ghiaccio (Ispeziona per spianarlo)"
			if d.requires_ore and not ore_cells.has(cc):
				return "Serve un giacimento di cristalli"
			if not d.requires_ore and ore_cells.has(cc):
				return "Cristalli: solo Trivelle"
	return ""


func active_path_cell(c: Vector2i) -> bool:
	for lane in active_lanes():
		for p in lane["points"]:
			if world_to_cell(p) == c:
				return true
	return false


func structure_at(c: Vector2i) -> Node:
	return occupied.get(c, null)


func occupy(s: Node, c: Vector2i, size: Vector2i) -> void:
	for y in size.y:
		for x in size.x:
			occupied[c + Vector2i(x, y)] = s


func free_cells(s: Node) -> void:
	for k in occupied.keys():
		if occupied[k] == s:
			occupied.erase(k)


## Percorsi attivi: un percorso per ogni settore aperto non sostituito da un altro.
func active_lanes() -> Array:
	return _lanes(false)


## Ingressi di settori aperti che si attiveranno alla prossima ondata.
func upcoming_lanes() -> Array:
	return _lanes(true)


func _lanes(upcoming: bool) -> Array:
	var superseded := {}
	for id in open_sectors:
		var s: SectorData = sectors[id]
		if s.supersedes != &"" and lane_active(id):
			superseded[s.supersedes] = true
	var lanes: Array = []
	for id in open_sectors:
		var s: SectorData = sectors[id]
		if superseded.has(id) or s.path.size() < 2 or lane_active(id) == upcoming:
			continue
		var pts := PackedVector2Array()
		for c in expand_path(s.path):
			pts.append(cell_to_world(c))
		lanes.append({"sector": id, "points": pts, "hp_mult": s.risk_hp_mult})
	return lanes
