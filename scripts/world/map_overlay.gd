extends Node2D
## Disegno sopra il terreno: settori bloccati (nebbia tratteggiata), confini,
## ingressi attivi dei nemici e ingressi in arrivo.

@export var map_path: NodePath
@onready var map: GameMap = get_node(map_path)
var _t := 0.0
var _hover: StringName = &""


func _ready() -> void:
	EventBus.sector_hover.connect(func(id): _hover = id)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _hatch(r: Rect2, spacing: float, col: Color, width := 1.0) -> void:
	var x := r.position.x - r.size.y
	while x < r.end.x:
		var a := Vector2(x, r.end.y)
		var b := Vector2(x + r.size.y, r.position.y)
		# ritaglio al rettangolo
		if a.x < r.position.x:
			a = Vector2(r.position.x, r.end.y - (r.position.x - a.x))
		if b.x > r.end.x:
			b = Vector2(r.end.x, r.position.y + (b.x - r.end.x))
		draw_line(a, b, col, width)
		x += spacing


func _draw() -> void:
	if map == null:
		return
	var t := GameMap.TILE
	for s in map.sectors.values():
		var r := Rect2(Vector2(s.rect.position * t), Vector2(s.rect.size * t))
		if not map.open_sectors.has(s.id):
			draw_rect(r, Color(Palette.BLACK, 0.58))
			_hatch(r, 28.0, Color(Palette.WHITE, 0.05), 2.0)
			draw_texture_rect(Art.lock_icon(), Rect2(r.get_center() - Vector2(64, 64), Vector2(128, 128)), false, Color(1, 1, 1, 0.8))
		draw_rect(r, Color(Palette.BLACK, 0.7), false, 3.0)
		if s.id == _hover:
			var k := 0.5 + 0.5 * sin(_t * 5.0)
			draw_rect(r, Color(Palette.WHITE, 0.06 + 0.06 * k))
			draw_rect(r, Palette.WHITE, false, 4.0)
			if s.path.size() > 0:
				var e := Vector2(Vector2i(s.path[0]) * t) + Vector2(t, t) * 0.5
				draw_circle(e, 22.0, Color(Palette.WHITE, 0.9))
				draw_circle(e, 14.0, Palette.BLACK)
	# Ingressi in arrivo (settore appena aperto): riquadro tratteggiato lampeggiante.
	for lane in map.upcoming_lanes():
		var a: Vector2 = lane["points"][0]
		var k := 0.5 + 0.5 * sin(_t * 6.0)
		var rr := Rect2(a - Vector2(t, t) * 0.5, Vector2(t, t))
		draw_rect(rr, Color(Palette.WHITE, 0.12 + 0.2 * k))
		_dashed_rect(rr, Palette.WHITE)
	# Ingressi attivi: chevron bianchi animati che indicano la direzione di marcia.
	for lane in map.active_lanes():
		var pts: PackedVector2Array = lane["points"]
		var a := pts[0]
		var dir := (pts[1] - pts[0]).normalized() if pts.size() > 1 else Vector2.RIGHT
		var side := dir.orthogonal()
		draw_rect(Rect2(a - Vector2(t, t) * 0.5, Vector2(t, t)), Color(Palette.WHITE, 0.10))
		for i in 3:
			var ph := fmod(_t * 1.5 + i / 3.0, 1.0)
			var c := a + dir * (ph * 40.0 - 20.0)
			var al := sin(ph * PI)
			draw_polyline(PackedVector2Array([c - dir * 8 + side * 14, c + dir * 8, c - dir * 8 - side * 14]), Color(Palette.WHITE, al), 5.0)


func _dashed_rect(r: Rect2, col: Color) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		draw_dashed_line(c[i], c[i + 1], col, 3.0, 8.0)
