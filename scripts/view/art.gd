class_name Art
## Grafica segnaposto in pixel art bianco e nero: personaggi disegnati a mano pixel per pixel
## (assets/pixelart/*.txt), strutture e terreno generati via codice (scripts/view/painter.gd)
## e ridotti a 4 toni con retinatura. Stile: tecnologia avanzata, rovine post-apocalittiche e
## tocchi fantasy (cristalli d'etere, rune).
## Se esiste res://assets/sprites/<nome>.png viene usato quel file al posto del segnaposto:
## per la grafica definitiva basta aggiungere i PNG con i nomi elencati in assets/sprites/README.md.

const SPRITE_DIR := "res://assets/sprites/"
## Lato di una casella in pixel.
const T := 64

static var _cache: Dictionary = {}


static func _fetch(name: String, gen: Callable) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := SPRITE_DIR + name + ".png"
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex = load(path)
	else:
		var img: Image = gen.call()
		tex = ImageTexture.create_from_image(img)
	_cache[name] = tex
	return tex


## Disegno a mano (assets/pixelart/<nome>.txt) ingrandito di PX, o null se non esiste.
static func _hand_drawn(name: String, scale := PX) -> Image:
	if not FileAccess.file_exists(PIXELART_DIR + name + ".txt"):
		return null
	var art := _read_pixelart(name)
	var img: Image = _pixelart_image(art["base"])
	var sc: int = art["scale"] if art["scale"] != PX else scale
	if sc > 1:
		img.resize(img.get_width() * sc, img.get_height() * sc, Image.INTERPOLATE_NEAREST)
	return img


static func g(v: float, a := 1.0) -> Color:
	return Palette.gray(v, a)


static func _shadow(p: Painter, cx: float, cy: float, rx: float, ry: float) -> void:
	p.ellipse(cx, cy, rx, ry, Color(0, 0, 0, 0.45))


# --- terreno ----------------------------------------------------------------------

## Striscia di caselle 64x64: 0 suolo, 1 suolo variante, 2 strada, 3 giacimento, 4 vuoto,
## 5 sentiero futuro (diventerà strada quando si apre il settore).
static func tiles() -> Texture2D:
	return _fetch("tiles", func():
		var strip := Image.create_empty(T * 11, T, false, Image.FORMAT_RGBA8)
		for i in 11:
			var tile := _tile_px(i)
			strip.blit_rect(tile, Rect2i(0, 0, T, T), Vector2i(i * T, 0))
		return strip)


## Caselle in pixel art 64x64: pochi pixel, nessuna sfumatura.
static func _tile_px(i: int) -> Image:
	var n := T
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var K := Palette.gray(0.04)
	var D := Palette.gray(0.13)
	var D2 := Palette.gray(0.23)
	var L := Palette.gray(0.66)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + i
	match i:
		0, 1, 3, 5:
			# suolo: terra bruciata grigio scuro, sassolini chiari e crepe nere
			img.fill(D2)
			for k in 24:
				img.set_pixel(rng.randi() % n, rng.randi() % n, D)
			for k in 10:
				var x := rng.randi() % n
				var y := rng.randi() % n
				img.set_pixel(x, y, L)
				img.set_pixel(mini(x + 1, n - 1), y, D)
			var cracks := 1 if i == 0 else 2
			for k in cracks:
				var x := rng.randi() % n
				var y := rng.randi() % n
				for step in rng.randi_range(8, 14):
					img.set_pixel(x, y, D)
					x = clampi(x + rng.randi_range(0, 1), 0, n - 1)
					y = clampi(y + rng.randi_range(-1, 1), 0, n - 1)
			if i == 3:
				var p := Painter.new(T, T, 1.0)
				_crystals(p, 32, 44, 1.0)
				var cr := p.finish()
				img.blend_rect(cr, Rect2i(0, 0, T, T), Vector2i.ZERO)
			if i == 5:
				# pietre di confine del sentiero futuro
				for k in 4:
					var x := 6 + k * 16
					img.fill_rect(Rect2i(x, 30, 5, 3), L)
					img.fill_rect(Rect2i(x + 1, 29, 3, 1), L)
					img.fill_rect(Rect2i(x, 33, 6, 1), K)
					img.fill_rect(Rect2i(x + 5, 30, 1, 3), K)
		2:
			# strada: asfalto nero con ghiaia
			img.fill(K)
			for k in 100:
				img.set_pixel(rng.randi() % n, rng.randi() % n, D)
			for k in 16:
				img.set_pixel(rng.randi() % n, rng.randi() % n, D2)
		4:
			# terra di nessuno
			img.fill(K)
			for k in 56:
				img.set_pixel(rng.randi() % n, rng.randi() % n, D)
		6, 7, 8, 9:
			# pozza: piena, bassa, prosciugata, inquinata
			img.fill(D2)
			for k in 24:
				img.set_pixel(rng.randi() % n, rng.randi() % n, D)
			var rx := 27.0 if i != 7 else 19.0
			var ry := 21.0 if i != 7 else 14.0
			_fill_ellipse(img, 32, 33, rx + 3, ry + 3, D)
			_fill_ellipse(img, 32, 33, rx + 1.5, ry + 1.5, K)
			if i == 7:
				_fill_ellipse(img, 32, 33, rx + 8, ry + 7, D, true)
				_fill_ellipse(img, 32, 33, rx + 1.5, ry + 1.5, K)
			var water := L if i != 9 else K
			if i == 8:
				_fill_ellipse(img, 32, 33, rx, ry, D)
				# fango crepato
				for k in 7:
					var x := 14 + rng.randi() % 36
					var y := 20 + rng.randi() % 26
					for st in 6:
						if Vector2(x - 32, (y - 33) * 1.3).length() < rx - 1:
							img.set_pixel(x, y, K)
						x += rng.randi_range(-1, 1)
						y += rng.randi_range(0, 1)
			else:
				_fill_ellipse(img, 32, 33, rx, ry, water)
				# increspature e riflessi
				for k in 5:
					var y := int(33 - ry + 6 + k * (ry * 2 - 10) / 5)
					var x := 32 - int(rx * 0.5) + rng.randi_range(-6, 6)
					var w := rng.randi_range(5, 10)
					img.fill_rect(Rect2i(x, y, w, 1), Palette.gray(0.95) if i != 9 else D)
				img.set_pixel(22, 24, Palette.gray(0.95))
				img.set_pixel(23, 24, Palette.gray(0.95))
				if i == 9:
					# bolle tossiche
					for k in 6:
						var bx := 18 + rng.randi() % 28
						var by := 22 + rng.randi() % 22
						img.fill_rect(Rect2i(bx, by, 2, 2), L)
						img.set_pixel(bx, by, Palette.gray(0.95))
		10:
			# pozza riempita: terra smossa e macerie, ricordo della scelta fatta
			img.fill(D2)
			for k in 40:
				var x := rng.randi() % n
				var y := rng.randi() % n
				if Vector2(x - 32, (y - 33) * 1.25).length() < 26:
					img.fill_rect(Rect2i(x, y, 2 + rng.randi() % 2, 2), L if k % 3 == 0 else D)
			for k in 8:
				img.set_pixel(rng.randi() % n, rng.randi() % n, D)
	return img


