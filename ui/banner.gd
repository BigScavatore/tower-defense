extends VBoxContainer
## Avviso grande al centro dello schermo (inizio ondata, preparazione, eventi).

var _title: Label
var _sub: Label
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	_title = UITheme.title_label("", 34)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Palette.BLACK)
	add_child(_title)
	_sub = UITheme.label("", 20, Palette.WHITE)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_constant_override("outline_size", 6)
	_sub.add_theme_color_override("font_outline_color", Palette.BLACK)
	add_child(_sub)
	modulate.a = 0.0
	add_to_group("banner")
	EventBus.wave_started.connect(_on_wave_started)
	EventBus.prep_started.connect(func(w):
		if w == 1:
			show_banner("PREPARAZIONE", "Costruisci con calma, poi avvia l'ondata %d" % w, Palette.GOOD, 1.6))
	EventBus.wave_preview_ready.connect(func(i): _preview = i)


var _preview: Dictionary = {}


func _on_wave_started(w: int) -> void:
	var sub := ""
	if not _preview.is_empty():
		var parts: Array = []
		for k in _preview["by_type"]:
			parts.append("%d %s" % [_preview["by_type"][k], k])
		sub = ", ".join(parts)
		if _preview["event"]:
			sub = "ONDATA EVENTO!  " + sub
	show_banner("ONDATA %d" % w, sub, Palette.BAD if _preview.get("event", false) else Palette.WARN, 2.2)


func show_banner(title: String, sub: String, col: Color, secs := 2.0) -> void:
	_title.text = title
	_title.add_theme_color_override("font_color", col)
	_sub.text = sub
	reset_size()
	position = (get_viewport_rect().size - size) * 0.5 - Vector2(0, 80)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	modulate.a = 1.0
	_tween.tween_interval(secs)
	_tween.tween_property(self, "modulate:a", 0.0, 0.6)
