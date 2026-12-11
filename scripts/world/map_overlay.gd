extends Node2D
## Disegno sopra il terreno: settori bloccati scuriti, confini, punti di ingresso dei nemici.

@export var map_path: NodePath
@onready var map: GameMap = get_node(map_path)
var _t := 0.0
var _hover: StringName = &""


func _ready() -> void:
	EventBus.sector_hover.connect(func(id): _hover = id)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if map == null:
		return
	var t := GameMap.TILE
	for s in map.sectors.values():
		var r := Rect2(Vector2(s.rect.position * t), Vector2(s.rect.size * t))
		if not map.open_sectors.has(s.id):
			draw_rect(r, Color(Palette.INK, 0.68))
			draw_texture_rect(Art.lock_icon(), Rect2(r.get_center() - Vector2(16, 16), Vector2(32, 32)), false)
		draw_rect(r, Color(Palette.INK, 0.6), false, 1.0)
		if s.id == _hover:
			draw_rect(r, Color(Palette.YELLOW, 0.15 + 0.1 * sin(_t * 5.0)))
			draw_rect(r, Palette.YELLOW, false, 2.0)
			# anteprima del futuro ingresso
			if s.path.size() > 0:
				var e := Vector2(Vector2i(s.path[0]) * t) + Vector2(8, 8)
				draw_circle(e, 6.0, Color(Palette.RED, 0.9))
	# Ingressi in arrivo (settore appena aperto): riquadro giallo tratteggiato.
	for lane in map.upcoming_lanes():
		var a: Vector2 = lane["points"][0]
		var k := 0.5 + 0.5 * sin(_t * 6.0)
		draw_rect(Rect2(a - Vector2(8, 8), Vector2(16, 16)), Color(Palette.YELLOW, 0.25 + 0.4 * k))
		draw_rect(Rect2(a - Vector2(8, 8), Vector2(16, 16)), Palette.YELLOW, false, 1.0)
	# Ingressi attivi: freccia rossa lampeggiante sulla prima casella del percorso.
	var blink := 0.6 + 0.4 * sin(_t * 4.0)
	for lane in map.active_lanes():
		var pts: PackedVector2Array = lane["points"]
		var a := pts[0]
		var dir := (pts[1] - pts[0]).normalized() if pts.size() > 1 else Vector2.RIGHT
		var side := dir.orthogonal()
		draw_rect(Rect2(a - Vector2(8, 8), Vector2(16, 16)), Color(Palette.RED, 0.35 * blink))
		var tip := a + dir * 6
		draw_colored_polygon(PackedVector2Array([tip, a - dir * 3 + side * 5, a - dir * 3 - side * 5]), Color(Palette.RED, blink))