static func _fill_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color, dither := false) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if pow((x + 0.5 - cx) / rx, 2) + pow((y + 0.5 - cy) / ry, 2) <= 1.0:
				if not dither or (x + y) % 2 == 0:
					img.set_pixel(x, y, c)


const CRYSTAL := [
	"......k.........",
	".....kwk........",
	".....kwlk...k...",
	"..k..kwlk..kwk..",
	".kwk.kwlk..kwlk.",
	".kwlkkwwlk.kwlk.",
	".kwlkkwwlkkwwlk.",
	"..kwlkwwlkkwlk..",
	"..kwlkwwllkwlk..",
	"..kkwkwwlkwlkk..",
	".kddkkkkkkkkddk.",
	"..kkkkkkkkkkkk..",
]


static func _stamp(img: Image, rows: Array, at: Vector2i) -> void:
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			if PIX_COLORS.has(r[x]):
				img.set_pixel(at.x + x, at.y + y, Palette.gray(PIX_COLORS[r[x]]))


static func _ground(p: Painter, seed_v: int, base := 0.33) -> void:
	p.rect(0, 0, T, T, g(base))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	# chiazze di polvere e cenere
	for i in 6:
		p.ellipse(rng.randf() * T, rng.randf() * T, rng.randf_range(5, 12), rng.randf_range(3, 7), g(base + rng.randf_range(-0.04, 0.05), 0.6))
	p.grain(0.035, seed_v)
	# crepe del terreno secco
	p.scratches(Rect2(4, 4, 56, 56), 3, seed_v + 1, g(0.14, 0.8))
	# sassolini
	for i in 5:
		var x := rng.randf() * T
		var y := rng.randf() * T
		p.ellipse(x, y, 1.4, 1.0, g(0.42))
		p.ellipse(x + 0.4, y + 0.6, 1.4, 0.6, g(0.15, 0.6))


static func _tile(i: int) -> Image:
	var p := Painter.new(T, T, 0.5)
	match i:
		0:
			_ground(p, 11)
		1:
			_ground(p, 23)
			# rottame semisepolto
			p.poly(PackedVector2Array([Vector2(38, 40), Vector2(52, 36), Vector2(54, 42), Vector2(40, 46)]), g(0.36))
			p.line(Vector2(40, 44), Vector2(53, 40), 0.8, g(0.18))
			p.rivets(PackedVector2Array([Vector2(43, 41), Vector2(50, 39)]), 0.7)
		2:
			# strada: vecchio asfalto consumato, ghiaia e segni di passaggio
			p.rect(0, 0, T, T, g(0.13))
			p.grain(0.05, 5)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for k in 40:
				p.circle(rng.randf() * T, rng.randf() * T, rng.randf_range(0.4, 1.1), g(rng.randf_range(0.22, 0.36)))
			for k in 3:
				p.ellipse(rng.randf() * T, rng.randf() * T, rng.randf_range(4, 9), rng.randf_range(2, 4), g(0.11, 0.8))
			p.scratches(Rect2(0, 0, T, T), 4, 9, g(0.26, 0.7))
		3:
			_ground(p, 31)
			_crystals(p, 32, 40, 1.0)
		4:
			# terra di nessuno: macerie scure
			p.rect(0, 0, T, T, g(0.09))
			p.grain(0.03, 41)
			var rr := RandomNumberGenerator.new()
			rr.seed = 43
			for k in 7:
				var x := rr.randf() * T
				var y := rr.randf() * T
				p.poly(PackedVector2Array([Vector2(x, y), Vector2(x + rr.randf_range(3, 8), y + 1), Vector2(x + 4, y + rr.randf_range(3, 6))]), g(rr.randf_range(0.14, 0.22)))
		5:
			_ground(p, 11)
			# pietre di confine che segnano il sentiero futuro
			for k in 4:
				var x := 8.0 + k * 16.0
				p.ellipse(x, 32, 4.0, 2.6, g(0.16))
				p.ellipse(x - 0.5, 31, 3.4, 2.0, g(0.44))
	return p.finish()


