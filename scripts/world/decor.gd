extends Node2D
## Decorazioni nella terra di nessuno (fuori dai settori): rovine, relitti, alberi morti,
## pilastri runici. Solo grafica, posizioni deterministiche.

@export var map_path: NodePath
@onready var map: GameMap = get_node(map_path)
var _items: Array = []


func _ready() -> void:
	call_deferred("_place")


func _place() -> void:
	_items.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2077
	var b := map.bounds
	for y in range(b.position.y, b.end.y, 2):
		for x in range(b.position.x, b.end.x, 2):
			var c := Vector2i(x, y)
			# solo dove tutto il blocco 2x2 è fuori dai settori
			var free := true
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				if map.sector_of(c + d) != &"":
					free = false
			if free and rng.randf() < 0.45:
				var kind: String = Art.DECOR_KINDS[rng.randi() % Art.DECOR_KINDS.size()]
				var jitter := Vector2(rng.randf_range(-16, 16), rng.randf_range(-16, 16))
				_items.append([kind, Vector2(c * GameMap.TILE) + jitter, rng.randf() < 0.5])
	_items.sort_custom(func(a, b): return a[1].y < b[1].y)
	queue_redraw()


func _draw() -> void:
	for it in _items:
		var tex := Art.decor(it[0])
		var s := Vector2(128, 128)
		if it[2]:
			draw_set_transform(it[1] + Vector2(128, 0), 0, Vector2(-1, 1))
			draw_texture_rect(tex, Rect2(Vector2.ZERO, s), false, Color(0.8, 0.8, 0.8))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(tex, Rect2(it[1], s), false, Color(0.8, 0.8, 0.8))
