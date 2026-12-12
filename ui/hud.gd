extends Control
## Radice dell'interfaccia: compone barre, menu, pannelli e avvisi.

var _gameover: PanelContainer
var _paused: Label


func _ready() -> void:
	theme = UITheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(preload("res://ui/top_bar.gd"))
	_add(preload("res://ui/bottom_bar.gd"))
	_add(preload("res://ui/build_menu.gd"))
	_add(preload("res://ui/side_panel.gd"))
	_add(preload("res://ui/terrain_panel.gd"))
	_add(preload("res://ui/banner.gd"))
	_add(preload("res://ui/layer_bar.gd"))
	_add(preload("res://ui/layer_legend.gd"))
	_paused = UITheme.title_label("PAUSA", 28, Palette.WHITE)
	_paused.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_paused.position.y = 70
	_paused.add_theme_constant_override("outline_size", 8)
	_paused.add_theme_color_override("font_outline_color", Palette.BLACK)
	_paused.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paused.visible = false
	add_child(_paused)
	EventBus.pause_changed.connect(func(p): _paused.visible = p)
	EventBus.shutdown_applied.connect(func(n):
		get_tree().call_group("banner", "show_banner", "BILANCIO IN ROSSO", "%d strutture ferme per questa ondata" % n, Palette.BAD, 2.5))
	_add(preload("res://ui/engineer_dialog.gd"))
	_add(preload("res://ui/sector_choice.gd"))
	_add(preload("res://ui/wave_report.gd"))
	_build_gameover()
	_add(preload("res://ui/cursor_info.gd"))
	_add(preload("res://ui/overview.gd"))


func _add(script: Script) -> Control:
	var c: Control = script.new()
	add_child(c)
	return c


func _build_gameover() -> void:
	_gameover = PanelContainer.new()
	_gameover.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_gameover.add_theme_stylebox_override("panel", UITheme.panel_style(Palette.BLACK, Palette.BAD))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_gameover.add_child(col)
	col.add_child(UITheme.title_label("BASE DISTRUTTA", 24, Palette.BAD))
	var info := UITheme.label("", 16)
	info.name = "Info"
	col.add_child(info)
	var b := Button.new()
	b.text = "Nuova partita"
	b.tooltip_text = "Ricomincia da capo."
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(func(): EventBus.request_new_game.emit())
	col.add_child(b)
	_gameover.visible = false
	add_child(_gameover)
	EventBus.game_over.connect(func():
		info.text = "Hai resistito fino all'ondata %d." % GameState.wave
		_gameover.visible = true
		_gameover.reset_size()
		_gameover.position = (get_viewport_rect().size - _gameover.size) * 0.5)