## Cristalli d'etere: punte luminose bianche con faccette.
static func _crystals(p: Painter, cx: float, cy: float, k: float) -> void:
	p.glow(cx, cy - 6 * k, 22 * k, 0.35)
	p.ellipse(cx, cy + 4 * k, 16 * k, 5 * k, Color(0, 0, 0, 0.4))
	var shards := [[-9, 2, 4, 14], [0, 0, 6, 22], [8, 3, 4, 15], [-3, 5, 3, 10], [13, 5, 3, 9]]
	for s in shards:
		var bx: float = cx + s[0] * k
		var by: float = cy + s[1] * k
		var hw: float = s[2] * k
		var hh: float = s[3] * k
		var tip := Vector2(bx + hw * 0.2, by - hh)
		p.poly(PackedVector2Array([Vector2(bx - hw, by), tip, Vector2(bx + hw, by), Vector2(bx, by + hw * 0.6)]), g(0.72))
		p.poly(PackedVector2Array([Vector2(bx - hw, by), tip, Vector2(bx, by + hw * 0.6)]), g(0.96))
		p.line(Vector2(bx, by + hw * 0.5), tip, 0.5, g(1.0))


# --- decorazioni (solo fuori dalle zone giocabili) ---------------------------------------

const DECOR_KINDS := ["ruin", "wreck", "tree", "pillar", "rocks"]


static func decor(kind: String) -> Texture2D:
	return _fetch("decor_" + kind, func():
		var p := Painter.new(128, 128, 1.0)
		match kind:
			"ruin":
				_shadow(p, 66, 112, 54, 12)
				# muro di cemento crollato con tondini
				p.poly_shaded(PackedVector2Array([Vector2(14, 112), Vector2(18, 40), Vector2(34, 46), Vector2(40, 22), Vector2(58, 30), Vector2(64, 54), Vector2(80, 50), Vector2(86, 70), Vector2(110, 76), Vector2(114, 112)]), 0.42, 0.2)
				for y in [60.0, 80.0, 98.0]:
					p.rect(18, y, 92, 1.4, g(0.18))
				for x in [30.0, 52.0, 74.0, 96.0]:
					p.rect(x, 50, 1.4, 60, g(0.2))
				p.rect(40, 66, 14, 16, g(0.06))
				p.rect(70, 82, 12, 14, g(0.06))
				for k in 5:
					p.line(Vector2(36 + k * 5, 28 + k * 2), Vector2(32 + k * 6, 10 + k * 3), 1.0, g(0.55))
				# runa antica dipinta
				p.ring(92, 92, 7, 7, 1.2, g(0.85))
				p.line(Vector2(92, 85), Vector2(92, 99), 1.2, g(0.85))
				p.scratches(Rect2(16, 40, 96, 70), 10, 51, g(0.12, 0.8))
			"wreck":
				_shadow(p, 66, 98, 56, 14)
				# carcassa di un veicolo corazzato arrugginito
				p.poly_shaded(PackedVector2Array([Vector2(12, 92), Vector2(16, 66), Vector2(36, 62), Vector2(48, 44), Vector2(88, 44), Vector2(100, 62), Vector2(118, 66), Vector2(116, 92)]), 0.48, 0.22)
				p.poly(PackedVector2Array([Vector2(52, 48), Vector2(84, 48), Vector2(92, 62), Vector2(46, 62)]), g(0.08))
				p.line(Vector2(56, 50), Vector2(80, 60), 1.0, g(0.4))
				for x in [30.0, 98.0]:
					p.circle(x, 94, 12, g(0.1))
					p.ring(x, 94, 12, 12, 2.5, g(0.32))
					p.circle(x, 94, 3, g(0.4))
				p.tube(Vector2(64, 46), Vector2(20, 30), 5, 0.35)
				p.rivets(PackedVector2Array([Vector2(24, 74), Vector2(40, 74), Vector2(88, 74), Vector2(104, 74)]), 1.2)
				p.scratches(Rect2(14, 46, 104, 46), 12, 52, g(0.15, 0.8))
			"tree":
				_shadow(p, 64, 116, 26, 7)
				# albero morto contorto
				p.path(PackedVector2Array([Vector2(64, 118), Vector2(60, 90), Vector2(66, 64), Vector2(58, 40)]), 9, g(0.26))
				p.path(PackedVector2Array([Vector2(62, 76), Vector2(84, 58), Vector2(100, 46)]), 4.5, g(0.3))
				p.path(PackedVector2Array([Vector2(60, 60), Vector2(38, 46), Vector2(26, 28)]), 4.0, g(0.3))
				p.path(PackedVector2Array([Vector2(58, 42), Vector2(52, 20), Vector2(56, 8)]), 3.0, g(0.32))
				p.path(PackedVector2Array([Vector2(84, 58), Vector2(92, 34)]), 2.4, g(0.32))
				p.path(PackedVector2Array([Vector2(38, 46), Vector2(20, 50)]), 2.0, g(0.32))
				p.line(Vector2(60, 100), Vector2(66, 70), 1.4, g(0.45))
				# cristallino incastonato nel tronco
				p.poly(PackedVector2Array([Vector2(63, 84), Vector2(67, 76), Vector2(70, 84), Vector2(66, 90)]), g(0.95))
				p.glow(66, 83, 12, 0.5)
			"pillar":
				_shadow(p, 64, 116, 30, 8)
				# pilastro runico spezzato
				p.poly_shaded(PackedVector2Array([Vector2(44, 116), Vector2(84, 116), Vector2(80, 40), Vector2(70, 30), Vector2(62, 38), Vector2(48, 34)]), 0.58, 0.24)
				p.rect(40, 108, 48, 8, g(0.35))
				for k in 4:
					var y := 50.0 + k * 15.0
					p.line(Vector2(56, y), Vector2(64, y + 6), 1.6, g(0.92))
					p.line(Vector2(64, y + 6), Vector2(72, y), 1.6, g(0.92))
				p.glow(64, 76, 22, 0.25)
				p.poly(PackedVector2Array([Vector2(92, 116), Vector2(104, 104), Vector2(112, 114)]), g(0.4))
			"rocks":
				_shadow(p, 64, 104, 46, 12)
				p.sphere(48, 90, 22, 16, 0.4, 0.4)
				p.sphere(80, 96, 18, 12, 0.36, 0.4)
				p.sphere(66, 80, 12, 9, 0.5, 0.4)
				p.scratches(Rect2(28, 74, 72, 34), 6, 53, g(0.15, 0.8))
		_finish_ink(p, 60)
		return p.finish())


