class_name StructureView
extends Node2D
## Grafica di una struttura: sprite + icone di stato (fulmine, cassa, chiave).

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
	_sprite.modulate = Color(1, 1, 1) if s.is_working() else Color(0.55, 0.55, 0.6)


func _draw() -> void:
	if s.data.is_depot() and GameState.is_unlocked(&"ammo"):
		var w := float(s.data.size.x * GameMap.TILE) - 4.0
		var y := float(s.data.size.y * GameMap.TILE) - 2.0
		draw_rect(Rect2(2, y, w, 2), Palette.INK)
		draw_rect(Rect2(2, y, w * clampf(s.stock / s.data.depot_capacity, 0, 1), 2), Palette.SAND)
	if GameState.is_unlocked(&"wear") and s.data.category != StructureData.Category.BASE and s.health_pct() < 0.999:
		var bw := float(s.data.size.x * GameMap.TILE) - 4.0
		var p := s.health_pct()
		draw_rect(Rect2(2, -2, bw, 2), Palette.INK)
		draw_rect(Rect2(2, -2, bw * p, 2), Palette.GREEN if p >= GameState.balance.wear_threshold else Palette.RED)
	var icons: Array = status_icons(s)
	var w := s.data.size.x * GameMap.TILE
	var x := (w - icons.size() * 7) / 2.0
	for name in icons:
		draw_texture(Art.icon(name), Vector2(x, -11))
		x += 7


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
	if GameState.is_unlocked(&"wear") and st.health_pct() < GameState.balance.wear_threshold:
		out.append("wrench")
	return out
