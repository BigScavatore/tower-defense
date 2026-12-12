extends PanelContainer
## Pannello di una pozza d'acqua: stato, chi la usa e l'azione "Riempi" con i suoi effetti
## immediati e a lungo termine scritti sul pulsante e sotto.

var cell := Vector2i(-1, -1)
var _box: VBoxContainer
var _fill: Button
var _timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -320
	offset_top = 78
	offset_bottom = -84
	offset_right = -8
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.title_label("GHIACCIO", 11, Palette.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close := Button.new()
	close.text = "X"
	close.tooltip_text = "Chiudi [Esc]"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): EventBus.terrain_selected.emit(Vector2i(-1, -1)))
	head.add_child(close)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	col.add_child(_box)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	_fill = Button.new()
	_fill.custom_minimum_size.y = 40
	_fill.focus_mode = Control.FOCUS_NONE
	_fill.tooltip_text = "Spiana la lastra: la casella diventa una piattaforma costruibile. Non si torna indietro."
	_fill.pressed.connect(func(): EventBus.request_fill_pond.emit(cell))
	col.add_child(_fill)
	visible = false
	EventBus.terrain_selected.connect(_on_selected)
	EventBus.structure_selected.connect(func(s): if s: visible = false)
	EventBus.environment_changed.connect(_refresh)


func _on_selected(c: Vector2i) -> void:
	cell = c
	visible = c.x >= 0 and GameState.ponds.has(c)
	_refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if visible and _timer <= 0.0:
		_timer = 0.5
		_refresh()


func _line(t: String, c := Palette.LIGHT, size := 14) -> void:
	var l := UITheme.label(t, size, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	_box.add_child(l)


func _refresh() -> void:
	if not visible:
		return
	UITheme.clear(_box)
	var b := GameState.balance
	var p: Dictionary = GameState.ponds[cell]
	var sec: StringName = GameState.world.map.water_cells.get(cell, &"")
	var e: Dictionary = GameState.env.get(sec, {})
	_line("(%d,%d) · %s" % [cell.x, cell.y, GameState.world.map.sectors[sec].display_name], Palette.SOFT, 13)
	var vol: float = p["volume"]
	_line("Ghiaccio: %d / %d%s" % [int(vol), int(b.pond_capacity), "  ▼ QUASI ESAURITO" if vol < b.pond_capacity * 0.15 else ""],
		Palette.BAD if vol < b.pond_capacity * 0.15 else Palette.LIGHT, 16)
	var bar := ProgressBar.new()
	bar.max_value = b.pond_capacity
	bar.value = vol
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	_box.add_child(bar)
	_line("Si riforma a ondata: +%d (riserva dell'asteroide %d%%)" % [int(b.pond_recharge * e.get("aquifer", 100.0) / 100.0), int(e.get("aquifer", 100.0))])
	var pol: float = e.get("pollution", 0.0)
	_line("Detriti in orbita: %d%s" % [int(pol), "  ! micrometeoriti" if pol >= b.polluted_threshold else ""],
		Palette.BAD if pol >= b.polluted_threshold else Palette.LIGHT)
	_line("Stabilità dell'asteroide: %d%%" % int(e.get("stability", 100.0)), Palette.BAD if e.get("stability", 100.0) < b.tremor_threshold else Palette.LIGHT)
	var users: Array = []
	for s in GameState.structures:
		if s.data.water_use > 0.0 and s.cool_pond == cell:
			users.append("%s (−%d)" % [Advisor.label(s), int(s.data.water_use)])
	_line("Raffredda: " + (", ".join(users) if not users.is_empty() else "nessuno"), Palette.SOFT)
	_box.add_child(HSeparator.new())
	_line("Se la spiani:", Palette.WHITE)
	_line("• subito: +1 casella costruibile", Palette.GOOD)
	_line("• a lungo termine: riserva di ghiaccio dell'asteroide −%d%%, stabilità −%d%%, una fonte di raffreddamento in meno per Reattori, Fregate laser e Fonderie" % [int(b.fill_aquifer_loss), int(b.fill_instability)], Palette.WARN)
	var occupied := GameState.world.map.structure_at(cell) != null
	_fill.text = "Spiana il ghiaccio  (−%d)" % int(b.fill_pond_cost)
	_fill.disabled = occupied or not GameState.can_afford(b.fill_pond_cost) or not GameState.world.map.is_open(cell)
