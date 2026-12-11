extends Control
## Interfaccia minima (Tappa 1): soldi, ondata, vita Base, pulsante Avvia ondata.

var _info: Label
var _start: Button
var _hint: Label


func _ready() -> void:
	theme = UITheme.build()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(top)
	_info = UITheme.label("")
	top.add_child(_info)
	_start = Button.new()
	_start.text = "Avvia ondata [Invio]"
	_start.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_start.position = Vector2(-240, -60)
	_start.size = Vector2(220, 44)
	_start.pressed.connect(GameState.start_wave)
	add_child(_start)
	_hint = UITheme.label("[B] Mitragliera   clic sinistro: piazza   clic destro/Esc: annulla", 14, Palette.FOG)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(16, -40)
	add_child(_hint)


func _process(_delta: float) -> void:
	var phase := "PREPARAZIONE" if GameState.phase == GameState.Phase.PREP else "ONDATA"
	if GameState.phase == GameState.Phase.GAMEOVER:
		phase = "BASE DISTRUTTA"
	_info.text = "Soldi: %d    Ondata: %d    Base: %d/%d    Fase: %s" % [
		int(GameState.money), GameState.wave, GameState.base_health, GameState.balance.base_max_health, phase]
	_start.disabled = GameState.phase != GameState.Phase.PREP
