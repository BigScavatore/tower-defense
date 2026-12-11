extends PanelContainer
## Barra in basso: modalità, livelli di visualizzazione, controlli di fase (Avvia / Pausa / Velocità).

var _mode_buttons: Dictionary = {}
var _layer_buttons: Dictionary = {}
var _start: Button
var _pause: Button
var _speed_buttons: Array = []
var _hint: Label
var _wave_box: HBoxContainer
var _overview: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size.y = 74
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	_hint = UITheme.label("", 13, Palette.FOG)
	col.add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_mode_buttons[Mode.BUILD] = _big(row, "Costruisci", "B", "Scegli una struttura e piazzala sulla mappa. Vedrai costo, raggio e collegamenti prima di confermare.",
		func(): EventBus.request_mode.emit(Mode.BUILD, null), _icon_build())
	_mode_buttons[Mode.LINK] = _big(row, "Rete", "C", "Piazza tralicci per estendere la rete elettrica. Mostra la rete.",
		func(): EventBus.request_mode.emit(Mode.LINK, null), Art.icon("energy"))
	_mode_buttons[Mode.INSPECT] = _big(row, "Ispeziona", "I", "Clic su una struttura per vederne statistiche e azioni.",
		func(): EventBus.request_mode.emit(Mode.INSPECT, null), Art.icon("wrench"))
	_mode_buttons[Mode.DEMOLISH] = _big(row, "Demolisci", "X", "Rimuovi una struttura. Rimborso: 50% del valore residuo.",
		func(): EventBus.request_mode.emit(Mode.DEMOLISH, null), Art.icon("stop"))
	_overview = _big(row, "Panoramica", "Tab", "Bilancio, strutture, logistica e problemi. Mette in pausa il gioco.",
		func(): EventBus.request_overview.emit(), null)
	_overview.visible = false
	row.add_child(VSeparator.new())
	# livelli di visualizzazione (uno alla volta)
	var layers := [["network", "Rete", "E", "Mostra la rete elettrica: collegamenti e torri senza energia."],
		["supply", "Rifornimenti", "R", "Mostra depositi, fabbriche e raggi di rifornimento."],
		["heat", "Calore", "H", "Mappa di calore: dove passano, dove muoiono e dove sfondano i nemici."]]
	for l in layers:
		var b := Button.new()
		b.text = "%s [%s]" % [l[1], l[2]]
		b.toggle_mode = true
		b.tooltip_text = l[3]
		b.custom_minimum_size = Vector2(0, 44)
		b.focus_mode = Control.FOCUS_NONE
		var id: String = l[0]
		b.pressed.connect(func(): EventBus.request_layer.emit(id))
		row.add_child(b)
		_layer_buttons[id] = b
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_wave_box = HBoxContainer.new()
	_wave_box.add_theme_constant_override("separation", 4)
	row.add_child(_wave_box)
	_pause = Button.new()
	_pause.custom_minimum_size = Vector2(130, 44)
	_pause.tooltip_text = "Metti in pausa o riprendi l'ondata. In pausa puoi comunque costruire."
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.pressed.connect(func(): EventBus.request_pause.emit(not get_tree().paused))
	_wave_box.add_child(_pause)
	for i in 3:
		var b := Button.new()
		b.text = "x%d [F%d]" % [i + 1, i + 1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(76, 44)
		b.tooltip_text = "Velocità di gioco x%d" % (i + 1)
		b.focus_mode = Control.FOCUS_NONE
		var sp := i + 1
		b.pressed.connect(func(): EventBus.request_speed.emit(sp))
		_wave_box.add_child(b)
		_speed_buttons.append(b)
	_start = Button.new()
	_start.text = "AVVIA ONDATA  [Invio]"
	_start.add_theme_font_override("font", UITheme.title_font())
	_start.add_theme_font_size_override("font_size", 12)
	_start.custom_minimum_size = Vector2(250, 48)
	_start.tooltip_text = "Fa partire la prossima ondata. Prima di farlo puoi costruire senza limiti di tempo."
	_start.focus_mode = Control.FOCUS_NONE
	var sb := UITheme.panel_style(Palette.GREEN.darkened(0.35), Palette.GREEN, 1.0)
	_start.add_theme_stylebox_override("normal", sb)
	var sbh := UITheme.panel_style(Palette.GREEN.darkened(0.15), Palette.WHITE, 1.0)
	_start.add_theme_stylebox_override("hover", sbh)
	_start.pressed.connect(GameState.start_wave)
	row.add_child(_start)
	EventBus.mode_changed.connect(_on_mode)
	EventBus.speed_changed.connect(_on_speed)
	EventBus.pause_changed.connect(func(_p): _refresh())
	EventBus.phase_changed.connect(func(_p): _refresh())
	EventBus.layer_changed.connect(_on_layer)
	_on_mode(Mode.INSPECT, null)
	_on_speed(1)
	_refresh()


func _icon_build() -> Texture2D:
	return Art.structure(GameState.defs[&"machinegun"])


func _big(parent: Control, text: String, key: String, tip: String, cb: Callable, icon: Texture2D) -> Button:
	var b := Button.new()
	b.text = "%s [%s]" % [text, key]
	b.icon = Art.scaled(icon, 16 / icon.get_width() + 1) if icon else null
	b.toggle_mode = true
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(0, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _on_mode(m: int, _def: Resource) -> void:
	for k in _mode_buttons:
		_mode_buttons[k].set_pressed_no_signal(k == m)
	_hint.text = Mode.HINTS[m]


func _on_speed(s: int) -> void:
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i + 1 == s)


func _on_layer(id: String) -> void:
	for k in _layer_buttons:
		_layer_buttons[k].set_pressed_no_signal(k == id)


func _refresh() -> void:
	var prep := GameState.phase == GameState.Phase.PREP
	_start.visible = prep
	_wave_box.visible = GameState.phase == GameState.Phase.WAVE
	_pause.text = "Riprendi [Spazio]" if get_tree().paused else "Pausa [Spazio]"


func _process(_d: float) -> void:
	var energy := GameState.is_unlocked(&"energy")
	_mode_buttons[Mode.LINK].disabled = not energy
	_mode_buttons[Mode.LINK].tooltip_text = "Piazza tralicci per estendere la rete elettrica." if energy else "Si sblocca quando compare l'energia."
	_layer_buttons["network"].visible = energy
	_layer_buttons["supply"].visible = GameState.is_unlocked(&"ammo")
	_layer_buttons["heat"].visible = false
