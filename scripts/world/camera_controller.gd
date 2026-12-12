extends Camera2D
## Camera: WASD/frecce o tasto centrale per spostarsi, rotellina per lo zoom a scatti.

## Scatti che mantengono i pixel quadrati: 1 pixel del disegno = 1, 2, 3 o 4 pixel a schermo.
const ZOOMS := [0.5, 1.0, 1.5, 2.0]
const PAN_SPEED := 900.0

var _zoom_i := 1
var _dragging := false
var bounds := Rect2(0, 0, 768, 576)
var _goal := Vector2.ZERO
var _has_goal := false


func _ready() -> void:
	zoom = Vector2.ONE * ZOOMS[_zoom_i]


## Sposta dolcemente la camera su un punto del mondo.
func focus(p: Vector2) -> void:
	_goal = p
	_has_goal = true


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.01)
	var dir := Vector2.ZERO
	if not _text_focus():
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): dir.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): dir.x += 1
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): dir.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): dir.y += 1
	if dir != Vector2.ZERO:
		_has_goal = false
		position += dir.normalized() * PAN_SPEED * real_dt / zoom.x
	elif _has_goal:
		position = position.lerp(_goal, minf(real_dt * 8.0, 1.0))
		if position.distance_to(_goal) < 0.5:
			_has_goal = false
	position = position.clamp(bounds.position, bounds.end)


func _text_focus() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_set_zoom(_zoom_i + 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_set_zoom(_zoom_i - 1)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_has_goal = false
		position -= event.relative / zoom.x


func _set_zoom(i: int) -> void:
	_zoom_i = clampi(i, 0, ZOOMS.size() - 1)
	zoom = Vector2.ONE * ZOOMS[_zoom_i]
