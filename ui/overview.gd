extends PanelContainer
## Pagina Panoramica a tutto schermo (Tab). Mette in pausa il gioco.
## Schede: Bilancio, Strutture, Logistica, Problemi.

const LineChart := preload("res://ui/line_chart.gd")
const COLS := ["Nome", "Asteroide", "Stato %", "Danno", "Uccisioni", "Costo/ucc.", "Inattività", "Manut./ondata"]

var _tabs: TabContainer
var _balance_box: VBoxContainer
var _chart: Control
var _tree: Tree
var _logistics_box: VBoxContainer
var _problems_box: VBoxContainer
var _env_box: VBoxContainer
var _sort_col := 5
var _sort_asc := true
var _was_paused := false
var _networks: Array = []
var _forecast := 0.0


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", UITheme.panel_style(Palette.BLACK, Palette.MID, 0.97))
	process_mode = Node.PROCESS_MODE_ALWAYS
	var col := VBoxContainer.new()
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.title_label("PANORAMICA", 18, Palette.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.label("Gioco in pausa  ·  salvataggio automatico a ogni preparazione  ", 14, Palette.SOFT))
	var ng := Button.new()
	ng.text = "Nuova partita"
	ng.tooltip_text = "Cancella il salvataggio e ricomincia dall'ondata 1."
	ng.focus_mode = Control.FOCUS_NONE
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Cancellare la partita salvata e ricominciare dall'ondata 1?"
	confirm.ok_button_text = "Sì, ricomincia"
	confirm.cancel_button_text = "Annulla"
	confirm.confirmed.connect(func(): EventBus.request_new_game.emit())
	add_child(confirm)
	ng.pressed.connect(func(): confirm.popup_centered())
	head.add_child(ng)
	var close := Button.new()
	close.text = "Chiudi [Tab]"
	close.tooltip_text = "Torna alla mappa e riprendi il gioco."
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_overview)
	head.add_child(close)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(func(_i): refresh())
	col.add_child(_tabs)
	_build_balance()
	_build_structures()
	_logistics_box = _scroll_tab("Logistica")
	_problems_box = _scroll_tab("Problemi")
	_env_box = _scroll_tab("Ambiente")
	visible = false
	EventBus.request_overview.connect(toggle)
	EventBus.energy_updated.connect(func(i): _networks = i.get("networks", []))
	EventBus.forecast_updated.connect(func(v): _forecast = v)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_overview()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		close_overview()
	else:
		open_overview()


func open_overview(tab := -1) -> void:
	if GameState.phase == GameState.Phase.GAMEOVER:
		return
	if not visible:
		_was_paused = get_tree().paused
	visible = true
	get_tree().paused = true
	if tab >= 0:
		_tabs.current_tab = tab
	refresh()


func close_overview() -> void:
	visible = false
	get_tree().paused = _was_paused


func _scroll_tab(title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	sc.add_child(box)
	return box


func refresh() -> void:
	if not visible or _problems_box == null:
		return
	match _tabs.current_tab:
		0: _refresh_balance()
		1: _refresh_structures()
		2: _refresh_logistics()
		3: _refresh_problems()
		4: _refresh_environment()


# --- BILANCIO -----------------------------------------------------------------

func _build_balance() -> void:
	var root := HBoxContainer.new()
	root.name = "Bilancio"
	root.add_theme_constant_override("separation", 20)
	_tabs.add_child(root)
	_balance_box = VBoxContainer.new()
	_balance_box.custom_minimum_size.x = 420
	root.add_child(_balance_box)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	right.add_child(UITheme.title_label("REDDITO E COSTI — ULTIME 20 ONDATE", 10, Palette.SOFT))
	_chart = LineChart.new()
	_chart.custom_minimum_size = Vector2(400, 300)
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_chart)


