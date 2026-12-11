extends PanelContainer
## Pannello laterale della struttura selezionata: statistiche principali e 2-3 azioni col prezzo.

var s: Structure = null
var _title: Label
var _sub: Label
var _status: Label
var _grid: GridContainer
var _repair: Button
var _demolish: Button
var _timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -300
	offset_top = 52
	offset_bottom = -84
	offset_right = -8
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title = UITheme.title_label("", 11, Palette.YELLOW)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	head.add_child(_title)
	var close := Button.new()
	close.text = "X"
	close.tooltip_text = "Chiudi il pannello [Esc]"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): EventBus.request_select.emit(null))
	head.add_child(close)
	_sub = UITheme.label("", 13, Palette.FOG)
	col.add_child(_sub)
	_status = UITheme.label("", 15)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(_status)
	col.add_child(HSeparator.new())
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 12)
	col.add_child(_grid)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	_repair = Button.new()
	_repair.custom_minimum_size.y = 38
	_repair.focus_mode = Control.FOCUS_NONE
	_repair.pressed.connect(func(): EventBus.request_repair.emit(s))
	col.add_child(_repair)
	_demolish = Button.new()
	_demolish.custom_minimum_size.y = 38
	_demolish.focus_mode = Control.FOCUS_NONE
	_demolish.tooltip_text = "Rimuove la struttura. Rimborso: 50% del valore residuo (costo × stato)."
	_demolish.pressed.connect(func(): EventBus.request_demolish.emit(s))
	col.add_child(_demolish)
	visible = false
	EventBus.structure_selected.connect(_on_selected)


func _on_selected(st: Node) -> void:
	s = st
	visible = s != null
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	if s == null or not is_instance_valid(s):
		visible = false
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.2
		_refresh()


func _row(k: String, v: String, col := Palette.WHITE) -> void:
	_grid.add_child(UITheme.label(k, 14, Palette.FOG))
	_grid.add_child(UITheme.label(v, 14, col))


func _refresh() -> void:
	if s == null or not is_instance_valid(s):
		return
	var d := s.data
	var rec: Dictionary = Stats.record(s.uid)
	_title.text = d.display_name.to_upper()
	var sector_name: String = GameState.world.map.sectors[s.sector].display_name if GameState.world.map.sectors.has(s.sector) else ""
	_sub.text = "#%d  ·  %s" % [s.uid, sector_name]
	for c in _grid.get_children():
		c.queue_free()
	var is_base := d.category == StructureData.Category.BASE
	# stato attuale
	var icons := StructureView.status_icons(s)
	if is_base:
		_status.text = "Vita: %d / %d" % [GameState.base_health, GameState.balance.base_max_health]
		_status.add_theme_color_override("font_color", Palette.WHITE)
	elif d.is_tower():
		var r := s.idle_reason
		var active := r == Structure.IDLE_ACTIVE
		_status.text = "Stato: " + ("attiva" if active else "inattiva — " + StructureInfo.IDLE_NAMES.get(r, String(r)))
		if GameState.phase != GameState.Phase.WAVE:
			_status.text = "Stato: in attesa dell'ondata" + ("" if icons.is_empty() else " (vedi avvisi)")
		_status.add_theme_color_override("font_color", Palette.GREEN if active or GameState.phase != GameState.Phase.WAVE else Palette.ORANGE)
	else:
		_status.text = "Stato: " + ("in funzione" if s.is_working() else "ferma")
		_status.add_theme_color_override("font_color", Palette.GREEN if s.is_working() else Palette.RED)
	if s.shutdown:
		_status.text += "\nFerma: bilancio in rosso!"
	# righe
	if GameState.is_unlocked(&"wear") and not is_base:
		var hp := s.health_pct()
		_row("Usura", "%d%%" % int(hp * 100), Palette.GREEN if hp >= 0.5 else Palette.RED)
	if GameState.is_unlocked(&"energy") and d.energy_use > 0:
		_row("Energia", ("%d%% ricevuta" % int(s.energy_ratio * 100)) if s.powered else "NON COLLEGATA",
			Palette.GREEN if s.powered and s.energy_ratio >= 0.999 else Palette.RED)
	if GameState.is_unlocked(&"energy") and d.energy_output > 0:
		_row("Produce", "%s energia" % StructureInfo._n(d.energy_output * s.wear_efficiency()))
	if GameState.is_unlocked(&"ammo") and d.uses_ammo():
		_row("Munizioni", "%d / %d" % [int(s.ammo), int(d.ammo_capacity)], Palette.GREEN if s.ammo >= d.ammo_per_shot else Palette.RED)
		_row("Deposito vicino", "sì" if s.in_depot_range else "NO", Palette.GREEN if s.in_depot_range else Palette.RED)
	if GameState.is_unlocked(&"ammo") and d.is_depot():
		_row("Scorta deposito", "%d / %d" % [int(s.stock), int(d.depot_capacity)])
	if GameState.is_unlocked(&"ammo") and d.is_factory():
		_row("Produzione", "%s / s" % StructureInfo._n(d.factory_rate))
	if d.income_per_wave > 0:
		_row("Reddito", "%d / ondata" % int(d.income_per_wave * s.wear_efficiency()), Palette.GREEN)
	if d.is_tower():
		_row("Danno inflitto", str(int(rec["damage"])))
		_row("Uccisioni", str(rec["kills"]))
		_row("Costo totale", str(int(rec["spent"])))
		_row("Costo / uccisione", ("%.1f" % (rec["spent"] / rec["kills"])) if rec["kills"] > 0 else "—")
		var idle := StructureInfo.idle_summary(rec)
		_row("Inattiva", ("%d%%" % int(idle[0] * 100)) + (("  (" + idle[1] + ")") if idle[1] != "" else ""),
			Palette.ORANGE if idle[0] > 0.5 else Palette.WHITE)
	if GameState.is_unlocked(&"wear") and d.upkeep > 0:
		_row("Manutenzione", "%d / ondata" % d.upkeep)
	# azioni con il prezzo sul pulsante
	_demolish.visible = not is_base
	_demolish.text = "Demolisci  (%s)" % Rules.fmt_money(Rules.refund(s))
	var wear := GameState.is_unlocked(&"wear") and not is_base
	_repair.visible = wear
	if wear:
		var cost := Rules.repair_cost(s)
		_repair.text = "Ripara  (−%d)" % cost if cost > 0 else "Ripara  (in perfetto stato)"
		_repair.disabled = cost <= 0 or not GameState.can_afford(cost)
		_repair.tooltip_text = "Riporta la struttura al 100%. Costo proporzionale all'usura."