# --- strutture ------------------------------------------------------------------------

static func structure(d: StructureData) -> Texture2D:
	var name := d.sprite_name if d.sprite_name != "" else "structure_" + String(d.id)
	return _fetch(name, func():
		var hand := _hand_drawn(name)
		return hand if hand else _gen_structure(d))


static func _gen_structure(d: StructureData) -> Image:
	var p := Painter.new(T * d.size.x, T * d.size.y, 0.5)
	match d.id:
		&"base": _draw_base(p)
		&"machinegun": _draw_machinegun(p)
		&"cannon": _draw_cannon(p)
		&"laser": _draw_laser(p)
		&"antiair": _draw_antiair(p)
		&"slow": _draw_slow(p)
		&"generator": _draw_generator(p)
		&"pylon": _draw_pylon(p)
		&"factory": _draw_factory(p)
		&"depot": _draw_depot(p)
		&"mine": _draw_mine(p)
		_: _draw_generic(p, d)
	return p.finish()


## Piattaforma ottagonale rivettata su cui poggiano le torri.
static func _plate(p: Painter, ry := 13.0) -> void:
	_shadow(p, 33, 47, 27, 11)
	p.poly(Painter.octagon(32, 46, 27, ry + 2), g(0.12))
	p.poly_shaded(Painter.octagon(32, 44, 26, ry), 0.48, 0.30)
	p.poly(Painter.octagon(32, 44, 19, ry * 0.7), g(0.24))
	var rv := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		rv.append(Vector2(32 + cos(a) * 22.5, 44 + sin(a) * ry * 0.85))
	p.rivets(rv, 0.9)


static func _finish_ink(p: Painter, seed_v: int) -> void:
	p.grain(0.025, seed_v)
	p.outline(1.0)


static func _draw_machinegun(p: Painter) -> void:
	_plate(p)
	# sacchetti di sabbia
	for i in 7:
		var a := PI * 0.95 + i * PI * 0.18
		var x := 32 + cos(a) * 23
		var y := 46 + sin(a) * 12 + 3
		p.sphere(x, y, 5.5, 3.6, 0.62, 0.3)
	# torretta
	p.sphere(32, 33, 13, 11, 0.55)
	p.rect(22, 34, 20, 6, g(0.32))
	# canne gemelle
	for x in [27.0, 37.0]:
		p.tube(Vector2(x, 30), Vector2(x, 6), 4.2, 0.52)
		p.rect(x - 2.6, 5, 5.2, 3, g(0.2))
		p.rect(x - 2.6, 15, 5.2, 1.4, g(0.22))
	p.circle(32, 31, 3.2, g(0.2))
	p.glow(32, 31, 4, 0.5)
	p.rivets(PackedVector2Array([Vector2(24, 36), Vector2(40, 36)]), 0.8)
	_finish_ink(p, 3)


static func _draw_cannon(p: Painter) -> void:
	_plate(p, 14)
	# cupola blindata con piastre di recupero
	p.sphere(32, 34, 17, 14, 0.42, 0.4)
	p.poly(PackedVector2Array([Vector2(18, 34), Vector2(24, 24), Vector2(28, 36)]), g(0.34))
	p.poly(PackedVector2Array([Vector2(46, 34), Vector2(40, 24), Vector2(36, 36)]), g(0.30))
	p.scratches(Rect2(18, 22, 28, 22), 4, 8, g(0.62, 0.7))
	# canna pesante con fasce
	p.tube(Vector2(32, 30), Vector2(32, 3), 10, 0.38, 0.4)
	for y in [9.0, 18.0]:
		p.rect(26, y, 12, 2.4, g(0.18))
	p.rect(25, 1, 14, 5, g(0.24))
	p.rect(28, 1, 8, 2, g(0.06))
	p.rivets(PackedVector2Array([Vector2(22, 38), Vector2(42, 38), Vector2(32, 44)]), 1.0)
	_finish_ink(p, 4)


