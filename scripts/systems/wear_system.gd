extends Node
## Sistema Usura. Ogni colpo sparato e ogni danno ricevuto (nemici a terra che passano accanto)
## riduce lo stato della struttura. Sotto la soglia l'efficienza cala, a 0 si ferma.
## Gestisce anche la riparazione (costo proporzionale all'usura).

const TICK := 0.25
var _t := 0.0


func _ready() -> void:
	EventBus.tower_fired.connect(_on_fired)
	EventBus.request_repair.connect(repair)


func _on_fired(s: Node, _target_pos: Vector2) -> void:
	if GameState.is_unlocked(&"wear"):
		damage(s, s.data.wear_per_shot)


func damage(s: Structure, amount: float) -> void:
	if s.data.category == StructureData.Category.BASE or amount <= 0.0:
		return
	s.health = maxf(s.health - amount, 0.0)


func _physics_process(delta: float) -> void:
	if not GameState.is_unlocked(&"wear") or GameState.phase != GameState.Phase.WAVE:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t += TICK
	var r := (GameState.balance.contact_radius + 0.5) * GameMap.TILE
	for e in GameState.enemies:
		if e.dead or e.is_flying() or e.data.structure_dps <= 0.0:
			continue
		for s in GameState.structures:
			if s.data.category != StructureData.Category.BASE and s.center().distance_to(e.position) <= r:
				damage(s, e.data.structure_dps * TICK)


func repair(s: Node) -> void:
	if s == null or not is_instance_valid(s):
		return
	var cost := Rules.repair_cost(s)
	if cost <= 0 or not GameState.can_afford(cost):
		return
	GameState.spend(cost, &"riparazioni", s.uid)
	s.health = s.data.max_health
