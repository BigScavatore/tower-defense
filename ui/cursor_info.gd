extends PanelContainer
## Riquadro che segue il mouse con costo, manutenzione e collegamenti dell'anteprima.

var _box: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UITheme.panel_style(Palette.INK, Palette.STEEL, 0.9))
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 0)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	visible = false
	EventBus.cursor_info.connect(_on_info)


func _on_info(lines: Array) -> void:
	for c in _box.get_children():
		c.queue_free()
	visible = not lines.is_empty()
	for l in lines:
		var lab := UITheme.label(l[0], 14, l[1])
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(lab)
	reset_size()


func _process(_d: float) -> void:
	if visible:
		var p := get_viewport().get_mouse_position() + Vector2(20, 18)
		var vs := get_viewport_rect().size
		p.x = minf(p.x, vs.x - size.x - 4)
		p.y = minf(p.y, vs.y - size.y - 80)
		position = p