static func _draw_laser(p: Painter) -> void:
	_shadow(p, 33, 52, 22, 8)
	# anello runico a terra
	p.ring(32, 50, 20, 7, 1.0, g(0.8, 0.8))
	for i in 10:
		var a := TAU * i / 10.0
		var c := Vector2(32 + cos(a) * 17, 50 + sin(a) * 5.6)
		p.line(c - Vector2(1.2, 0), c + Vector2(1.2, -1.4), 0.7, g(0.9))
	# treppiede
	for f in [Vector2(14, 54), Vector2(50, 54), Vector2(32, 60)]:
		p.tube(Vector2(32, 34), f, 3.0, 0.45)
	p.sphere(32, 34, 6, 4.5, 0.4)
	# cristallo focalizzatore sospeso
	p.glow(32, 20, 24, 0.55)
	var top := Vector2(32, 2)
	var bot := Vector2(32, 34)
	p.poly(PackedVector2Array([top, Vector2(43, 18), bot, Vector2(21, 18)]), g(0.7))
	p.poly(PackedVector2Array([top, Vector2(32, 18), bot, Vector2(21, 18)]), g(0.95))
	p.poly(PackedVector2Array([top, Vector2(43, 18), Vector2(32, 18)]), g(0.84))
	p.line(Vector2(32, 18), Vector2(43, 18), 0.6, g(0.55))
	p.line(top, bot, 0.5, g(1.0))
	_finish_ink(p, 5)


static func _draw_antiair(p: Painter) -> void:
	_plate(p)
	p.sphere(31, 36, 12, 10, 0.48)
	# quattro canne inclinate verso il cielo
	for k in 4:
		var x := 22.0 + k * 5.0
		p.tube(Vector2(x + 4, 34), Vector2(x - 2, 6), 3.2, 0.55)
		p.rect(x - 3.6, 5, 3.4, 2, g(0.18))
	# radar a parabola
	p.tube(Vector2(44, 38), Vector2(50, 22), 2.0, 0.4)
	p.sphere(51, 20, 8, 5, 0.75, 0.3)
	p.ellipse(51, 20, 5, 3, g(0.45))
	p.line(Vector2(51, 20), Vector2(56, 14), 0.8, g(0.2))
	p.circle(56, 14, 1.4, g(1.0))
	_finish_ink(p, 6)


static func _draw_slow(p: Painter) -> void:
	_shadow(p, 33, 54, 18, 6)
	# campo di stasi
	for i in 3:
		p.ring(32, 52, 12 + i * 5, 4 + i * 1.8, 0.8, g(0.85, 0.5 - i * 0.12))
	# obelisco con rune incise
	var ob := PackedVector2Array([Vector2(24, 56), Vector2(40, 56), Vector2(36, 10), Vector2(32, 3), Vector2(28, 10)])
	p.poly_shaded(ob, 0.55, 0.22)
	p.poly(PackedVector2Array([Vector2(32, 3), Vector2(36, 10), Vector2(40, 56), Vector2(32, 56)]), g(0.2, 0.5))
	var runes := [[30, 16, 34, 20], [34, 16, 30, 22], [29, 28, 35, 28], [32, 25, 32, 33], [30, 40, 34, 44], [34, 40, 30, 46]]
	for r in runes:
		p.line(Vector2(r[0], r[1]), Vector2(r[2], r[3]), 1.0, g(0.98))
	p.glow(32, 30, 14, 0.35)
	p.circle(32, 6, 2.2, g(1.0))
	p.glow(32, 6, 8, 0.7)
	_finish_ink(p, 7)


static func _draw_generator(p: Painter) -> void:
	_shadow(p, 33, 54, 26, 8)
	# basamento con strisce di pericolo
	p.poly_shaded(PackedVector2Array([Vector2(8, 46), Vector2(56, 46), Vector2(54, 56), Vector2(10, 56)]), 0.42, 0.22)
	for k in 6:
		var x := 12.0 + k * 7.5
		p.poly(PackedVector2Array([Vector2(x, 47), Vector2(x + 3.5, 47), Vector2(x + 1, 55), Vector2(x - 2.5, 55)]), g(0.82))
	# tubi laterali
	p.tube(Vector2(12, 40), Vector2(12, 22), 4, 0.5)
	p.tube(Vector2(52, 40), Vector2(52, 22), 4, 0.5)
	p.tube(Vector2(12, 24), Vector2(20, 18), 3, 0.5)
	p.tube(Vector2(52, 24), Vector2(44, 18), 3, 0.5)
	# reattore cilindrico con nucleo d'etere
	p.rect(18, 16, 28, 30, g(0.4))
	p.tube(Vector2(18, 31), Vector2(46, 31), 0.1, 0.4)
	for x in range(18, 46):
		var t := (x - 18) / 28.0
		p.rect(x, 16, 1, 30, g(0.55 - absf(t - 0.35) * 0.5))
	p.ellipse(32, 46, 14, 4, g(0.25))
	p.ellipse(32, 16, 14, 5, g(0.6))
	p.ellipse(32, 16, 9, 3, g(0.3))
	p.rect(26, 22, 12, 18, g(0.08))
	p.glow(32, 31, 16, 0.75)
	p.rect(29, 24, 6, 14, g(1.0))
	for y in [20.0, 42.0]:
		p.rivets(PackedVector2Array([Vector2(21, y), Vector2(43, y)]), 0.8)
	_finish_ink(p, 8)