func _money_row(grid: GridContainer, name: String, last: float, now: float, bold := false) -> void:
	var sz := 16 if bold else 15
	grid.add_child(UITheme.label(name, sz, Palette.WHITE if bold else Palette.SOFT))
	for v in [last, now]:
		grid.add_child(UITheme.label(Rules.fmt_money(v), sz, Palette.GOOD if v > 0 else (Palette.BAD if v < 0 else Palette.SOFT)))


func _refresh_balance() -> void:
	UITheme.clear(_balance_box)
	var last: Dictionary = Stats.last_ledger
	var now: Dictionary = Stats.ledger
	_balance_box.add_child(UITheme.title_label("BILANCIO", 12, Palette.ACCENT))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 28)
	_balance_box.add_child(g)
	g.add_child(UITheme.label("Voce", 14, Palette.MID))
	g.add_child(UITheme.label("Ultima ondata", 14, Palette.MID))
	g.add_child(UITheme.label("In corso", 14, Palette.MID))
	for k in Stats.INCOME_KEYS + Stats.EXPENSE_KEYS:
		_money_row(g, Stats.KEY_NAMES[k], last.get(k, 0.0), now.get(k, 0.0))
	_money_row(g, "SALDO OPERATIVO", Stats.operating_balance(last), Stats.operating_balance(now), true)
	for k in Stats.INVEST_KEYS:
		_money_row(g, Stats.KEY_NAMES[k], last.get(k, 0.0), now.get(k, 0.0))
	_balance_box.add_child(HSeparator.new())
	var f := UITheme.label("Saldo previsto della prossima ondata:  %s" % Rules.fmt_money(_forecast), 17,
		Palette.GOOD if _forecast >= 0 else Palette.BAD)
	_balance_box.add_child(f)
	_balance_box.add_child(UITheme.label("(taglie attese + miniere − manutenzione − munizioni e trasporto dell'ultima ondata)", 13, Palette.SOFT))
	_balance_box.add_child(UITheme.label("Soldi disponibili: %d" % int(GameState.money), 16, Palette.ACCENT))
	var h: Array = Stats.history.slice(maxi(Stats.history.size() - 20, 0))
	var inc: Array = []
	var cost: Array = []
	var lab: Array = []
	for x in h:
		inc.append(x["income"])
		cost.append(x["costs"])
		lab.append(x["wave"])
	_chart.set_data([{"name": "Reddito", "color": Palette.GOOD, "values": inc},
		{"name": "Costi", "color": Palette.BAD, "values": cost}], lab)


# --- STRUTTURE ------------------------------------------------------------------

func _build_structures() -> void:
	var box := VBoxContainer.new()
	box.name = "Strutture"
	_tabs.add_child(box)
	box.add_child(UITheme.label("Clic sull'intestazione per ordinare · clic su una riga per andare alla struttura · ▲ riga scura: migliori 20% · ▼ riga chiara: peggiori 20% (costo per uccisione)", 13, Palette.SOFT))
	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.columns = COLS.size()
	_tree.column_titles_visible = true
	_tree.hide_root = true
	_tree.select_mode = Tree.SELECT_ROW
	for i in COLS.size():
		_tree.set_column_title(i, COLS[i])
		_tree.set_column_expand(i, true)
	_tree.set_column_expand_ratio(0, 2)
	_tree.set_column_expand_ratio(6, 2)
	_tree.column_title_clicked.connect(_on_title_clicked)
	_tree.item_selected.connect(_on_row_selected)
	box.add_child(_tree)


func _on_title_clicked(column: int, _mb: int) -> void:
	if column == _sort_col:
		_sort_asc = not _sort_asc
	else:
		_sort_col = column
		_sort_asc = true
	_refresh_structures()


