class_name Art
## Grafica segnaposto generata via codice.
## Se esiste res://assets/sprites/<nome>.png viene usato quel file al posto del segnaposto:
## per sostituire la grafica basta aggiungere i PNG con i nomi elencati in assets/sprites/README.md.

const SPRITE_DIR := "res://assets/sprites/"
const T := 16

static var _cache: Dictionary = {}


static func _fetch(name: String, gen: Callable) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := SPRITE_DIR + name + ".png"
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex = load(path)
	else:
		tex = ImageTexture.create_from_image(gen.call())
	_cache[name] = tex
	return tex


# --- primitive di disegno -------------------------------------------------

static func _img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _circle(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				img.set_pixel(x, y, c)


static func _diamond(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if absf(x + 0.5 - cx) + absf(y + 0.5 - cy) <= r:
				img.set_pixel(x, y, c)


static func _triangle(img: Image, cx: float, top: float, bottom: float, half_w: float, c: Color) -> void:
	for y in img.get_height():
		var fy := y + 0.5
		if fy < top or fy > bottom:
			continue
		var t := (fy - top) / maxf(bottom - top, 0.01)
		for x in img.get_width():
			if absf(x + 0.5 - cx) <= half_w * t:
				img.set_pixel(x, y, c)


## Contorno di 1 pixel attorno a tutti i pixel non trasparenti.
static func _outline(img: Image, c: Color) -> void:
	var src := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p: Vector2i = Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
					if src.get_pixel(p.x, p.y).a > 0.0:
						img.set_pixel(x, y, c)
						break


# --- terreno ----------------------------------------------------------------

## Striscia di caselle 16x16: 0 erba, 1 erba variante, 2 percorso, 3 minerale, 4 vuoto,
## 5 sentiero non ancora attivo (diventerà percorso quando si apre il settore).
static func tiles() -> Texture2D:
	return _fetch("tiles", func():
		var img := _img(T * 6, T)
		_rect(img, 0, 0, T, T, Palette.GRASS)
		_rect(img, T, 0, T, T, Palette.GRASS)
		for p in [Vector2i(3, 4), Vector2i(11, 9), Vector2i(6, 12)]:
			_px(img, T + p.x, p.y, Palette.GRASS_D)
			_px(img, T + p.x + 1, p.y, Palette.GRASS_D)
		_rect(img, T * 2, 0, T, T, Palette.SAND)
		for p in [Vector2i(4, 3), Vector2i(12, 7), Vector2i(7, 12)]:
			_px(img, T * 2 + p.x, p.y, Palette.SAND.darkened(0.15))
		_rect(img, T * 3, 0, T, T, Palette.GRASS)
		_diamond(img, T * 3 + 6, 9, 3.5, Palette.ORE)
		_diamond(img, T * 3 + 11, 6, 2.5, Palette.ORE)
		_px(img, T * 3 + 5, 7, Palette.WHITE)
		_px(img, T * 3 + 11, 5, Palette.WHITE)
		_rect(img, T * 4, 0, T, T, Palette.INK)
		_rect(img, T * 5, 0, T, T, Palette.GRASS)
		for y in range(1, T, 4):
			for x in range(1, T, 4):
				_rect(img, T * 5 + x, y, 2, 2, Palette.SAND.darkened(0.25))
		return img)


# --- strutture --------------------------------------------------------------

static func structure(d: StructureData) -> Texture2D:
	var name := d.sprite_name if d.sprite_name != "" else "structure_" + String(d.id)
	return _fetch(name, func(): return _gen_structure(d))


static func _gen_structure(d: StructureData) -> Image:
	var w := T * d.size.x
	var h := T * d.size.y
	var img := _img(w, h)
	var c := Palette.by_name(d.palette_color)
	var cx := w / 2.0
	var cy := h / 2.0
	if d.shape == StructureData.Shape.BASE:
		_rect(img, 2, 6, w - 4, h - 8, Palette.STEEL)
		_rect(img, 4, 2, w - 8, 8, c)
		_rect(img, w / 2 - 3, h - 10, 6, 8, Palette.INK)
		_rect(img, 6, 12, 4, 4, Palette.YELLOW)
		_rect(img, w - 10, 12, 4, 4, Palette.YELLOW)
		_rect(img, w / 2 - 1, 0, 2, 3, Palette.WHITE)
	elif d.shape == StructureData.Shape.PYLON:
		_rect(img, 7, 2, 2, 13, Palette.STEEL)
		_rect(img, 3, 4, 10, 2, Palette.STEEL)
		_rect(img, 5, 9, 6, 1, Palette.STEEL)
		_px(img, 3, 6, c)
		_px(img, 12, 6, c)
		_rect(img, 5, 14, 6, 1, Palette.STEEL)
	elif not d.is_tower():
		# Edificio logistico: blocco quadrato con tetto colorato.
		_rect(img, 2, 4, 12, 10, Palette.STEEL)
		_rect(img, 2, 3, 12, 3, c)
		match d.shape:
			StructureData.Shape.CRATE:
				_rect(img, 4, 8, 8, 5, Palette.SAND)
				_rect(img, 7, 8, 2, 5, Palette.SAND.darkened(0.3))
			StructureData.Shape.FACTORY:
				_rect(img, 10, 0, 3, 4, Palette.SLATE)
				_rect(img, 4, 8, 3, 3, Palette.YELLOW)
				_rect(img, 9, 8, 3, 3, Palette.YELLOW)
			StructureData.Shape.MINE:
				_triangle(img, 8, 6, 13, 5, Palette.INK)
				_diamond(img, 8, 11, 2, Palette.ORE)
			_:
				_rect(img, 5, 8, 6, 4, c.lightened(0.3))
	else:
		# Torre: piastra scura + sagoma colorata + canna.
		_circle(img, cx, cy + 1, 7, Palette.SLATE)
		match d.shape:
			StructureData.Shape.SQUARE:
				_rect(img, 4, 4, 8, 8, c)
				_rect(img, 7, 0, 2, 5, Palette.INK)
			StructureData.Shape.CIRCLE:
				_circle(img, cx, cy, 5, c)
				_rect(img, 6, 0, 4, 5, Palette.INK)
			StructureData.Shape.DIAMOND:
				_diamond(img, cx, cy, 6, c)
				_rect(img, 7, 6, 2, 4, Palette.WHITE)
			StructureData.Shape.TRIANGLE:
				_triangle(img, cx, 2, 13, 6, c)
				_px(img, 8, 8, Palette.INK)
			StructureData.Shape.CROSS:
				_rect(img, 6, 2, 4, 12, c)
				_rect(img, 2, 6, 12, 4, c)
				_circle(img, cx, cy, 2, Palette.WHITE)
	_outline(img, Palette.INK)
	return img


# --- nemici chibi -------------------------------------------------------------

static func enemy(d: EnemyData, hurt := false) -> Texture2D:
	var base := d.sprite_name if d.sprite_name != "" else "enemy_" + String(d.id)
	var name := base + ("_hurt" if hurt else "")
	return _fetch(name, func(): return _gen_enemy(d, hurt))


static func _gen_enemy(d: EnemyData, hurt: bool) -> Image:
	var img := _img(T, T)
	var c := Palette.by_name(d.palette_color)
	var r := 5.5
	var cy := 8.5
	if d.id == &"fast":
		r = 4.5
		cy = 9.5
	if d.flying:
		# ali
		_triangle(img, 2.5, 3, 9, 2.5, Palette.WHITE)
		_triangle(img, 13.5, 3, 9, 2.5, Palette.WHITE)
		cy = 7.5
	# piedini
	if not d.flying:
		_rect(img, 5, 14, 2, 1, Palette.INK)
		_rect(img, 9, 14, 2, 1, Palette.INK)
	_circle(img, 8, cy, r, c)
	if d.id == &"armored":
		_rect(img, 3, int(cy - r), 10, 3, Palette.STEEL)
		_rect(img, 2, int(cy - r) + 3, 12, 1, Palette.FOG)
	if d.id == &"fast":
		# orecchie a punta
		_px(img, 4, int(cy - r), c)
		_px(img, 11, int(cy - r), c)
	var ey := int(cy) - 1
	if hurt:
		# occhi a "><"
		_px(img, 5, ey - 1, Palette.INK); _px(img, 6, ey, Palette.INK); _px(img, 5, ey + 1, Palette.INK)
		_px(img, 11, ey - 1, Palette.INK); _px(img, 10, ey, Palette.INK); _px(img, 11, ey + 1, Palette.INK)
		_px(img, 12, ey - 3, Palette.ORE)
		_px(img, 12, ey - 2, Palette.ORE)
	else:
		_rect(img, 5, ey - 1, 2, 3, Palette.INK)
		_rect(img, 10, ey - 1, 2, 3, Palette.INK)
		_px(img, 5, ey - 1, Palette.WHITE)
		_px(img, 10, ey - 1, Palette.WHITE)
	_px(img, 4, ey + 2, Palette.PINK)
	_px(img, 12, ey + 2, Palette.PINK)
	_rect(img, 7, ey + 3, 2, 1, Palette.INK)
	_outline(img, Palette.INK)
	return img


# --- icone di stato (sempre lo stesso significato) ----------------------------

## "energy" = fulmine (niente energia), "ammo" = cassa (niente munizioni),
## "wrench" = chiave (usura sotto il 50%), "stop" = struttura ferma.
static func icon(name: String) -> Texture2D:
	return _fetch("icon_" + name, func(): return _gen_icon(name))


static func _gen_icon(name: String) -> Image:
	var img := _img(8, 8)
	match name:
		"energy":
			for p in [Vector2i(5, 0), Vector2i(4, 1), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3),
					Vector2i(4, 3), Vector2i(5, 3), Vector2i(4, 4), Vector2i(3, 5), Vector2i(2, 6), Vector2i(4, 2)]:
				_px(img, p.x, p.y, Palette.YELLOW)
		"ammo":
			_rect(img, 1, 2, 6, 5, Palette.SAND)
			_rect(img, 1, 2, 6, 1, Palette.ORANGE)
			_rect(img, 3, 3, 2, 4, Palette.SAND.darkened(0.3))
		"wrench":
			_rect(img, 3, 3, 2, 5, Palette.FOG)
			_rect(img, 2, 0, 1, 3, Palette.FOG)
			_rect(img, 5, 0, 1, 3, Palette.FOG)
			_rect(img, 2, 2, 4, 2, Palette.FOG)
		"stop":
			_rect(img, 1, 1, 6, 6, Palette.RED)
			_rect(img, 2, 3, 4, 2, Palette.WHITE)
	_outline(img, Palette.INK)
	return img


# --- ritratto dell'ingegnera (32x32) ------------------------------------------

static func portrait() -> Texture2D:
	return _fetch("portrait_engineer", func():
		var img := _img(32, 32)
		_rect(img, 0, 0, 32, 32, Palette.SLATE)
		# capelli dietro
		_circle(img, 16, 14, 11, Palette.PINK.darkened(0.15))
		_rect(img, 5, 14, 22, 12, Palette.PINK.darkened(0.15))
		# viso
		_circle(img, 16, 16, 8, Color("f6d7c3"))
		# frangia
		_rect(img, 8, 7, 16, 4, Palette.PINK)
		_rect(img, 9, 11, 3, 2, Palette.PINK)
		_rect(img, 19, 11, 4, 2, Palette.PINK)
		# occhiali da saldatore sulla fronte
		_rect(img, 8, 6, 16, 2, Palette.INK)
		_rect(img, 10, 5, 4, 3, Palette.ORE)
		_rect(img, 18, 5, 4, 3, Palette.ORE)
		# occhi grandi
		_rect(img, 11, 14, 3, 4, Palette.INK)
		_rect(img, 18, 14, 3, 4, Palette.INK)
		_px(img, 11, 14, Palette.WHITE)
		_px(img, 18, 14, Palette.WHITE)
		_rect(img, 12, 17, 2, 1, Palette.BLUE)
		_rect(img, 19, 17, 2, 1, Palette.BLUE)
		_px(img, 10, 19, Palette.PINK)
		_px(img, 22, 19, Palette.PINK)
		_rect(img, 15, 21, 3, 1, Palette.RED.darkened(0.2))
		# tuta
		_rect(img, 6, 25, 20, 7, Palette.ORANGE)
		_rect(img, 14, 25, 4, 7, Palette.YELLOW)
		_outline(img, Palette.INK)
		return img)


static func lock_icon() -> Texture2D:
	return _fetch("icon_lock", func():
		var img := _img(16, 16)
		_rect(img, 4, 7, 8, 7, Palette.STEEL)
		_rect(img, 5, 3, 1, 5, Palette.STEEL)
		_rect(img, 10, 3, 1, 5, Palette.STEEL)
		_rect(img, 5, 2, 6, 1, Palette.STEEL)
		_rect(img, 7, 9, 2, 3, Palette.INK)
		_outline(img, Palette.INK)
		return img)


## Versione ingrandita (pixel netti) di una texture, per icone dell'interfaccia.
static func scaled(tex: Texture2D, factor: int) -> Texture2D:
	var key := "%s_x%d" % [tex.get_instance_id(), factor]
	if _cache.has(key):
		return _cache[key]
	var img := tex.get_image()
	img.resize(img.get_width() * factor, img.get_height() * factor, Image.INTERPOLATE_NEAREST)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
