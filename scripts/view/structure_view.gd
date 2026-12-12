class_name StructureView
extends Node2D
## Grafica di una struttura: sprite + icone di stato (fulmine, cassa, chiave, stop) + barre.

const ICON := 24.0
var s: Structure
var _sprite: Sprite2D


func _ready() -> void:
	s = get_parent()
	_sprite = Sprite2D.new()
	_sprite.texture = Art.structure(s.data)
	_sprite.centered = false
	add_child(_sprite)


func _process(_delta: float) -> void:
	queue_redraw()
	_sprite.modulate = Color(1, 1, 1) if s.is_working() else Color(0.45, 0.45, 0.45)


func _draw() -> void:
	var w := float(s.data.size.x * GameMap.TILE)
	var h := float(s.data.size.y * GameMap.TILE)
	if s.data.is_depot() and GameState.is_unlocked(&"ammo"):
		_bar(Vector2(8, h - 6), w - 16, s.stock / s.data.depot_capacity, Palette.SUPPLY)
	if GameState.is_unlocked(&"wear") and s.data.category != StructureData.Category.BASE and s.health_pct() < 0.999:
		var p := s.health_pct()
		_bar(Vector2(8, -4), w - 16, p, Palette.GOOD if p >= GameState.balance.wear_threshold else Palette.BAD)
	var icons: Array = status_icons(s)
	var x := (w - icons.size() * (ICON + 2)) / 2.0
	for name in icons:
		draw_texture_rect(Art.icon(name), Rect2(x, -ICON - 8, ICON, ICON), false)
		x += ICON + 2


func _bar(pos: Vector2, width: float, frac: float, col: Color) -> void:
	draw_rect(Rect2(pos - Vector2(1, 1), Vector2(width + 2, 6)), Palette.BLACK)
	draw_rect(Rect2(pos, Vector2(width * clampf(frac, 0.0, 1.0), 4)), col)


## Le icone mostrate sopra una struttura. Stesso significato ovunque.
static func status_icons(st: Structure) -> Array:
	var out: Array = []
	if st.data.category == StructureData.Category.BASE:
		return out
	if st.shutdown or st.health <= 0.0:
		out.append("stop")
	if st.data.energy_use > 0.0 and GameState.is_unlocked(&"energy") and (not st.powered or st.energy_ratio < 0.999):
		out.append("energy")
	if st.data.uses_ammo() and GameState.is_unlocked(&"ammo") and st.ammo < st.data.ammo_per_shot:
		out.append("ammo")
	if st.cooling_factor() < 1.0:
		out.append("heat")
	if GameState.is_unlocked(&"wear") and st.health_pct() < GameState.balance.wear_threshold:
		out.append("wrench")
	return out
