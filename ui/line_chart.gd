extends Control
## Grafico a linee semplice (reddito e costi delle ultime ondate).

## [{name, color, values: Array[float]}]
var series: Array = []
var labels: Array = []


func set_data(s: Array, l: Array) -> void:
	series = s
	labels = l
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(44, 10), size - Vector2(56, 34))
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.BLACK, 0.6))
	var maxv := 1.0
	var n := 0
	for s in series:
		for v in s["values"]:
			maxv = maxf(maxv, v)
		n = maxi(n, s["values"].size())
	var font := get_theme_default_font()
	for i in 5:
		var y := r.end.y - r.size.y * i / 4.0
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(Palette.DIM, 0.8), 1.0)
		draw_string(font, Vector2(4, y + 5), str(int(maxv * i / 4.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.SOFT)
	if n == 0:
		draw_string(font, r.get_center() - Vector2(90, 0), "Nessuna ondata completata", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.SOFT)
		return
	var dx := r.size.x / maxf(n - 1, 1)
	for i in labels.size():
		draw_string(font, Vector2(r.position.x + dx * i - 6, size.y - 6), str(labels[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.SOFT)
	for s in series:
		var pts := PackedVector2Array()
		for i in s["values"].size():
			pts.append(Vector2(r.position.x + dx * i, r.end.y - r.size.y * s["values"][i] / maxv))
		if pts.size() > 1:
			draw_polyline(pts, s["color"], 2.0)
		for p in pts:
			draw_circle(p, 3.0, s["color"])
	var lx := r.position.x + 8
	for s in series:
		draw_rect(Rect2(lx, r.position.y + 2, 10, 10), s["color"])
		draw_string(font, Vector2(lx + 14, r.position.y + 12), s["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Palette.WHITE)
		lx += 110
