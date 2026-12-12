class_name Structure
extends Node2D
## Logica di una struttura piazzata. La grafica è nel figlio StructureView.

const IDLE_ACTIVE := &"attiva"
const IDLE_NO_ENERGY := &"energia"
const IDLE_NO_AMMO := &"munizioni"
const IDLE_NO_TARGET := &"bersagli"
const IDLE_STOPPED := &"ferma"

var data: StructureData
var uid := 0
var cell := Vector2i.ZERO
var sector: StringName

# Stato aggiornato dai sistemi (Energia, Munizioni, Usura, Economia)
var health := 100.0
var ammo := 0.0
## Frazione di energia ricevuta (1 = piena). Impostata dal sistema Energia.
var energy_ratio := 1.0
## Collegata a una rete elettrica? Impostata dal sistema Energia.
var powered := true
## Ferma per bilancio in rosso. Impostata dal sistema Economia.
var shutdown := false
## Munizioni nel deposito (solo depositi e Base) e loro costo medio per unità.
var stock := 0.0
var stock_unit_cost := 0.0
## La torre è nel raggio di un deposito? Impostato dal sistema Munizioni.
var in_depot_range := true
## Deposito che rifornisce la torre (per i livelli di visualizzazione).
var supplier: Node = null
## Raffreddata ad acqua? Impostato dal sistema Ambiente (solo per chi consuma acqua).
var cooled := true
var cool_pond := Vector2i(-1, -1)
## Ultimo motivo di inattività (per le icone e il pannello).
var idle_reason: StringName = IDLE_ACTIVE

var _cooldown := 0.0


func setup(d: StructureData, c: Vector2i, id: int) -> void:
	data = d
	cell = c
	uid = id
	health = d.max_health
	ammo = d.ammo_capacity


func center() -> Vector2:
	return position + Vector2(data.size * GameMap.TILE) * 0.5


func health_pct() -> float:
	return health / maxf(data.max_health, 0.001)


## Efficienza dovuta all'usura: piena sopra la soglia, poi cala fino a 0.
func wear_efficiency() -> float:
	var thr := GameState.balance.wear_threshold
	var p := health_pct()
	if p <= 0.0:
		return 0.0
	return 1.0 if p >= thr else p / thr


## Rendimento ridotto se manca l'acqua di raffreddamento.
func cooling_factor() -> float:
	if data.water_use > 0.0 and GameState.is_unlocked(&"environment") and not cooled:
		return GameState.balance.overheat_efficiency
	return 1.0


## Rendimento complessivo: usura x raffreddamento.
func efficiency() -> float:
	return wear_efficiency() * cooling_factor()


func is_working() -> bool:
	return not shutdown and health > 0.0


func range_px() -> float:
	return data.fire_range * GameMap.TILE


func _physics_process(delta: float) -> void:
	if not data.is_tower() or GameState.phase != GameState.Phase.WAVE:
		return
	var reason := _block_reason()
	if reason == IDLE_ACTIVE:
		var mult := energy_ratio * efficiency()
		_cooldown = maxf(_cooldown - delta * mult, 0.0)
		var target := _find_target()
		if target == null:
			reason = IDLE_NO_TARGET
		elif _cooldown <= 0.0:
			_fire(target)
			_cooldown += 1.0 / maxf(data.fire_rate, 0.01)
	idle_reason = reason
	Stats.add_time(uid, reason, delta)


func _block_reason() -> StringName:
	if not is_working():
		return IDLE_STOPPED
	if data.energy_use > 0.0 and (not powered or energy_ratio <= 0.01):
		return IDLE_NO_ENERGY
	if data.uses_ammo() and ammo < data.ammo_per_shot:
		return IDLE_NO_AMMO
	return IDLE_ACTIVE


func _can_hit(e: Node) -> bool:
	return data.targets_air if e.is_flying() else data.targets_ground


func _find_target() -> Node:
	var best: Node = null
	var best_progress := -1.0
	var r2 := range_px() * range_px()
	var c := center()
	for e in GameState.enemies:
		if e.dead or not _can_hit(e):
			continue
		if c.distance_squared_to(e.position) <= r2 and e.progress > best_progress:
			best = e
			best_progress = e.progress
	return best


func _fire(target: Node) -> void:
	if data.uses_ammo():
		ammo -= data.ammo_per_shot
		Stats.add_ammo(uid, data.ammo_per_shot)
	var c := center()
	if data.slow_factor > 0.0:
		# Rallentatore: impulso su tutti i nemici a terra nel raggio, nessun danno.
		for e in GameState.enemies:
			if not e.dead and _can_hit(e) and c.distance_to(e.position) <= range_px():
				e.apply_slow(data.slow_factor, data.slow_duration)
		EventBus.fx_shot.emit(c, c, &"pulse")
	elif data.splash_radius > 0.0:
		var tp: Vector2 = target.position
		var r := data.splash_radius * GameMap.TILE
		for e in GameState.enemies.duplicate():
			if not e.dead and _can_hit(e) and tp.distance_to(e.position) <= r:
				e.take_damage(data.damage, self, data.ammo_type)
		EventBus.fx_shot.emit(c, tp, &"shell")
	else:
		var tp: Vector2 = target.position
		target.take_damage(data.damage, self, data.ammo_type)
		EventBus.fx_shot.emit(c, tp, &"beam" if data.ammo_type == StructureData.AmmoType.NONE else &"bullet")
	EventBus.tower_fired.emit(self, target.position)
