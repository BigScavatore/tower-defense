extends Node2D
## Effetti visivi dei colpi. Ascolta EventBus.fx_shot: nessuna logica di gioco.

var _fx: Array = []


func _ready() -> void:
	EventBus.fx_shot.connect(_on_shot)


func _on_shot(from: Vector2, to: Vector2, kind: StringName) -> void:
	var life := 0.08
	match kind:
		&"shell": life = 0.35
		&"pulse": life = 0.45
		&"beam": life = 0.12
	_fx.append({"a": from - Vector2(0, 20), "b": to - Vector2(0, 12), "k": kind, "t": life, "life": life})


func _process(delta: float) -> void:
	for f in _fx:
		f["t"] -= delta
	_fx = _fx.filter(func(f): return f["t"] > 0.0)
	queue_redraw()


func _draw() -> void:
	for f in _fx:
		var k: float = f["t"] / f["life"]
		var a: Vector2 = f["a"]
		var b: Vector2 = f["b"]
		match f["k"]:
			&"bullet":
				draw_line(a.lerp(b, 1.0 - k), b, Color(Palette.WHITE, k), 2.0)
				draw_circle(b, 4.0 * k, Color(Palette.WHITE, k))
			&"beam":
				draw_line(a, b, Color(Palette.WHITE, 0.25 * k), 12.0)
				draw_line(a, b, Color(Palette.WHITE, 0.6 * k), 5.0)
				draw_line(a, b, Color(1, 1, 1, k), 1.6)
				draw_circle(b, 6.0, Color(1, 1, 1, 0.7 * k))
			&"shell":
				var r := 14.0 + (1.0 - k) * 56.0
				draw_circle(b, r * 0.7, Color(Palette.LIGHT, k * 0.45))
				draw_arc(b, r, 0, TAU, 32, Color(Palette.WHITE, k), 3.0)
				draw_line(a, a.lerp(b, 0.3), Color(Palette.WHITE, k * 0.5), 3.0)
			&"pulse":
				for i in 2:
					draw_arc(a + Vector2(0, 20), 16.0 + (1.0 - k) * (120.0 - i * 30.0), 0, TAU, 48, Color(Palette.WHITE, k * (0.9 - i * 0.4)), 2.0)
