extends Node2D
## Livelli di visualizzazione, uno alla volta: rete elettrica, rifornimenti, mappa di calore.
## Solo disegno: i dati arrivano dai sistemi tramite EventBus.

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
		"heat_pass": _draw_heat("pass", Palette.YELLOW)
		"heat_death": _draw_heat("death", Palette.RED)
		"heat_breach": _draw_heat("breach", Palette.PURPLE)


func _draw_network() -> void:
	draw_rect(Rect2(-4000, -4000, 8000, 8000), Color(Palette.INK, 0.35))
	for net in _networks:
		var col := _ratio_color(net["ratio"])
		for n in net["nodes"]:
			if is_instance_valid(n):
				draw_arc(n.center(), n.data.link_radius * GameMap.TILE, 0, TAU, 48, Color(Palette.ORE, 0.35), 1.0)
		for e in net["edges"]:
			draw_line(e[0], e[1], Color(Palette.ORE, 0.95), 2.0)
		for s in net["consumers"]:
			if not is_instance_valid(s):
				continue
			var node = s.get_meta("power_node", null)
			if node and is_instance_valid(node):
				draw_line(s.center(), node.center(), Color(col, 0.9), 1.0)
			draw_rect(Rect2(Vector2(s.cell * GameMap.TILE), Vector2(s.data.size * GameMap.TILE)), Color(col, 0.35))
	# consumatori scollegati: riquadro rosso
	for s in GameState.structures:
		if s.data.energy_use > 0.0 and not s.powered:
			var r := Rect2(Vector2(s.cell * GameMap.TILE), Vector2(s.data.size * GameMap.TILE))
			draw_rect(r, Color(Palette.RED, 0.45))
			draw_rect(r, Palette.RED, false, 1.0)


static func _ratio_color(r: float) -> Color:
	if r >= 0.999:
		return Palette.GREEN
	if r >= 0.6:
		return Palette.YELLOW
	return Palette.RED


func _draw_supply() -> void:
	draw_rect(Rect2(-4000, -4000, 8000, 8000), Color(Palette.INK, 0.35))
	for d in GameState.structures:
		if d.data.is_depot():
			draw_circle(d.center(), d.data.depot_radius * GameMap.TILE, Color(Palette.SAND, 0.10))
			draw_arc(d.center(), d.data.depot_radius * GameMap.TILE, 0, TAU, 48, Color(Palette.SAND, 0.8), 1.0)
		if d.data.is_factory():
			draw_arc(d.center(), d.data.factory_radius * GameMap.TILE, 0, TAU, 48, Color(Palette.ORANGE, 0.6), 1.0)
			for t in GameState.structures:
				if t.data.is_depot() and t.data.category != StructureData.Category.BASE \
						and d.center().distance_to(t.center()) <= d.data.factory_radius * GameMap.TILE:
					draw_line(d.center(), t.center(), Palette.ORANGE, 2.0)
	for s in GameState.structures:
		if not s.data.uses_ammo():
			continue
		var r := Rect2(Vector2(s.cell * GameMap.TILE), Vector2(s.data.size * GameMap.TILE))
		var col := Palette.GREEN
		if not s.in_depot_range:
			col = Palette.RED
		elif s.ammo < s.data.ammo_per_shot:
			col = Palette.ORANGE
		if s.supplier and is_instance_valid(s.supplier):
			draw_line(s.center(), s.supplier.center(), Color(Palette.SAND, 0.9), 1.0)
		draw_rect(r, Color(col, 0.35))
		# barra della scorta interna
		draw_rect(Rect2(r.position + Vector2(2, 14), Vector2(12, 2)), Palette.INK)
		draw_rect(Rect2(r.position + Vector2(2, 14), Vector2(12 * clampf(s.ammo / maxf(s.data.ammo_capacity, 1), 0, 1), 2)), Palette.YELLOW)


func _draw_heat(kind: String, col: Color) -> void:
	draw_rect(Rect2(-4000, -4000, 8000, 8000), Color(Palette.INK, 0.45))
	var g: Dictionary = Stats.heat.get(kind, {})
	var mx := 0.0
	for v in g.values():
		mx = maxf(mx, v)
	if mx <= 0.0:
		return
	for c in g:
		var k: float = sqrt(g[c] / mx)
		var r := Rect2(Vector2(c * GameMap.TILE), Vector2(GameMap.TILE, GameMap.TILE))
		draw_rect(r, Color(col, 0.15 + 0.7 * k))
		if k > 0.75:
			draw_rect(r, Palette.WHITE, false, 1.0)
