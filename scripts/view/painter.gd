class_name Painter
extends RefCounted
## Piccolo motore di disegno su Image per la grafica segnaposto in pixel art.
## Le coordinate sono sempre nello spazio finale (es. 0..64). La tela interna ha
## risoluzione w*ss: con ss = 0.5 ogni pixel della tela diventa un blocco 2x2 a schermo.
## Alla fine (pixel mode) i grigi vengono ridotti a 4 toni con retinatura ordinata (Bayer)
## e la tela viene ingrandita senza filtro: pixel netti come nei giochi da sala anni '80.

var img: Image
var ss := 2.0
var w := 64
var h := 64
## Aloni luminosi: applicati alla fine, sopra tutto e senza contorno.
var _glows: Array = []


## Toni della pixel art (dal nero al bianco).
const LEVELS := [0.04, 0.30, 0.66, 0.95]
const BAYER := [0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0]


func _init(width: int, height: int, supersample := 0.5) -> void:
	w = width
	h = height
	ss = supersample
	img = Image.create_empty(maxi(int(w * ss), 1), maxi(int(h * ss), 1), false, Image.FORMAT_RGBA8)


## Riduce alla dimensione finale.
func finish() -> Image:
	for gl in _glows:
		_apply_glow(gl[0], gl[1], gl[2], gl[3])
	_glows.clear()
	if ss <= 1.0:
		quantize()
		img.resize(w, h, Image.INTERPOLATE_NEAREST)
	elif ss > 1.0:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return img


## Riduce a 4 toni di grigio con retinatura ordinata; trasparenza a soglia (anch'essa retinata).
func quantize() -> void:
	for py in img.get_height():
		for px in img.get_width():
			var c := img.get_pixel(px, py)
			if c.a <= 0.0:
				continue
			var th: float = (BAYER[(py % 4) * 4 + (px % 4)] + 0.5) / 16.0
			if c.a < th:
				img.set_pixel(px, py, Color(0, 0, 0, 0))
				continue
			var v := clampf(c.r * 0.3 + c.g * 0.59 + c.b * 0.11, 0.0, 1.0)
			var out: float = LEVELS[0]
			for i in range(LEVELS.size() - 1):
				var a: float = LEVELS[i]
				var b: float = LEVELS[i + 1]
				if v <= b or i == LEVELS.size() - 2:
					var t := clampf((v - a) / (b - a), 0.0, 1.0)
					out = b if t > th else a
					break
			img.set_pixel(px, py, Palette.gray(out))


# --- utilità interne -------------------------------------------------------------

func _bbox(x0: float, y0: float, x1: float, y1: float) -> Rect2i:
	var a := Vector2i(maxi(floori(x0 * ss) - 1, 0), maxi(floori(y0 * ss) - 1, 0))
	var b := Vector2i(mini(ceili(x1 * ss) + 1, img.get_width()), mini(ceili(y1 * ss) + 1, img.get_height()))
	return Rect2i(a, b - a)


func _put(x: int, y: int, c: Color) -> void:
	if c.a >= 0.999:
		img.set_pixel(x, y, c)
	elif c.a > 0.0:
		img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


# --- forme piene -----------------------------------------------------------------

func rect(x: float, y: float, rw: float, rh: float, c: Color) -> void:
	var r := _bbox(x, y, x + rw, y + rh)
	for py in range(r.position.y, r.end.y):
		var fy := (py + 0.5) / ss
		if fy < y or fy > y + rh:
			continue
		for px in range(r.position.x, r.end.x):
			var fx := (px + 0.5) / ss
			if fx >= x and fx <= x + rw:
				_put(px, py, c)


func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	var r := _bbox(cx - rx, cy - ry, cx + rx, cy + ry)
	for py in range(r.position.y, r.end.y):
		var dy := ((py + 0.5) / ss - cy) / ry
		for px in range(r.position.x, r.end.x):
			var dx := ((px + 0.5) / ss - cx) / rx
			if dx * dx + dy * dy <= 1.0:
				_put(px, py, c)


func circle(cx: float, cy: float, rr: float, c: Color) -> void:
	ellipse(cx, cy, rr, rr, c)