static func _draw_pylon(p: Painter) -> void:
	_shadow(p, 33, 58, 14, 4)
	var L := Vector2(20, 58)
	var R := Vector2(44, 58)
	var top := Vector2(32, 10)
	p.line(L, Vector2(29, 12), 2.6, g(0.5))
	p.line(R, Vector2(35, 12), 2.6, g(0.38))
	for k in 4:
		var y0 := 56.0 - k * 11.0
		var y1 := y0 - 11.0
		var hw0 := 12.0 - k * 2.2
		var hw1 := hw0 - 2.2
		p.line(Vector2(32 - hw0, y0), Vector2(32 + hw1, y1), 1.1, g(0.55))
		p.line(Vector2(32 + hw0, y0), Vector2(32 - hw1, y1), 1.1, g(0.45))
	# traversa con isolatori
	p.tube(Vector2(12, 18), Vector2(52, 18), 3, 0.55)
	for x in [14.0, 50.0]:
		for k in 3:
			p.ellipse(x, 21 + k * 2.6, 2.4, 1.2, g(0.85))
	p.line(top, Vector2(32, 18), 2.0, g(0.5))
	# scintilla sospesa
	p.glow(32, 6, 12, 0.8)
	var star := PackedVector2Array()
	for i in 8:
		var rr := 5.0 if i % 2 == 0 else 1.6
		var a := TAU * i / 8.0 - PI / 2
		star.append(Vector2(32 + cos(a) * rr, 6 + sin(a) * rr))
	p.poly(star, g(1.0))
	_finish_ink(p, 9)


static func _draw_factory(p: Painter) -> void:
	_shadow(p, 33, 56, 28, 7)
	# corpo con tetto a denti di sega
	p.poly_shaded(PackedVector2Array([Vector2(6, 26), Vector2(58, 26), Vector2(58, 56), Vector2(6, 56)]), 0.46, 0.26)
	for k in 3:
		var x := 6.0 + k * 17.3
		p.poly(PackedVector2Array([Vector2(x, 26), Vector2(x + 17.3, 26), Vector2(x + 17.3, 16)]), g(0.62))
		p.poly(PackedVector2Array([Vector2(x + 14, 24), Vector2(x + 17, 24), Vector2(x + 17, 18)]), g(0.9))
	# ciminiera e fumo
	p.tube(Vector2(48, 20), Vector2(48, 2), 6, 0.35)
	for k in 3:
		p.circle(44 - k * 6, 4 - k * 1.0, 4 + k, g(0.7, 0.55 - k * 0.12))
	# portone e ingranaggio
	p.rect(12, 38, 16, 18, g(0.12))
	for y in range(40, 56, 3):
		p.rect(12, y, 16, 0.8, g(0.3))
	p.circle(44, 42, 8, g(0.62))
	for i in 8:
		var a := TAU * i / 8.0
		p.line(Vector2(44, 42), Vector2(44 + cos(a) * 10, 42 + sin(a) * 10), 2.6, g(0.62))
	p.circle(44, 42, 3.5, g(0.2))
	p.scratches(Rect2(6, 28, 52, 26), 5, 12, g(0.18, 0.6))
	_finish_ink(p, 10)


static func _draw_depot(p: Painter) -> void:
	_shadow(p, 33, 56, 28, 7)
	# casse impilate con cinghie
	var boxes := [[8, 34, 24, 22, 0.52], [32, 34, 24, 22, 0.44], [18, 14, 26, 22, 0.58]]
	for b in boxes:
		var x: float = b[0]
		var y: float = b[1]
		var bw: float = b[2]
		var bh: float = b[3]
		p.poly_shaded(PackedVector2Array([Vector2(x, y), Vector2(x + bw, y), Vector2(x + bw, y + bh), Vector2(x, y + bh)]), b[4] + 0.08, b[4] - 0.12)
		for k in range(1, 4):
			p.rect(x, y + bh * k / 4.0, bw, 0.7, g(0.2))
		p.rect(x + bw * 0.3, y, 2.2, bh, g(0.25))
		p.rect(x + bw * 0.7, y, 2.2, bh, g(0.25))
		# marchio a stampino: proiettile
		p.poly(PackedVector2Array([Vector2(x + bw * 0.5, y + 5), Vector2(x + bw * 0.5 + 3, y + 9), Vector2(x + bw * 0.5 + 3, y + bh - 5), Vector2(x + bw * 0.5 - 3, y + bh - 5), Vector2(x + bw * 0.5 - 3, y + 9)]), g(0.88))
	p.grain(0.04, 13)
	_finish_ink(p, 11)


static func _draw_mine(p: Painter) -> void:
	_shadow(p, 33, 56, 26, 7)
	_crystals(p, 32, 52, 0.75)
	# castelletto di trivellazione
	p.line(Vector2(12, 58), Vector2(32, 8), 3.0, g(0.5))
	p.line(Vector2(52, 58), Vector2(32, 8), 3.0, g(0.36))
	p.line(Vector2(18, 42), Vector2(46, 42), 2.0, g(0.45))
	p.line(Vector2(23, 30), Vector2(41, 30), 2.0, g(0.45))
	p.tube(Vector2(32, 10), Vector2(32, 50), 3.5, 0.6)
	p.ring(32, 9, 6, 6, 1.6, g(0.7))
	p.circle(32, 9, 1.6, g(0.2))
	p.rect(26, 44, 12, 6, g(0.3))
	_finish_ink(p, 14)


