extends PanelContainer
## Scheda di scelta del settore da aprire: risorse, nuovo ingresso nemico, livello di rischio.

const RISK_NAMES := {1: "BASSO", 2: "MEDIO", 3: "ALTO"}
const RISK_COLORS := {1: Palette.GOOD, 2: Palette.ACCENT, 3: Palette.BAD}
const DIR_NAMES := {"N": "nord", "S": "sud", "E": "est", "O": "ovest"}

var _cards: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -330
	offset_right = -8
	offset_top = 78
	offset_bottom = -84
	add_theme_stylebox_override("panel", UITheme.panel_style(Palette.DARK, Palette.ACCENT, 0.96))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	col.add_child(UITheme.title_label("SCEGLI IL PROSSIMO ASTEROIDE", 13, Palette.ACCENT))
	var info := UITheme.label("Spazio e cristalli in più, ma anche nuovi demoni. Passa col mouse su una scheda per vederlo sulla mappa.", 13, Palette.SOFT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(info)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_cards = VBoxContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation", 6)
	sc.add_child(_cards)
	visible = false
	EventBus.sector_choice_requested.connect(_show)
	EventBus.sector_opened.connect(func(_id):
		visible = false
		EventBus.sector_hover.emit(&""))


func _show(options: Array) -> void:
	UITheme.clear(_cards)
	for o in options:
		_cards.add_child(_card(o))
	visible = true


func _card(o: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.tooltip_text = o["description"]
	var ps := UITheme.panel_style(Palette.DIM, Palette.MID, 1.0)
	ps.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", ps)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	p.add_child(c)
	var r: int = o["risk"]
	var head := HBoxContainer.new()
	c.add_child(head)
	var nm := UITheme.title_label("%s (%s)" % [o["name"].to_upper(), o["direction"]], 9, Palette.WHITE)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	head.add_child(UITheme.title_label(RISK_NAMES.get(r, "?"), 9, RISK_COLORS.get(r, Palette.WHITE)))
	c.add_child(UITheme.label("Risorse: %d giacimenti di cristalli" % o["ore"], 13, Palette.POWER))
	var entry := "Rotta dei demoni: da %s" % DIR_NAMES.get(o["direction"], o["direction"])
	if o["supersedes"] != &"":
		entry += " (sposta la rotta attuale, più lunga)"
	else:
		entry += " (una rotta in più)"
	entry += ", attiva dalla prossima ondata"
	var e := UITheme.label(entry, 13, Palette.BAD.lightened(0.2))
	e.autowrap_mode = TextServer.AUTOWRAP_WORD
	c.add_child(e)
	var row := HBoxContainer.new()
	c.add_child(row)
	var rl := UITheme.label("Rischio %s: vita nemici %+d%%" % [RISK_NAMES.get(r, "?").to_lower(), int(round((o["risk_hp_mult"] - 1.0) * 100))], 13, RISK_COLORS.get(r, Palette.WHITE))
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rl)
	var b := Button.new()
	b.text = "Vai"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Porta la flotta su %s. Non si torna indietro." % o["name"]
	var id: StringName = o["id"]
	b.pressed.connect(func(): EventBus.request_open_sector.emit(id))
	row.add_child(b)
	var center: Vector2 = o["center"]
	p.mouse_entered.connect(func():
		EventBus.sector_hover.emit(id)
		EventBus.request_focus.emit(center + Vector2(50, 0)))
	b.mouse_entered.connect(func(): EventBus.sector_hover.emit(id))
	return p
