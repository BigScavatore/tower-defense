extends PanelContainer
## Menu Costruisci: le strutture sbloccate, con icona, tasto, nome e costo.

var _list: VBoxContainer
var _current: Resource = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 8
	offset_top = -84
	offset_bottom = -84
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	add_child(_list)
	visible = false
	EventBus.mode_changed.connect(_on_mode)


func _on_mode(m: int, def: Resource) -> void:
	visible = m == Mode.BUILD
	_current = def
	if visible:
		_rebuild()


func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	_list.add_child(UITheme.title_label("COSTRUISCI", 10, Palette.FOG))
	var i := 1
	for d in GameState.buildable_defs():
		var b := Button.new()
		b.icon = Art.structure(d)
		b.text = "%d  %s   %d" % [i, d.display_name, d.cost]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(230, 34)
		b.toggle_mode = true
		b.button_pressed = d == _current
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = StructureInfo.describe(d)
		b.disabled = not GameState.can_afford(d.cost)
		var dd: StructureData = d
		b.pressed.connect(func(): EventBus.request_mode.emit(Mode.BUILD, dd))
		_list.add_child(b)
		i += 1
	offset_top = offset_bottom


func _process(_d: float) -> void:
	if not visible:
		return
	var i := 0
	var defs := GameState.buildable_defs()
	for c in _list.get_children():
		if c is Button and i < defs.size():
			c.disabled = not GameState.can_afford(defs[i].cost)
			i += 1