static func _draw_base(p: Painter) -> void:
	# cittadella: mura ottagonali merlate, torre centrale con nucleo di cristallo
	_shadow(p, 66, 104, 60, 20)
	p.poly(Painter.octagon(64, 92, 60, 30), g(0.12))
	p.poly_shaded(Painter.octagon(64, 88, 58, 28), 0.5, 0.3)
	for i in 16:
		var a := TAU * i / 16.0
		var c := Vector2(64 + cos(a) * 54, 82 + sin(a) * 25)
		p.rect(c.x - 4, c.y - 5, 8, 7, g(0.6 if sin(a) < 0 else 0.4))
	p.poly(Painter.octagon(64, 86, 42, 19), g(0.22))
	# portone
	p.poly(PackedVector2Array([Vector2(54, 116), Vector2(54, 100), Vector2(64, 94), Vector2(74, 100), Vector2(74, 116)]), g(0.08))
	for x in [57.0, 61.0, 65.0, 69.0]:
		p.rect(x, 100, 1.2, 15, g(0.3))
	# torre centrale
	p.rect(44, 44, 40, 42, g(0.4))
	for x in range(44, 84):
		var t := (x - 44) / 40.0
		p.rect(x, 44, 1, 42, g(0.58 - absf(t - 0.3) * 0.45))
	p.ellipse(64, 44, 20, 7, g(0.66))
	p.ellipse(64, 86, 20, 6, g(0.28))
	for y in [56.0, 70.0]:
		p.rect(50, y, 4, 7, g(0.1))
		p.rect(74, y, 4, 7, g(0.1))
		p.glow(52, y + 3, 5, 0.5)
		p.glow(76, y + 3, 5, 0.5)
	p.rivets(PackedVector2Array([Vector2(47, 50), Vector2(81, 50), Vector2(47, 80), Vector2(81, 80)]), 1.1)
	# antenne e stendardi
	p.line(Vector2(28, 76), Vector2(28, 30), 1.6, g(0.5))
	p.poly(PackedVector2Array([Vector2(29, 32), Vector2(44, 36), Vector2(29, 44)]), g(0.82))
	p.line(Vector2(100, 76), Vector2(100, 26), 1.6, g(0.5))
	p.poly(PackedVector2Array([Vector2(99, 28), Vector2(84, 32), Vector2(99, 40)]), g(0.82))
	p.line(Vector2(76, 44), Vector2(86, 14), 1.2, g(0.6))
	p.circle(86, 14, 2, g(1.0))
	# nucleo di cristallo
	p.glow(64, 28, 34, 0.6)
	p.poly(PackedVector2Array([Vector2(64, 2), Vector2(75, 26), Vector2(64, 46), Vector2(53, 26)]), g(0.75))
	p.poly(PackedVector2Array([Vector2(64, 2), Vector2(64, 26), Vector2(64, 46), Vector2(53, 26)]), g(0.97))
	p.line(Vector2(53, 26), Vector2(75, 26), 0.8, g(0.5))
	p.scratches(Rect2(10, 70, 108, 34), 8, 21, g(0.16, 0.7))
	_finish_ink(p, 15)


static func _draw_generic(p: Painter, d: StructureData) -> void:
	_plate(p)
	p.sphere(32, 34, 14, 12, Palette.by_name(d.palette_color).r * 0.7)
	_finish_ink(p, 1)


# --- personaggi in pixel art (disegnati a mano in assets/pixelart/*.txt) ------------------

const PIXELART_DIR := "res://assets/pixelart/"
## Ogni pixel dei disegni diventa un blocco PX x PX a schermo (zoom 1).
const PX := 2
const PIX_COLORS := {"k": 0.04, "d": 0.30, "l": 0.66, "w": 0.95}


## Legge un disegno a caratteri: k nero, d grigio scuro, l grigio chiaro, w bianco, . vuoto.
## Una sezione "@hurt x y" contiene la variante del viso da ferito (. = invariato).
static func _read_pixelart(name: String) -> Dictionary:
	var path := PIXELART_DIR + name + ".txt"
	var base: Array = []
	var hurt: Array = []
	var hurt_at := Vector2i.ZERO
	var scale := PX
	var cur := base
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Disegno mancante: " + path)
		return {"base": ["k"], "hurt": [], "hurt_at": hurt_at, "scale": PX}
	while not f.eof_reached():
		var line := f.get_line().rstrip("\r")
		if line.begins_with(";") or line.strip_edges() == "":
			continue
		if line.begins_with("@scale"):
			scale = int(line.split(" ", false)[1])
			continue
		if line.begins_with("@hurt"):
			var parts := line.split(" ", false)
			hurt_at = Vector2i(int(parts[1]), int(parts[2]))
			cur = hurt
			continue
		cur.append(line)
	return {"base": base, "hurt": hurt, "hurt_at": hurt_at, "scale": scale}


