extends Node2D
## Livelli di visualizzazione, uno alla volta: rete elettrica, rifornimenti, mappa di calore.
## Solo disegno: i dati arrivano dai sistemi tramite EventBus.
## Bianco e nero: linea piena = tutto bene, tratteggiata = parziale, X = assente.

var layer := ""
var _networks: Array = []


func _ready() -> void:
	EventBus.layer_changed.connect(func(l): layer = l)
	EventBus.energy_updated.connect(func(info): _networks = info.get("networks", []))


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	match layer:
		"network": _draw_network()
		"supply": _draw_supply()
		"heat_pass": _draw_heat("pass")
		"heat_death": _draw_heat("death")
		"heat_breach": _draw_heat("breach")


func _dim() -> void:
	draw_rect(Rect2(-20000, -20000, 40000, 40000), Color(Palette.BLACK, 0.55))


func _cell_rect(s: Structure) -> Rect2:
	return Rect2(Vector2(s.cell * GameMap.TILE), Vector2(s.data.size * GameMap.TILE))


func _cross(r: Rect2) -> void:
	draw_rect(r, Palette.WHITE, false, 3.0)
	draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), Palette.WHITE, 4.0)
	draw_line(Vector2(r.end.x - 8, r.position.y + 8), Vector2(r.position.x + 8, r.end.y - 8), Palette.WHITE, 4.0)


func _draw_network() -> void:
	_dim()
	for net in _networks:
		var full: bool = net["ratio"] >= 0.999
		for n in net["nodes"]:
			if is_instance_valid(n):
				draw_arc(n.center(), n.data.link_radius * GameMap.TILE, 0, TAU, 96, Color(Palette.WHITE, 0.25), 2.0)
		for e in net["edges"]:
			draw_line(e[0], e[1], Color(Palette.WHITE, 0.25), 10.0)
			draw_line(e[0], e[1], Palette.WHITE, 3.0)
		for s in net["consumers"]:
			if not is_instance_valid(s):
				continue
			var node = s.get_meta("power_node", null)
			if node and is_instance_valid(node):
				if full:
					draw_line(s.center(), node.center(), Color(Palette.WHITE, 0.9), 2.0)
				else:
					draw_dashed_line(s.center(), node.center(), Color(Palette.WHITE, 0.9), 2.0, 8.0)
			var r := _cell_rect(s)
			draw_rect(r, Color(Palette.WHITE, 0.18 if full else 0.08))
			if full:
				draw_rect(r, Palette.WHITE, false, 2.0)
			else:
				_dashed_rect(r)
	for s in GameState.structures:
		if s.data.energy_use > 0.0 and not s.powered:
			_cross(_cell_rect(s))


func _dashed_rect(r: Rect2) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		draw_dashed_line(c[i], c[i + 1], Palette.WHITE, 2.0, 8.0)


func _draw_supply() -> void:
	_dim()
	for d in GameState.structures:
		if d.data.is_depot():
			draw_circle(d.center(), d.data.depot_radius * GameMap.TILE, Color(Palette.WHITE, 0.07))
			draw_arc(d.center(), d.data.depot_radius * GameMap.TILE, 0, TAU, 96, Color(Palette.WHITE, 0.7), 2.0)
		if d.data.is_factory():
			var n := 48
			var rr: float = d.data.factory_radius * GameMap.TILE
			for i in n:
				if i % 2 == 0:
					draw_arc(d.center(), rr, TAU * i / n, TAU * (i + 1) / n, 4, Color(Palette.WHITE, 0.5), 2.0)
			for t in GameState.structures:
				if t.data.is_depot() and t.data.category != StructureData.Category.BASE \
						and d.center().distance_to(t.center()) <= d.data.factory_radius * GameMap.TILE:
					draw_line(d.center(), t.center(), Palette.WHITE, 6.0)
					draw_line(d.center(), t.center(), Palette.BLACK, 2.0)
	for s in GameState.structures:
		if not s.data.uses_ammo():
			continue
		var r := _cell_rect(s)
		if s.supplier and is_instance_valid(s.supplier):
			draw_line(s.center(), s.supplier.center(), Color(Palette.WHITE, 0.8), 2.0)
		if not s.in_depot_range:
			_cross(r)
		elif s.ammo < s.data.ammo_per_shot:
			draw_rect(r, Color(Palette.WHITE, 0.08))
			_dashed_rect(r)
		else:
			draw_rect(r, Color(Palette.WHITE, 0.15))
			draw_rect(r, Palette.WHITE, false, 2.0)
		# barra della scorta interna
		var bp := r.position + Vector2(8, r.size.y - 10)
		draw_rect(Rect2(bp - Vector2(1, 1), Vector2(r.size.x - 14, 7)), Palette.BLACK)
		draw_rect(Rect2(bp, Vector2((r.size.x - 16) * clampf(s.ammo / maxf(s.data.ammo_capacity, 1), 0, 1), 5)), Palette.WHITE)


func _draw_heat(kind: String) -> void:
	_dim()
	var g: Dictionary = Stats.heat.get(kind, {})
	var mx := 0.0
	for v in g.values():
		mx = maxf(mx, v)
	if mx <= 0.0:
		return
	for c in g:
		var k: float = sqrt(g[c] / mx)
		var r := Rect2(Vector2(c * GameMap.TILE), Vector2(GameMap.TILE, GameMap.TILE))
		draw_rect(r, Color(Palette.WHITE, 0.08 + 0.72 * k))
		if k > 0.75:
			draw_rect(r.grow(-4), Palette.BLACK, false, 3.0)
