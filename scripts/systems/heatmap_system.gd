extends Node
## Mappa di calore: dove passano (tempo), dove muoiono e dove sfondano i nemici.
## "Sfondano" = caselle attraversate dai nemici che poi hanno raggiunto la Base.
## I dati sono conservati nel registro (Stats.heat) e salvati con la partita.

const TICK := 0.25
var _t := 0.0
## instance_id del nemico -> {cella: true} (traccia del suo passaggio)
var _trails: Dictionary = {}


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_killed)
	EventBus.enemy_reached_base.connect(_on_reached)


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.WAVE:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t += TICK
	var map: GameMap = GameState.world.map
	for e in GameState.enemies:
		if e.dead:
			continue
		var c := map.world_to_cell(e.position)
		_add("pass", c, TICK)
		var id: int = e.get_instance_id()
		if not _trails.has(id):
			_trails[id] = {}
		_trails[id][c] = true


func _add(kind: String, c: Vector2i, v: float) -> void:
	var g: Dictionary = Stats.heat[kind]
	g[c] = g.get(c, 0.0) + v


func _on_killed(e: Node, _k: Node) -> void:
	_add("death", GameState.world.map.world_to_cell(e.position), 1.0)
	_trails.erase(e.get_instance_id())


func _on_reached(e: Node) -> void:
	var id: int = e.get_instance_id()
	for c in _trails.get(id, {}):
		_add("breach", c, 1.0)
	_trails.erase(id)
