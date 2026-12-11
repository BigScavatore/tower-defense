extends HBoxContainer
## Pulsanti dei livelli di visualizzazione (uno alla volta), in alto a sinistra.

var _buttons: Dictionary = {}
const LAYERS := [
	["network", "Rete", "E", "Rete elettrica: collegamenti e torri senza energia.", &"energy"],
	["supply", "Rifornimenti", "R", "Depositi, fabbriche e raggi di rifornimento.", &"ammo"],
	["heat", "Calore", "H", "Mappa di calore: dove passano, dove muoiono e dove sfondano i nemici.", &"heatmap"],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 8
	offset_top = 78
	add_theme_constant_override("separation", 4)
	var l := UITheme.label("Livello:", 14, Palette.SOFT)
	add_child(l)
	for x in LAYERS:
		var b := Button.new()
		b.text = "%s [%s]" % [x[1], x[2]]
		b.toggle_mode = true
		b.tooltip_text = x[3] + " Premi di nuovo per spegnerlo."
		b.focus_mode = Control.FOCUS_NONE
		var id: String = x[0]
		b.pressed.connect(func(): EventBus.request_layer.emit(id))
		add_child(b)
		_buttons[id] = b
	EventBus.layer_changed.connect(func(cur):
		for k in _buttons:
			_buttons[k].set_pressed_no_signal(k == cur or (k == "heat" and cur.begins_with("heat"))))


func _process(_d: float) -> void:
	var any := false
	for x in LAYERS:
		var ok := GameState.is_unlocked(x[4])
		_buttons[x[0]].visible = ok
		any = any or ok
	visible = any
