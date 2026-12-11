extends Node2D
## Disegno sopra il terreno: settori bloccati scuriti, confini, punti di ingresso dei nemici.

@export var map_path: NodePath
@onready var map: GameMap = get_node(map_path)
var _t := 0.0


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