func _row_values(s: Structure) -> Array:
	var rec := Stats.record(s.uid)
	var idle: Array = Stats.idle_from_time(rec["time"])
	var sector_name: String = GameState.world.map.sectors[s.sector].display_name if GameState.world.map.sectors.has(s.sector) else ""
	return [Advisor.label(s), sector_name, s.health_pct() * 100.0, rec["damage"], rec["kills"],
		Stats.cost_per_kill(s.uid) if s.data.is_tower() else INF, idle[0] if s.data.is_tower() else -1.0,
		s.data.upkeep if GameState.is_unlocked(&"wear") else 0, idle[1]]


func _refresh_structures() -> void:
	_tree.clear()
	var root := _tree.create_item()
	var rows: Array = []
	for s in GameState.structures:
		if s.data.category != StructureData.Category.BASE:
			rows.append([s, _row_values(s)])
	var c := _sort_col
	rows.sort_custom(func(a, b):
		var va = a[1][c]
		var vb = b[1][c]
		return va < vb if _sort_asc else va > vb)
	# migliori/peggiori 20% per costo per uccisione (solo torri)
	var towers: Array = rows.filter(func(r): return r[0].data.is_tower())
	towers.sort_custom(func(a, b):
		if a[1][5] == b[1][5]:
			return Stats.total_cost(a[0].uid) < Stats.total_cost(b[0].uid)
		return a[1][5] < b[1][5])
	var k := int(round(towers.size() * 0.2))
	var best := {}
	var worst := {}
	if towers.size() >= 2:
		k = maxi(k, 1)
		for i in k:
			best[towers[i][0]] = true
			worst[towers[towers.size() - 1 - i][0]] = true
	for r in rows:
		var s: Structure = r[0]
		var v: Array = r[1]
		var it := _tree.create_item(root)
		it.set_metadata(0, s.uid)
		it.set_text(0, v[0])
		it.set_text(1, v[1])
		it.set_text(2, "%d%%" % int(v[2]) if GameState.is_unlocked(&"wear") else "—")
		it.set_text(3, str(int(v[3])) if s.data.is_tower() else "—")
		it.set_text(4, str(v[4]) if s.data.is_tower() else "—")
		it.set_text(5, ("%.1f" % v[5]) if v[5] < INF else "—")
		it.set_text(6, ("%d%% %s" % [int(v[6] * 100), StructureInfo.IDLE_NAMES.get(v[8], "") if v[6] > 0.0 else ""]) if v[6] >= 0.0 else "—")
		it.set_text(7, str(v[7]))
		var bg := Color(0, 0, 0, 0)
		var fg := Palette.LIGHT
		if best.has(s) and not worst.has(s):
			bg = Palette.DIM
			fg = Palette.WHITE
			it.set_text(0, "▲ " + v[0])
		elif worst.has(s):
			bg = Palette.LIGHT
			fg = Palette.BLACK
			it.set_text(0, "▼ " + v[0])
		for i in COLS.size():
			it.set_custom_bg_color(i, bg)
			it.set_custom_color(i, fg)
	for i in COLS.size():
		_tree.set_column_title(i, COLS[i] + ((" ▲" if _sort_asc else " ▼") if i == _sort_col else ""))


func _on_row_selected() -> void:
	var it := _tree.get_selected()
	if it == null:
		return
	go_to(GameState.world.structure_by_uid(it.get_metadata(0)))


func go_to(s: Node) -> void:
	close_overview()
	if s and is_instance_valid(s):
		EventBus.request_mode.emit(Mode.INSPECT, null)
		EventBus.request_focus.emit(s.center())
		EventBus.request_select.emit(s)


# --- LOGISTICA ------------------------------------------------------------------

