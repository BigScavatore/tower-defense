extends PanelContainer
## Barra in alto: soldi, saldo previsto, energia, ondata, vita Base. Al centro la modalità attiva.

var _money: Label
var _forecast: Label
var _energy: Label
var _wave: Label
var _base: Label
var _mode: Label
var _phase: Label
var _preview: Dictionary = {}
var _forecast_value := 0.0
var _energy_info := {"produced": 0.0, "required": 0.0}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = 64
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	add_child(row)
	_money = _stat(row, "Soldi disponibili. Si guadagnano con le taglie e le miniere.")
	_forecast = _stat(row, "Saldo previsto della prossima ondata: taglie + miniere − manutenzione − munizioni − trasporto.")
	_energy = _stat(row, "Energia prodotta / richiesta da tutte le reti.")
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 2)
	row.add_child(mid)
	_mode = UITheme.title_label("", 12, Palette.ACCENT)
	_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_mode)
	_phase = UITheme.label("", 13, Palette.SOFT)
	_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_phase)
	_wave = _stat(row, "Numero di ondata e nemici in arrivo.")
	_base = _stat(row, "Vita della Stazione madre. A zero la partita finisce.")
	EventBus.mode_changed.connect(_on_mode)
	EventBus.wave_preview_ready.connect(func(i): _preview = i)
	EventBus.forecast_updated.connect(func(v): _forecast_value = v)
	EventBus.energy_updated.connect(func(i): _energy_info = i)
	_on_mode(Mode.INSPECT, null)


func _stat(parent: Control, tip: String) -> Label:
	var l := UITheme.label("", 16)
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(l)
	return l


func _on_mode(m: int, def: Resource) -> void:
	var t: String = Mode.NAMES[m]
	if m == Mode.BUILD and def:
		t += ": " + def.display_name.to_upper()
	_mode.text = t
	_mode.add_theme_color_override("font_color", Palette.BAD if m == Mode.DEMOLISH else Palette.ACCENT)


func _process(_d: float) -> void:
	_money.text = ("Soldi  %d" % int(GameState.money)) + ("  ▼ IN ROSSO" if GameState.money < 0 else "")
	_money.add_theme_color_override("font_color", Palette.BAD if GameState.money < 0 else Palette.ACCENT)
	_forecast.text = "Saldo previsto  %s" % Rules.fmt_money(_forecast_value)
	_forecast.add_theme_color_override("font_color", Palette.GOOD if _forecast_value >= 0 else Palette.BAD)
	_energy.visible = GameState.is_unlocked(&"energy")
	var p: float = _energy_info["produced"]
	var r: float = _energy_info["required"]
	var off: int = _energy_info.get("unpowered", 0)
	_energy.text = "Energia  %d / %d" % [int(round(p)), int(round(r))] + ("  (%d scollegate)" % off if off > 0 else "")
	_energy.add_theme_color_override("font_color", Palette.GOOD if p >= r and off == 0 else (Palette.WARN if p >= r else Palette.BAD))
	var w := "Ondata  %d" % GameState.wave
	if GameState.phase == GameState.Phase.PREP and not _preview.is_empty():
		var parts: Array = []
		for k in _preview["by_type"]:
			parts.append("%d %s" % [_preview["by_type"][k], k])
		w += "  ·  in arrivo %d%s" % [_preview["count"], " (EVENTO)" if _preview["event"] else ""]
		_wave.tooltip_text = "Prossima ondata: " + ", ".join(parts)
	elif GameState.phase == GameState.Phase.WAVE:
		w += "  ·  in campo %d" % GameState.enemies.size()
	_wave.text = w
	_base.text = "Stazione  %d/%d" % [GameState.base_health, GameState.balance.base_max_health]
	_base.add_theme_color_override("font_color", Palette.GOOD if GameState.base_health > GameState.balance.base_max_health / 2 else Palette.BAD)
	match GameState.phase:
		GameState.Phase.PREP:
			_phase.text = "PREPARAZIONE — nessun limite di tempo"
			if GameState.money < 0.0:
				var need := GameState.balance.red_waves_for_shutdown
				_phase.text = "IN ROSSO da %d/%d ondate: %s" % [GameState.red_streak, need,
					"alcune strutture si fermeranno!" if GameState.red_streak >= need else "torna in positivo!"]
		GameState.Phase.WAVE: _phase.text = "ONDATA IN CORSO" + ("  —  IN PAUSA" if get_tree().paused else "")
		_: _phase.text = "BASE DISTRUTTA"
	var warn := GameState.phase != GameState.Phase.PREP or GameState.money < 0.0
	_phase.add_theme_color_override("font_color", Palette.WARN if warn else Palette.SOFT)