func ring(cx: float, cy: float, rx: float, ry: float, thick: float, c: Color) -> void:
	var r := _bbox(cx - rx - thick, cy - ry - thick, cx + rx + thick, cy + ry + thick)
	var irx := maxf(rx - thick, 0.01)
	var iry := maxf(ry - thick, 0.01)
	for py in range(r.position.y, r.end.y):
		var fy := (py + 0.5) / ss - cy
		for px in range(r.position.x, r.end.x):
			var fx := (px + 0.5) / ss - cx
			var o := (fx / rx) * (fx / rx) + (fy / ry) * (fy / ry)
			var i := (fx / irx) * (fx / irx) + (fy / iry) * (fy / iry)
			if o <= 1.0 and i >= 1.0:
				_put(px, py, c)


func poly(points: PackedVector2Array, c: Color) -> void:
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for p in points:
		mn = mn.min(p)
		mx = mx.max(p)
	var r := _bbox(mn.x, mn.y, mx.x, mx.y)
	for py in range(r.position.y, r.end.y):
		for px in range(r.position.x, r.end.x):
			if Geometry2D.is_point_in_polygon(Vector2((px + 0.5) / ss, (py + 0.5) / ss), points):
				_put(px, py, c)


## Segmento spesso con estremi arrotondati.
func line(a: Vector2, b: Vector2, width: float, c: Color) -> void:
	var hw := width * 0.5
	var r := _bbox(minf(a.x, b.x) - hw, minf(a.y, b.y) - hw, maxf(a.x, b.x) + hw, maxf(a.y, b.y) + hw)
	for py in range(r.position.y, r.end.y):
		for px in range(r.position.x, r.end.x):
			var p := Vector2((px + 0.5) / ss, (py + 0.5) / ss)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= hw:
				_put(px, py, c)


## Polilinea spessa.
func path(points: PackedVector2Array, width: float, c: Color) -> void:
	for i in range(points.size() - 1):
		line(points[i], points[i + 1], width, c)


# --- forme con chiaroscuro (luce da in alto a sinistra) ---------------------------------

func sphere(cx: float, cy: float, rx: float, ry: float, base: float, contrast := 0.35) -> void:
	var r := _bbox(cx - rx, cy - ry, cx + rx, cy + ry)
	for py in range(r.position.y, r.end.y):
		var dy := ((py + 0.5) / ss - cy) / ry
		for px in range(r.position.x, r.end.x):
			var dx := ((px + 0.5) / ss - cx) / rx
			var d2 := dx * dx + dy * dy
			if d2 > 1.0:
				continue
			var nz := sqrt(1.0 - d2)
			var lit := (-dx * 0.55 - dy * 0.65 + nz * 0.5)
			var v := clampf(base + contrast * (lit - 0.35), 0.0, 1.0)
			if d2 > 0.82:
				v *= 0.8
			img.set_pixel(px, py, Palette.gray(v))


## Barra cilindrica (canne, tubi): sfumata trasversalmente.
func tube(a: Vector2, b: Vector2, width: float, base: float, contrast := 0.35) -> void:
	var hw := width * 0.5
	var dir := (b - a).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	if nrm.x + nrm.y > 0.0:
		nrm = -nrm
	var r := _bbox(minf(a.x, b.x) - hw, minf(a.y, b.y) - hw, maxf(a.x, b.x) + hw, maxf(a.y, b.y) + hw)
	for py in range(r.position.y, r.end.y):
		for px in range(r.position.x, r.end.x):
			var p := Vector2((px + 0.5) / ss, (py + 0.5) / ss)
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			var d := q.distance_to(p)
			if d > hw:
				continue
			var side := (p - q).dot(nrm) / hw
			var v := clampf(base + contrast * side * 0.8 - (0.12 if absf(side) > 0.8 else 0.0), 0.0, 1.0)
			img.set_pixel(px, py, Palette.gray(v))


## Poligono con sfumatura verticale (dall'alto chiaro al basso scuro).
func poly_shaded(points: PackedVector2Array, top: float, bottom: float) -> void:
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for p in points:
		mn = mn.min(p)
		mx = mx.max(p)
	var r := _bbox(mn.x, mn.y, mx.x, mx.y)
	for py in range(r.position.y, r.end.y):
		var t := clampf(((py + 0.5) / ss - mn.y) / maxf(mx.y - mn.y, 0.01), 0.0, 1.0)
		var c := Palette.gray(lerpf(top, bottom, t))
		for px in range(r.position.x, r.end.x):
			if Geometry2D.is_point_in_polygon(Vector2((px + 0.5) / ss, (py + 0.5) / ss), points):
				img.set_pixel(px, py, c)


## Alone luminoso (bianco morbido), per cristalli ed energia.
func glow(cx: float, cy: float, rr: float, strength := 0.8) -> void:
	_glows.append([cx, cy, rr, strength])


