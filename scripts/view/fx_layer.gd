extends Node2D
## Effetti visivi dei colpi in stile sala giochi (blocchi di pixel). Nessuna logica di gioco.

const P := 4.0
var _fx: Array = []


func _ready() -> void:
	EventBus.fx_shot.connect(_on_shot)


func _on_shot(from: Vector2, to: Vector2, kind: StringName) -> void:
	var life := 0.1
	match kind:
		&"shell": life = 0.36
		&"pulse": life = 0.45
		&"beam": life = 0.12
	_fx.append({"a": from - Vector2(0, 20), "b": to - Vector2(0, 40), "k": kind, "t": life, "life": life})


func _process(delta: float) -> void:
	for f in _fx:
		f["t"] -= delta
	_fx = _fx.filter(func(f): return f["t"] > 0.0)
	queue_redraw()


func _px(p: Vector2, s := P, c := Palette.WHITE) -> void:
	draw_rect(Rect2((p / 2.0).floor() * 2.0 - Vector2(s, s) * 0.5, Vector2(s, s)), c)


func _draw() -> void:
	for f in _fx:
		var k: float = f["t"] / f["life"]
		var a: Vector2 = f["a"]
		var b: Vector2 = f["b"]
		match f["k"]:
			&"bullet":
				# proiettile: due blocchi che volano verso il bersaglio
				var p := a.lerp(b, 1.0 - k)
				_px(p, 6)
				_px(p.lerp(a, 0.08), 4, Palette.LIGHT)
				if k < 0.3:
					for d in [Vector2(-6, 0), Vector2(6, 0), Vector2(0, -6), Vector2(0, 6)]:
						_px(b + d, 4)
			&"beam":
				var n := int(a.distance_to(b) / 6.0)
				for i in n:
					_px(a.lerp(b, float(i) / maxf(n, 1)), 6 if i % 2 == 0 else 4)
				_px(b, 10)
			&"shell":
				var r := 10.0 + (1.0 - k) * 52.0
				var steps := 16
				for i in steps:
					var ang := TAU * i / steps
					_px(b + Vector2(cos(ang), sin(ang) * 0.6) * r, 8 if k > 0.5 else 4)
				if k > 0.6:
					draw_rect(Rect2(b - Vector2(10, 8), Vector2(20, 16)), Palette.WHITE)
			&"pulse":
				var r := 16.0 + (1.0 - k) * 110.0
				var steps := 24
				for i in steps:
					if i % 2 == 0:
						var ang := TAU * i / steps
						_px(a + Vector2(0, 20) + Vector2(cos(ang), sin(ang) * 0.6) * r, 4)
