class_name UITheme
## Tema dell'interfaccia costruito dalla tavolozza. Carattere pixel solo per i titoli.

const TITLE_FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"

static var _title_font: Font


static func title_font() -> Font:
	if _title_font == null:
		_title_font = load(TITLE_FONT_PATH)
	return _title_font


static func panel_style(bg := Palette.NIGHT, border := Palette.STEEL, alpha := 0.94) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg, alpha)
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_content_margin_all(8)
	return sb


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_color("font_color", "Label", Palette.WHITE)
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_border_width_all(2)
		sb.set_content_margin_all(6)
		match state:
			"normal":
				sb.bg_color = Palette.SLATE
				sb.border_color = Palette.STEEL
			"hover":
				sb.bg_color = Palette.SLATE.lightened(0.15)
				sb.border_color = Palette.FOG
			"pressed":
				sb.bg_color = Palette.BLUE.darkened(0.2)
				sb.border_color = Palette.WHITE
			"disabled":
				sb.bg_color = Palette.NIGHT
				sb.border_color = Palette.SLATE
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
				sb.border_color = Color(Palette.WHITE, 0.0)
		t.set_stylebox(state, "Button", sb)
	t.set_color("font_color", "Button", Palette.WHITE)
	t.set_color("font_hover_color", "Button", Palette.WHITE)
	t.set_color("font_pressed_color", "Button", Palette.WHITE)
	t.set_color("font_disabled_color", "Button", Palette.STEEL)
	t.set_stylebox("panel", "Tree", panel_style(Palette.NIGHT, Palette.SLATE, 1.0))
	t.set_color("font_color", "Tree", Palette.WHITE)
	t.set_color("title_button_color", "Tree", Palette.YELLOW)
	t.set_stylebox("title_button_normal", "Tree", panel_style(Palette.SLATE, Palette.STEEL, 1.0))
	t.set_stylebox("title_button_hover", "Tree", panel_style(Palette.SLATE.lightened(0.15), Palette.FOG, 1.0))
	t.set_stylebox("title_button_pressed", "Tree", panel_style(Palette.BLUE.darkened(0.2), Palette.WHITE, 1.0))
	t.set_stylebox("selected", "Tree", panel_style(Palette.BLUE.darkened(0.3), Palette.BLUE, 1.0))
	t.set_stylebox("selected_focus", "Tree", panel_style(Palette.BLUE.darkened(0.3), Palette.BLUE, 1.0))
	t.set_stylebox("panel", "TabContainer", panel_style(Palette.NIGHT, Palette.SLATE, 1.0))
	t.set_stylebox("tab_selected", "TabContainer", panel_style(Palette.SLATE, Palette.YELLOW, 1.0))
	t.set_stylebox("tab_unselected", "TabContainer", panel_style(Palette.INK, Palette.SLATE, 1.0))
	t.set_stylebox("tab_hovered", "TabContainer", panel_style(Palette.SLATE, Palette.FOG, 1.0))
	t.set_color("font_selected_color", "TabContainer", Palette.YELLOW)
	t.set_color("font_unselected_color", "TabContainer", Palette.FOG)
	t.set_font_size("font_size", "TabContainer", 16)
	var bar_bg := panel_style(Palette.INK, Palette.SLATE, 1.0)
	bar_bg.set_content_margin_all(0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Palette.SAND
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_stylebox("panel", "TooltipPanel", panel_style(Palette.INK, Palette.FOG, 0.97))
	t.set_color("font_color", "TooltipLabel", Palette.WHITE)
	t.set_font_size("font_size", "TooltipLabel", 14)
	return t


static func title_label(text: String, size := 16, color := Palette.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func label(text: String, size := 15, color := Palette.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Svuota subito un contenitore (così le dimensioni si aggiornano nello stesso frame).
static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
