extends Node2D
## Effetti visivi dei colpi. Ascolta EventBus.fx_shot: nessuna logica di gioco.

var _fx: Array = []


func _ready() -> void:
	EventBus.fx_shot.connect(_on_shot)


func _on_shot(from: Vector2, to: Vector2, kind: StringName) -> void:
	var life := 0.08
	match kind:
		&"shell": life = 0.3
		&"pulse": life = 0.4
		&"beam": life = 0.12
	_fx.append({"a": from, "b": to, "k": kind, "t": life, "life": life})


func _process(delta: float) -> void:
	for f in _fx:
		f["t"] -= delta
	_fx = _fx.filter(func(f): return f["t"] > 0.0)
	queue_redraw()


func _draw() -> void:
	for f in _fx:
		var k: float = f["t"] / f["life"]
		match f["k"]:
			&"bullet":
				draw_line(f["a"], f["b"], Color(Palette.YELLOW, k), 1.0)
			&"beam":
				draw_line(f["a"], f["b"], Color(Palette.RED, k), 2.0)
				draw_line(f["a"], f["b"], Color(Palette.WHITE, k), 0.5)
			&"shell":
				draw_circle(f["b"], 4.0 + (1.0 - k) * 12.0, Color(Palette.ORANGE, k * 0.6))
			&"pulse":
				draw_arc(f["a"], 4.0 + (1.0 - k) * 30.0, 0, TAU, 24, Color(Palette.BLUE, k), 1.0)
			&"flak":
				draw_line(f["a"], f["b"], Color(Palette.PURPLE, k), 1.0)
				draw_circle(f["b"], 3.0, Color(Palette.PURPLE, k))