func _refresh_logistics() -> void:
	var b := _logistics_box
	UITheme.clear(b)
	if GameState.is_unlocked(&"energy"):
		b.add_child(UITheme.title_label("ENERGIA PER RETE", 11, Palette.POWER))
		if _networks.is_empty():
			b.add_child(UITheme.label("Nessuna rete elettrica.", 15, Palette.SOFT))
		for net in _networks:
			var ok: bool = net["ratio"] >= 0.999
			b.add_child(UITheme.label("Rete %d — prodotta %d / richiesta %d (%d%%) — %d nodi, %d consumatori" % [net["id"],
				int(round(net["produced"])), int(round(net["required"])), int(net["ratio"] * 100), net["nodes"].size(), net["consumers"].size()],
				15, Palette.GOOD if ok else Palette.BAD))
		var off := GameState.structures.filter(func(s): return s.data.energy_use > 0.0 and s.is_working() and not s.powered)
		if not off.is_empty():
			b.add_child(UITheme.label("Strutture non collegate: " + ", ".join(off.map(func(s): return Advisor.label(s))), 15, Palette.BAD))
	else:
		b.add_child(UITheme.label("L'energia non è ancora necessaria.", 15, Palette.SOFT))
	b.add_child(HSeparator.new())
	if GameState.is_unlocked(&"ammo"):
		b.add_child(UITheme.title_label("DEPOSITI", 11, Palette.SUPPLY))
		for d in GameState.structures:
			if d.data.is_depot():
				var row := HBoxContainer.new()
				var name: String = "Stazione" if d.data.category == StructureData.Category.BASE else Advisor.label(d)
				var l := UITheme.label(name, 15)
				l.custom_minimum_size.x = 200
				row.add_child(l)
				var bar := ProgressBar.new()
				bar.max_value = d.data.depot_capacity
				bar.value = d.stock
				bar.custom_minimum_size = Vector2(260, 18)
				bar.show_percentage = false
				row.add_child(bar)
				row.add_child(UITheme.label("  %d / %d" % [int(d.stock), int(d.data.depot_capacity)], 15))
				b.add_child(row)
		b.add_child(UITheme.title_label("TORRI RIMASTE SENZA MUNIZIONI NELL'ULTIMA ONDATA", 11, Palette.WARN))
		var any := false
		for s in GameState.structures:
			if s.data.uses_ammo():
				var lw := Stats.last_wave(s.uid)
				var t: float = lw.get("time", {}).get(&"munizioni", 0.0) if not lw.is_empty() else 0.0
				if t > 0.0:
					any = true
					var btn := _link_button("%s — %ds senza munizioni%s" % [Advisor.label(s), int(t), "" if s.in_depot_range else " (fuori dal raggio degli hangar)"], s)
					b.add_child(btn)
		if not any:
			b.add_child(UITheme.label("Nessuna.", 15, Palette.GOOD))
	else:
		b.add_child(UITheme.label("Le munizioni non sono ancora necessarie.", 15, Palette.SOFT))


func _link_button(text: String, s: Node) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.tooltip_text = "Vai alla struttura"
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func(): go_to(s))
	return btn


# --- PROBLEMI -------------------------------------------------------------------

