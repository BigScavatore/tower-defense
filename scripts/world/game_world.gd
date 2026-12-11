class_name GameWorld
extends Node2D
## Il mondo di gioco: mappa, strutture e nemici. Crea e rimuove le entità.

@onready var map: GameMap = $Map
@onready var structures_root: Node2D = $Structures
@onready var enemies_root: Node2D = $Enemies

var base: Structure


func _ready() -> void:
	GameState.world = self
	map.setup()
	place_base()


func place_base() -> void:
	base = place_structure(GameState.defs[&"base"], GameState.balance.base_cell, false)


func base_center() -> Vector2:
	return base.center() if base else Vector2.ZERO


## Piazza una struttura. Con pay=true scala il costo (registrato come "costruzione").
func place_structure(d: StructureData, c: Vector2i, pay := true, uid := 0) -> Structure:
	var s := Structure.new()
	s.setup(d, c, uid if uid != 0 else GameState.new_uid())
	s.position = Vector2(c * GameMap.TILE)
	s.sector = map.sector_of(c)
	s.name = "%s_%d" % [d.id, s.uid]
	s.add_child(StructureView.new())
	structures_root.add_child(s)
	map.occupy(s, c, d.size)
	GameState.structures.append(s)
	if pay and d.cost > 0:
		GameState.spend(d.cost, &"costruzione", s.uid)
	EventBus.structure_built.emit(s)
	return s


func remove_structure(s: Structure) -> void:
	map.free_cells(s)
	GameState.structures.erase(s)
	EventBus.structure_removed.emit(s)
	s.queue_free()


func spawn_enemy(d: EnemyData, lane: Dictionary, hp_mult: float) -> Enemy:
	var e := Enemy.new()
	e.setup(d, lane, hp_mult * lane.get("hp_mult", 1.0), base_center())
	e.add_child(EnemyView.new())
	enemies_root.add_child(e)
	GameState.enemies.append(e)
	EventBus.enemy_spawned.emit(e)
	return e


func clear_enemies() -> void:
	for e in GameState.enemies:
		e.queue_free()
	GameState.enemies.clear()


func clear_structures() -> void:
	for s in GameState.structures.duplicate():
		map.free_cells(s)
		s.queue_free()
	GameState.structures.clear()
	base = null


func structure_by_uid(uid: int) -> Structure:
	for s in GameState.structures:
		if s.uid == uid:
			return s
	return null
