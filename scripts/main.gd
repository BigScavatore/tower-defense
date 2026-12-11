extends Node2D
## Controller principale (Tappa 1): piazzamento della Mitragliera e avvio ondate.

@onready var world: GameWorld = $World
@onready var camera: Camera2D = $Camera

var _build: StructureData = null


func _ready() -> void:
	var t := GameMap.TILE
	camera.bounds = Rect2(Vector2(world.map.bounds.position * t), Vector2(world.map.bounds.size * t))
	camera.position = world.base_center()
	GameState.begin_prep()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_B:
				_build = GameState.defs[&"machinegun"]
			KEY_ESCAPE:
				_build = null
			KEY_ENTER, KEY_KP_ENTER:
				GameState.start_wave()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_build = null
		elif event.button_index == MOUSE_BUTTON_LEFT and _build:
			var c := world.map.world_to_cell(get_global_mouse_position())
			if world.map.build_block_reason(c, _build) == "" and GameState.can_afford(_build.cost):
				world.place_structure(_build, c)