func _refresh_problems() -> void:
	UITheme.clear(_problems_box)
	var list := Advisor.problems(_networks)
	if list.is_empty():
		_problems_box.add_child(UITheme.label("Nessun problema rilevato.", 16, Palette.GOOD))
	for p in list:
		var col: Color = [Palette.SOFT, Palette.ACCENT, Palette.BAD][p["severity"]]
		var btn := Button.new()
		btn.text = "%s  %s\n      → %s" % [["·", "!", "!!"][p["severity"]], p["text"], p["action"]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", col)
		btn.focus_mode = Control.FOCUS_NONE
		btn.tooltip_text = "Vai alla struttura" if p["structure"] else ""
		var s = p["structure"]
		btn.pressed.connect(func(): go_to(s))
		_problems_box.add_child(btn)


# --- AMBIENTE E CONSEGUENZE ---------------------------------------------------------------

func _bar_row(box: Control, label_text: String, value: float, max_v: float, note: String, alert: bool) -> void:
	var row := HBoxContainer.new()
	var l := UITheme.label(label_text, 14, Palette.SOFT)
	l.custom_minimum_size.x = 130
	row.add_child(l)
	var bar := ProgressBar.new()
	bar.max_value = max_v
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(200, 14)
	row.add_child(bar)
	row.add_child(UITheme.label("  " + note, 14, Palette.BAD if alert else Palette.LIGHT))
	box.add_child(row)


func _refresh_environment() -> void:
	var b := _env_box
	UITheme.clear(b)
	var bal := GameState.balance
	var map: GameMap = GameState.world.map
	b.add_child(UITheme.title_label("AMBIENTE DEGLI ASTEROIDI RAGGIUNTI", 11, Palette.ACCENT))
	for id in map.open_sectors:
		var e: Dictionary = GameState.env.get(id, {})
		if e.is_empty():
			continue
		var full := 0
		var low := 0
		var filled := 0
		for c in GameState.ponds:
			if map.water_cells.get(c) != id:
				continue
			var p: Dictionary = GameState.ponds[c]
			if p["filled"]:
				filled += 1
			elif p["volume"] < bal.pond_capacity * 0.15:
				low += 1
			else:
				full += 1
		b.add_child(UITheme.label(map.sectors[id].display_name, 16, Palette.WHITE))
		var aq: float = e["aquifer"]
		_bar_row(b, "Riserva ghiaccio", aq, 100, "%d%%%s" % [int(aq), "  ▼ bassa" if aq < 40 else ""], aq < 40)
		var pol: float = e["pollution"]
		var mut := Rules.mutation_bonus(id)
		var note := "%d" % int(pol)
		if pol >= bal.polluted_threshold:
			note += "  ! micrometeoriti"
		if pol >= bal.kessler_threshold:
			note += "  !! effetto Kessler"
		if mut > 0.0:
			note += "  !! demoni corazzati +%d%% vita" % int(mut * 100)
		_bar_row(b, "Detriti orbitali", pol, 100, note, pol >= bal.polluted_threshold)
		var stab: float = e.get("stability", 100.0)
		var snote := "%d%%" % int(stab)
		if stab < bal.fracture_threshold:
			snote += "  !! fratture"
		elif stab < bal.tremor_threshold:
			snote += "  ! scosse"
		_bar_row(b, "Stabilità", stab, 100, snote, stab < bal.tremor_threshold)
		b.add_child(UITheme.label("Ghiaccio: %d lastre · %d esaurite · %d spianate" % [full, low, filled], 14, Palette.SOFT))
	var hot := GameState.structures.filter(func(s): return s.cooling_factor() < 1.0)
	if not hot.is_empty():
		b.add_child(UITheme.label("Surriscaldate: " + ", ".join(hot.map(func(s): return Advisor.label(s))), 15, Palette.BAD))
	b.add_child(HSeparator.new())
	b.add_child(UITheme.title_label("REGISTRO DELLE CONSEGUENZE", 11, Palette.ACCENT))
	b.add_child(UITheme.label("Ogni effetto a lungo termine, con le decisioni che lo hanno causato (le più recenti in alto).", 13, Palette.SOFT))
	var any := false
	for i in range(Stats.consequences.size() - 1, -1, -1):
		var e: Dictionary = Stats.consequences[i]
		if e["kind"] != "effect":
			continue
		any = true
		b.add_child(UITheme.label("Ondata %d — %s" % [e["wave"], e["text"]], 15, Palette.WHITE))
		for cause in e["causes"]:
			b.add_child(UITheme.label("      ← " + String(cause), 14, Palette.SOFT))
	if not any:
		b.add_child(UITheme.label("Ancora nessun effetto. Le scelte di oggi si vedranno più avanti.", 15, Palette.SOFT))
	var decisions := Stats.consequences.filter(func(e): return e["kind"] == "decision" and e["cat"] == "fill")
	if not decisions.is_empty():
		b.add_child(UITheme.label("Lastre di ghiaccio spianate finora: %d" % decisions.size(), 14, Palette.WARN))
