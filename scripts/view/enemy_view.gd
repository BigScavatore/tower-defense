class_name EnemyView
extends Node2D
## Grafica di un nemico in pixel art: 2 pose che si alternano (passo / battito d'ali),
## espressione ferita sotto metà vita, barra vita.

const STEP_TIME := 0.22
var e: Enemy
var _sprite: Sprite2D
var _t := 0.0
var _frame := 0


func _ready() -> void:
	e = get_parent()
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	_t = randf() * STEP_TIME
	if e.data.flying:
		z_index = 5
	_update_texture()


func _lift() -> float:
	return 28.0 if e.data.flying else 0.0


func _update_texture() -> void:
	var tex := Art.enemy(e.data, e.hp < e.max_hp * 0.5, _frame)
	_sprite.texture = tex
	# i piedi sul punto del nemico, a un pixel pieno di distanza per restare sulla griglia
	_sprite.position = Vector2(-tex.get_width() / 2, -tex.get_height() + 12 - _lift()).round()


func _process(delta: float) -> void:
	_t += delta * (1.0 if not e.is_slowed() else 0.5)
	if _t >= STEP_TIME:
		_t -= STEP_TIME
		_frame = 1 - _frame
	_update_texture()
	_sprite.modulate = Color(0.6, 0.6, 0.6) if e.is_slowed() else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if e.data.flying:
		for i in 5:
			draw_rect(Rect2(-14 + i * 6, 10, 4, 4), Color(0, 0, 0, 0.6))
	if e.is_slowed():
		for i in 8:
			var a := TAU * i / 8.0 + _t
			draw_rect(Rect2(Vector2(cos(a), sin(a) * 0.5) * 26 + Vector2(-2, 4), Vector2(4, 4)), Palette.WHITE)
	if e.hp < e.max_hp:
		var w := 40.0
		var y := -100.0 - _lift()
		var f := clampf(e.hp / e.max_hp, 0, 1)
		draw_rect(Rect2(-w / 2 - 2, y - 2, w + 4, 8), Palette.BLACK)
		var segs := 10
		for i in int(ceil(f * segs)):
			draw_rect(Rect2(-w / 2 + i * 4, y, 2, 4), Palette.WHITE)
