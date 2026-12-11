class_name EnemyView
extends Node2D
## Grafica di un nemico chibi: sprite che saltella, espressione ferita, barra vita.

const SCALE := 0.9
var e: Enemy
var _sprite: Sprite2D
var _t := 0.0


func _ready() -> void:
	e = get_parent()
	_sprite = Sprite2D.new()
	_sprite.texture = Art.enemy(e.data)
	_sprite.scale = Vector2.ONE * SCALE
	add_child(_sprite)
	_t = randf() * TAU
	if e.data.flying:
		z_index = 5


func _lift() -> float:
	return 26.0 if e.data.flying else 0.0


func _process(delta: float) -> void:
	_t += delta * (10.0 if not e.data.flying else 5.0)
	_sprite.position.y = -12.0 - absf(sin(_t)) * 4.0 - _lift()
	_sprite.texture = Art.enemy(e.data, e.hp < e.max_hp * 0.5)
	# rallentato: più scuro e "congelato"
	_sprite.modulate = Color(0.55, 0.55, 0.6) if e.is_slowed() else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if e.data.flying:
		draw_set_transform(Vector2(0, 14), 0, Vector2(1, 0.35))
		draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.4))
		draw_set_transform(Vector2.ZERO)
	if e.is_slowed():
		draw_arc(Vector2(0, 10), 22, 0, TAU, 32, Color(Palette.WHITE, 0.6), 1.5)
	if e.hp < e.max_hp:
		var w := 40.0
		var y := -46.0 - _lift()
		var f := clampf(e.hp / e.max_hp, 0, 1)
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 6), Palette.BLACK)
		draw_rect(Rect2(-w / 2, y, w * f, 4), Palette.WHITE if f > 0.5 else Palette.SOFT)
