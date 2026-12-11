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
	var icons: Array = status_icons(s)
	var w := s.data.size.x * GameMap.TILE
	var x := (w - icons.size() * 7) / 2.0
	for name in icons:
		draw_texture(Art.icon(name), Vector2(x, -7))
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
