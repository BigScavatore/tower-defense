class_name EnemyView
extends Node2D
## Grafica di un nemico chibi: sprite che saltella, espressione ferita, barra vita.

var e: Enemy
var _sprite: Sprite2D
var _t := 0.0


func _ready() -> void:
	e = get_parent()
	_sprite = Sprite2D.new()
	_sprite.texture = Art.enemy(e.data)
	add_child(_sprite)
	_t = randf() * TAU
	if e.data.flying:
		z_index = 5


func _process(delta: float) -> void:
	_t += delta * (10.0 if not e.data.flying else 6.0)
	_sprite.position.y = -absf(sin(_t)) * 1.5 - (6.0 if e.data.flying else 0.0)
	var hurt := e.hp < e.max_hp * 0.5
	_sprite.texture = Art.enemy(e.data, hurt)
	_sprite.modulate = Palette.ORE.lightened(0.4) if e.is_slowed() else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if e.data.flying:
		draw_circle(Vector2(0, 6), 3.0, Color(Palette.INK, 0.35))
	if e.hp < e.max_hp:
		var w := 12.0
		var y := -10.0 - (6.0 if e.data.flying else 0.0)
		draw_rect(Rect2(-w / 2, y, w, 2), Palette.INK)
		draw_rect(Rect2(-w / 2, y, w * clampf(e.hp / e.max_hp, 0, 1), 2), Palette.GREEN if e.hp > e.max_hp * 0.5 else Palette.RED)
