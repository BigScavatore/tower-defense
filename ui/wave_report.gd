extends PanelContainer
## Rapporto breve a fine ondata: saldo, torre migliore, torre peggiore, sprechi principali.

var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_theme_stylebox_override("panel", UITheme.panel_style(Palette.DARK, Palette.ACCENT, 0.97))
	custom_minimum_size = Vector2(520, 0)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	add_child(_box)
	visible = false
	EventBus.wave_closed.connect(_on_wave_closed)
	EventBus.wave_started.connect(func(_w): visible = false)
	EventBus.request_overview.connect(func(): visible = false)


func _on_wave_closed(w: int) -> void:
	if GameState.phase == GameState.Phase.GAMEOVER:
		return
	UITheme.clear(_box)
	_box.add_child(UITheme.title_label("RAPPORTO ONDATA %d" % w, 14, Palette.ACCENT))
	var last: Dictionary = Stats.history.back() if not Stats.history.is_empty() else {}
	var bal: float = last.get("operating", 0.0)
	_box.add_child(UITheme.label("Saldo dell'ondata:  %s   (entrate %d, uscite %d)" % [Rules.fmt_money(bal), int(last.get("income", 0)), int(last.get("costs", 0))],
		18, Palette.GOOD if bal >= 0 else Palette.BAD))
	# migliore e peggiore per costo per uccisione nell'ondata
	var best: Structure = null
	var best_v := INF
	var worst: Structure = null
	var worst_v := -1.0
	for s in GameState.structures:
		if not s.data.is_tower():
			continue
		var lw := Stats.last_wave(s.uid)
		if lw.is_empty():
			continue
		var cpk: float = lw["cost"] / lw["kills"] if lw["kills"] > 0 else INF
		if lw["kills"] > 0 and (cpk < best_v or (cpk == best_v and lw["kills"] > Stats.last_wave(best.uid)["kills"])):
			best_v = cpk
			best = s
		var wv: float = cpk if cpk < INF else 1e9 + lw["cost"]
		if wv > worst_v:
			worst_v = wv
			worst = s
	if best:
		var bk: int = Stats.last_wave(best.uid)["kills"]
		var btxt := "%d uccisioni, %.1f per uccisione" % [bk, best_v] if best_v > 0.0 else "%d uccisioni a costo zero" % bk
		_box.add_child(UITheme.label("Torre migliore:  %s — %s" % [Advisor.label(best), btxt], 15, Palette.GOOD))
	if worst and worst != best:
		var lw := Stats.last_wave(worst.uid)
		var txt := "%d uccisioni, %.1f per uccisione" % [lw["kills"], worst_v] if lw["kills"] > 0 else ("nessuna uccisione (costo %d)" % int(lw["cost"]) if lw["cost"] >= 1.0 else "nessuna uccisione")
		_box.add_child(UITheme.label("Torre peggiore:  %s — %s" % [Advisor.label(worst), txt], 15, Palette.BAD))
	_box.add_child(UITheme.label("Sprechi principali:", 15, Palette.WHITE))
	var wastes := _wastes(last.get("ledger", {}))
	if wastes.is_empty():
		_box.add_child(UITheme.label("   nessuno di rilievo", 14, Palette.SOFT))
	for x in wastes.slice(0, 3):
		_box.add_child(UITheme.label("   • " + x, 14, Palette.WARN))
	var effects := Stats.consequences.filter(func(e): return e["kind"] == "effect" and e["wave"] == w)
	if not effects.is_empty():
		_box.add_child(UITheme.label("Conseguenze delle scelte passate:", 15, Palette.WHITE))
		for e in effects.slice(0, 3):
			_box.add_child(UITheme.label("   ! " + e["text"], 14, Palette.BAD))
			if not e["causes"].is_empty():
				_box.add_child(UITheme.label("       ← " + String(e["causes"][0]), 13, Palette.SOFT))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	var open := Button.new()
	open.text = "Apri Panoramica [Tab]"
	open.tooltip_text = "Bilancio dettagliato, tabella delle strutture, logistica e problemi."
	open.focus_mode = Control.FOCUS_NONE
	open.pressed.connect(func(): EventBus.request_overview.emit())
	row.add_child(open)
	var close := Button.new()
	close.text = "Chiudi"
	close.tooltip_text = "Chiudi il rapporto e torna alla preparazione."
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): visible = false)
	row.add_child(close)
	visible = true
	offset_top = offset_bottom
	reset_size()
	position = (get_viewport_rect().size - get_combined_minimum_size()) * 0.5


## Sprechi: tempo perso dalle torri per motivo, trasporto, riparazioni.
func _wastes(ledger: Dictionary) -> Array:
	var idle := {}
	for s in GameState.structures:
		if s.data.is_tower():
			var lw := Stats.last_wave(s.uid)
			if lw.is_empty():
				continue
			for k in lw["time"]:
				if k != &"attiva" and k != &"bersagli":
					idle[k] = idle.get(k, 0.0) + lw["time"][k]
	var items: Array = []
	for k in idle:
		if idle[k] >= 1.0:
			items.append([idle[k], "Torri ferme per %s: %d secondi-torre in totale" % [StructureInfo.IDLE_NAMES.get(k, String(k)), int(idle[k])]])
	var tr: float = -ledger.get(&"trasporto", 0.0)
	if tr >= 1.0:
		items.append([tr * 3.0, "Trasporto munizioni: %d (depositi lontani dalle torri)" % int(tr)])
	var rp: float = -ledger.get(&"riparazioni", 0.0)
	if rp >= 1.0:
		items.append([rp * 2.0, "Riparazioni: %d" % int(rp)])
	items.sort_custom(func(a, b): return a[0] > b[0])
	return items.map(func(x): return x[1])