static func _pixelart_image(rows: Array, overlay: Array = [], at := Vector2i.ZERO) -> Image:
	var wd := 0
	for r in rows:
		wd = maxi(wd, r.length())
	var img := Image.create_empty(wd, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if PIX_COLORS.has(ch):
				img.set_pixel(x, y, Palette.gray(PIX_COLORS[ch]))
	for y in overlay.size():
		var r: String = overlay[y]
		for x in r.length():
			var ch := r[x]
			if PIX_COLORS.has(ch) and at.x + x < wd and at.y + y < rows.size():
				img.set_pixel(at.x + x, at.y + y, Palette.gray(PIX_COLORS[ch]))
	return img


## Secondo fotogramma dell'animazione (stile sala giochi: 2 pose che si alternano).
## A terra: la gamba sinistra si alza di un pixel. In volo: le ali si abbassano di un pixel.
static func _second_frame(img: Image, flying: bool, step := 1) -> Image:
	var out := img.duplicate() as Image
	var W := img.get_width()
	var H := img.get_height()
	if flying:
		# le ali (ai lati, metà alta) si abbassano
		for y in range(H - 1, step - 1, -1):
			for x in W:
				if (x < W * 0.33 or x > W * 0.67) and y < H * 0.55:
					out.set_pixel(x, y, img.get_pixel(x, y - step))
	else:
		# la gamba sinistra si alza
		var start := int(H * 0.68)
		for y in range(start, H):
			for x in range(0, W / 2):
				out.set_pixel(x, y, img.get_pixel(x, y + step) if y + step < H else Color(0, 0, 0, 0))
	return out


static func enemy(d: EnemyData, hurt := false, frame := 0) -> Texture2D:
	var base := d.sprite_name if d.sprite_name != "" else "enemy_" + String(d.id)
	var name := base + ("_hurt" if hurt else "") + ("_b" if frame == 1 else "")
	return _fetch(name, func():
		var art := _read_pixelart(base)
		var sc: int = art["scale"]
		var img: Image = _pixelart_image(art["base"], art["hurt"] if hurt else [], art["hurt_at"])
		if frame == 1:
			img = _second_frame(img, d.flying, 2 if sc == 1 else 1)
		if sc > 1:
			img.resize(img.get_width() * sc, img.get_height() * sc, Image.INTERPOLATE_NEAREST)
		return img)


# --- icone di stato (sempre lo stesso significato) --------------------------------------

## "energy" = fulmine (niente energia), "ammo" = cassa (niente munizioni),
## "wrench" = chiave (usura sotto il 50%), "stop" = struttura ferma.
static func icon(name: String) -> Texture2D:
	return _fetch("icon_" + name, func():
		var hand := _hand_drawn("icon_" + name)
		return hand if hand else _gen_icon(name))


static func _gen_icon(name: String) -> Image:
	var p := Painter.new(24, 24, 0.5)
	p.circle(12, 12, 11, g(0.05))
	p.ring(12, 12, 11, 11, 1.2, g(0.95))
	match name:
		"energy":
			p.poly(PackedVector2Array([Vector2(13.5, 3), Vector2(6.5, 13.5), Vector2(11.5, 13.5), Vector2(9.5, 21), Vector2(17.5, 9.5), Vector2(12.5, 9.5)]), g(1.0))
		"ammo":
			p.rect(6, 8, 12, 10, g(0.9))
			p.rect(6, 8, 12, 2, g(0.5))
			p.rect(11, 8, 2, 10, g(0.4))
			p.line(Vector2(7, 19), Vector2(17, 6), 1.6, g(0.05))
		"wrench":
			p.line(Vector2(7, 17), Vector2(15, 9), 3.0, g(0.95))
			p.ring(16, 8, 4, 4, 1.8, g(0.95))
			p.rect(16, 3, 4, 4, g(0.05))
		"stop":
			p.rect(6, 10.5, 12, 3, g(1.0))
		"lock":
			pass
	return p.finish()


# --- ritratto dell'ingegnera (128x128) --------------------------------------------------

static func portrait() -> Texture2D:
	return _fetch("portrait_engineer", func():
		var art := _read_pixelart("portrait_engineer")
		var img: Image = _pixelart_image(art["base"])
		var sc: int = art["scale"]
		if sc > 1:
			img.resize(img.get_width() * sc, img.get_height() * sc, Image.INTERPOLATE_NEAREST)
		return img)


static func lock_icon() -> Texture2D:
	return _fetch("icon_lock", func():
		var hand := _hand_drawn("icon_lock")
		if hand:
			return hand
		var p := Painter.new(64, 64, 0.5)
		p.ring(32, 32, 30, 30, 1.2, g(0.7))
		p.ring(32, 32, 26, 26, 0.6, g(0.5))
		for i in 12:
			var a := TAU * i / 12.0
			p.line(Vector2(32 + cos(a) * 26.5, 32 + sin(a) * 26.5), Vector2(32 + cos(a) * 29, 32 + sin(a) * 29), 1.0, g(0.8))
		p.ring(32, 26, 9, 10, 3, g(0.7))
		p.rect(19, 28, 26, 20, g(0.6))
		p.rect(19, 28, 26, 4, g(0.8))
		p.circle(32, 37, 3, g(0.08))
		p.rect(31, 37, 2, 6, g(0.08))
		p.outline(1.0)
		return p.finish())


## Versione ingrandita di una texture per le icone dell'interfaccia (fattore intero, pixel netti).
static func scaled(tex: Texture2D, px: int) -> Texture2D:
	var key := "%s_px%d" % [tex.get_instance_id(), px]
	if _cache.has(key):
		return _cache[key]
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var side := maxi(img.get_width(), img.get_height())
	if px >= side:
		var k := maxi(px / side, 1)
		img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	else:
		var k := maxi(side / px, 1)
		img.resize(maxi(img.get_width() / k, 1), maxi(img.get_height() / k, 1), Image.INTERPOLATE_NEAREST)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
