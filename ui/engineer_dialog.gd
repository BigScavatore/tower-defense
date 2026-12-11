extends PanelContainer
## Riquadro di dialogo dell'ingegnera: ritratto pixel + 1-2 righe. Si chiude con un clic.
## Più messaggi vengono mostrati uno dopo l'altro.

const ENGINEER_NAME := "KIRA, INGEGNERA CAPO"

var _queue: Array = []
var _title: Label
var _text: Label
var _more: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_left = -280
	offset_right = 280
	offset_bottom = -84
	offset_top = -84
	custom_minimum_size = Vector2(560, 0)
	add_theme_stylebox_override("panel", UITheme.panel_style(Palette.NIGHT, Palette.PINK, 0.97))
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Clic per chiudere"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var portrait := TextureRect.new()
	portrait.texture = Art.scaled(Art.portrait(), 3)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var who := UITheme.title_label(ENGINEER_NAME, 9, Palette.PINK)
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(who)
	_title = UITheme.title_label("", 12, Palette.YELLOW)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_title)
	_text = UITheme.label("", 16)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text.custom_minimum_size.x = 420
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_text)
	_more = UITheme.label("", 13, Palette.FOG)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_more)
	visible = false
	EventBus.engineer_says.connect(say)


func say(title: String, text: String) -> void:
	_queue.append([title, text])
	if not visible:
		_next()


func _next() -> void:
	if _queue.is_empty():
		visible = false
		return
	var m: Array = _queue.pop_front()
	_title.text = m[0]
	_text.text = m[1]
	_more.text = "clic per continuare (%d)" % _queue.size() if not _queue.is_empty() else "clic per chiudere"
	visible = true
	offset_top = offset_bottom


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_next()