func _apply_glow(cx: float, cy: float, rr: float, strength: float) -> void:
	var r := _bbox(cx - rr, cy - rr, cx + rr, cy + rr)
	for py in range(r.position.y, r.end.y):
		for px in range(r.position.x, r.end.x):
			var d := Vector2((px + 0.5) / ss - cx, (py + 0.5) / ss - cy).length() / rr
			if d < 1.0:
				_put(px, py, Color(1, 1, 1, strength * (1.0 - d) * (1.0 - d)))


# --- texture ---------------------------------------------------------------------

## Granulosità sui pixel già disegnati (sporco, ruggine, polvere).
func grain(amount: float, seed_v: int, area := Rect2(-1, -1, -1, -1)) -> void:
	if ss <= 1.0:
		amount *= 0.3  # in pixel art la grana diventerebbe solo rumore
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var r := Rect2i(0, 0, img.get_width(), img.get_height())
	if area.size.x > 0:
		r = _bbox(area.position.x, area.position.y, area.end.x, area.end.y)
	for py in range(r.position.y, r.end.y):
		for px in range(r.position.x, r.end.x):
			var c := img.get_pixel(px, py)
			if c.a <= 0.0:
				continue
			var n := rng.randf_range(-amount, amount)
			img.set_pixel(px, py, Color(clampf(c.r + n, 0, 1), clampf(c.g + n, 0, 1), clampf(c.b + n, 0, 1), c.a))


## Tratteggio diagonale (ombre "a china") sui pixel già disegnati più scuri di una soglia.
func hatch(spacing: float, below: float, c: Color) -> void:
	var sp := spacing * ss
	for py in img.get_height():
		for px in img.get_width():
			var p := img.get_pixel(px, py)
			if p.a > 0.5 and p.r < below and fmod(px + py, sp) < ss * 0.7:
				img.set_pixel(px, py, p.blend(c))


## Graffi e crepe: brevi linee sottili casuali entro un'area.
func scratches(area: Rect2, count: int, seed_v: int, c: Color, only_on_paint := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in count:
		var a := area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y)
		var pts := PackedVector2Array([a])
		var dir := Vector2.RIGHT.rotated(rng.randf() * TAU)
		for k in rng.randi_range(2, 4):
			dir = dir.rotated(rng.randf_range(-0.8, 0.8))
			pts.append(pts[pts.size() - 1] + dir * rng.randf_range(2.0, 6.0))
		for k in range(pts.size() - 1):
			_line_masked(pts[k], pts[k + 1], 0.6, c, only_on_paint)


func _line_masked(a: Vector2, b: Vector2, width: float, c: Color, masked: bool) -> void:
	var hw := width * 0.5
	var r := _bbox(minf(a.x, b.x) - hw, minf(a.y, b.y) - hw, maxf(a.x, b.x) + hw, maxf(a.y, b.y) + hw)
	for py in range(r.position.y, r.end.y):
		for px in range(r.position.x, r.end.x):
			if masked and img.get_pixel(px, py).a < 0.5:
				continue
			var p := Vector2((px + 0.5) / ss, (py + 0.5) / ss)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= hw:
				_put(px, py, c)


## Contorno nero attorno a tutto ciò che è disegnato (stile inchiostro). Usa operazioni native.
func outline(thick := 1.0, c := Palette.BLACK) -> void:
	var t := maxi(int(round(thick * ss)), 1)
	var W := img.get_width()
	var H := img.get_height()
	var src := img.duplicate() as Image
	# maschera netta: solo i pixel davvero disegnati generano il contorno
	var mask := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for py in H:
		for px in W:
			if src.get_pixel(px, py).a > 0.5:
				mask.set_pixel(px, py, Color.WHITE)
	var solid := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	solid.fill(c)
	var out := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var full := Rect2i(0, 0, W, H)
	for oy in range(-t, t + 1):
		for ox in range(-t, t + 1):
			if ox * ox + oy * oy <= t * t:
				out.blend_rect_mask(solid, mask, full, Vector2i(ox, oy))
	out.blend_rect(src, full, Vector2i.ZERO)
	img = out


## Bulloni (rivetti) lungo una serie di punti.
func rivets(points: PackedVector2Array, rr := 0.9) -> void:
	for p in points:
		circle(p.x, p.y, rr, Palette.gray(0.15))
		circle(p.x - rr * 0.3, p.y - rr * 0.3, rr * 0.45, Palette.gray(0.85))


static func octagon(cx: float, cy: float, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		pts.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	return pts
