class_name UITheme
## Tema dell'interfaccia in bianco e nero, stile terminale tecnico di un mondo in rovina.
## Titoli: Saira Stencil One. Testi e numeri: Chakra Petch (pulito e leggibile).

const TITLE_FONT_PATH := "res://assets/fonts/SairaStencilOne-Regular.ttf"
const BODY_FONT_PATH := "res://assets/fonts/ChakraPetch-Medium.ttf"
const BOLD_FONT_PATH := "res://assets/fonts/ChakraPetch-Bold.ttf"

static var _fonts: Dictionary = {}


static func _font(path: String) -> Font:
	if not _fonts.has(path):
		_fonts[path] = load(path)
	return _fonts[path]


static func title_font() -> Font:
	return _font(TITLE_FONT_PATH)


static func body_font() -> Font:
	return _font(BODY_FONT_PATH)


static func bold_font() -> Font:
	return _font(BOLD_FONT_PATH)


static func panel_style(bg := Palette.BLACK, border := Palette.MID, alpha := 0.93) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg, alpha)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 4
	return sb


static func _button_style(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.border_width_left = width + 2
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 16
	t.set_color("font_color", "Label", Palette.LIGHT)
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	# pulsanti: scuri a riposo, al passaggio e quando attivi si invertono (bianco su nero)
	t.set_stylebox("normal", "Button", _button_style(Color(Palette.DARK, 0.95), Palette.MID))
	t.set_stylebox("hover", "Button", _button_style(Palette.DIM, Palette.WHITE))
	t.set_stylebox("pressed", "Button", _button_style(Palette.WHITE, Palette.WHITE))
	t.set_stylebox("hover_pressed", "Button", _button_style(Palette.LIGHT, Palette.WHITE))
	t.set_stylebox("disabled", "Button", _button_style(Color(Palette.BLACK, 0.9), Palette.DIM))
	var focus := StyleBoxEmpty.new()
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", Palette.LIGHT)
	t.set_color("font_hover_color", "Button", Palette.WHITE)
	t.set_color("font_pressed_color", "Button", Palette.BLACK)
	t.set_color("font_hover_pressed_color", "Button", Palette.BLACK)
	t.set_color("font_disabled_color", "Button", Palette.MID)
	t.set_stylebox("panel", "TooltipPanel", panel_style(Palette.BLACK, Palette.LIGHT, 0.97))
	t.set_color("font_color", "TooltipLabel", Palette.WHITE)
	t.set_font_size("font_size", "TooltipLabel", 15)
	t.set_stylebox("panel", "Tree", panel_style(Palette.BLACK, Palette.DIM, 1.0))
	t.set_color("font_color", "Tree", Palette.LIGHT)
	t.set_color("font_selected_color", "Tree", Palette.BLACK)
	t.set_color("title_button_color", "Tree", Palette.WHITE)
	t.set_font("title_button_font", "Tree", bold_font())
	t.set_stylebox("title_button_normal", "Tree", _button_style(Palette.DARK, Palette.MID))
	t.set_stylebox("title_button_hover", "Tree", _button_style(Palette.DIM, Palette.WHITE))
	t.set_stylebox("title_button_pressed", "Tree", _button_style(Palette.WHITE, Palette.WHITE))
	var sel := StyleBoxFlat.new()
	sel.bg_color = Palette.WHITE
	t.set_stylebox("selected", "Tree", sel)
	t.set_stylebox("selected_focus", "Tree", sel)
	t.set_color("guide_color", "Tree", Color(Palette.WHITE, 0.08))
	t.set_stylebox("panel", "TabContainer", panel_style(Palette.BLACK, Palette.DIM, 1.0))
	t.set_stylebox("tab_selected", "TabContainer", _button_style(Palette.WHITE, Palette.WHITE))
	t.set_stylebox("tab_unselected", "TabContainer", _button_style(Palette.DARK, Palette.DIM))
	t.set_stylebox("tab_hovered", "TabContainer", _button_style(Palette.DIM, Palette.LIGHT))
	t.set_color("font_selected_color", "TabContainer", Palette.BLACK)
	t.set_color("font_unselected_color", "TabContainer", Palette.SOFT)
	t.set_color("font_hovered_color", "TabContainer", Palette.WHITE)
	t.set_font("font", "TabContainer", title_font())
	t.set_font_size("font_size", "TabContainer", 17)
	var bar_bg := panel_style(Palette.BLACK, Palette.MID, 1.0)
	bar_bg.set_content_margin_all(0)
	bar_bg.shadow_size = 0
	t.set_stylebox("background", "ProgressBar", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Palette.LIGHT
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	var sep := StyleBoxLine.new()
	sep.color = Palette.DIM
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	var vsep := StyleBoxLine.new()
	vsep.color = Palette.DIM
	vsep.vertical = true
	t.set_stylebox("separator", "VSeparator", vsep)
	t.set_stylebox("panel", "AcceptDialog", panel_style(Palette.BLACK, Palette.LIGHT, 1.0))
	return t


static func title_label(text: String, size := 16, color := Palette.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	# il carattere stencil è più piccolo del pixel art: compensa
	l.add_theme_font_size_override("font_size", int(size * 1.6))
	l.add_theme_color_override("font_color", color)
	return l


static func label(text: String, size := 15, color := Palette.LIGHT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size + 1)
	l.add_theme_color_override("font_color", color)
	return l


## Svuota subito un contenitore (così le dimensioni si aggiornano nello stesso frame).
static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
