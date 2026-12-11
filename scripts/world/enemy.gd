class_name Enemy
extends Node2D
## Logica di un nemico: segue il percorso (o vola dritto verso la Base).

var data: EnemyData
var hp := 1.0
var max_hp := 1.0
## Taglia pagata all'uccisione (cresce con la vita, vedi WaveCurve).
var bounty := 0
var points := PackedVector2Array()
var target_base := Vector2.ZERO
var lane_sector: StringName
## Distanza percorsa: le torri mirano a chi è più avanti.
var progress := 0.0
var dead := false
var _seg := 0
var _slow_mult := 1.0
var _slow_time := 0.0


func setup(d: EnemyData, lane: Dictionary, hp_mult: float, base_pos: Vector2) -> void:
	data = d
	bounty = d.bounty
	max_hp = d.max_health * hp_mult
	hp = max_hp
	points = lane["points"]
	lane_sector = lane["sector"]
	target_base = base_pos
	position = points[0]


func is_flying() -> bool:
	return data.flying


func apply_slow(factor: float, duration: float) -> void:
	_slow_mult = minf(_slow_mult, 1.0 - factor)
	_slow_time = maxf(_slow_time, duration)


func is_slowed() -> bool:
	return _slow_time > 0.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	if _slow_time > 0.0:
		_slow_time -= delta
		if _slow_time <= 0.0:
			_slow_mult = 1.0
	var step := data.speed * GameMap.TILE * _slow_mult * delta
	progress += step
	if data.flying:
		position = position.move_toward(target_base, step)
		if position.distance_to(target_base) < 2.0:
			_reach_base()
		return
	while step > 0.0 and _seg < points.size() - 1:
		var next := points[_seg + 1]
		var d := position.distance_to(next)
		if d <= step:
			position = next
			step -= d
			_seg += 1
		else:
			position = position.move_toward(next, step)
			step = 0.0
	if _seg >= points.size() - 1:
		_reach_base()


func take_damage(amount: float, source: Node, ammo_type: int) -> void:
	if dead:
		return
	if ammo_type == StructureData.AmmoType.LIGHT:
		amount *= 1.0 - data.light_ammo_reduction
	var real := minf(amount, hp)
	hp -= amount
	EventBus.enemy_damaged.emit(self, source, real)
	if hp <= 0.0:
		dead = true
		GameState.enemies.erase(self)
		EventBus.enemy_killed.emit(self, source)
		queue_free()


func _reach_base() -> void:
	dead = true
	GameState.enemies.erase(self)
	EventBus.enemy_reached_base.emit(self)
	queue_free()
