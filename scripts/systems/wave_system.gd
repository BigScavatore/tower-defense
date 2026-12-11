extends Node
## Sistema Ondate: genera le ondate dalla curva di difficoltà e fa entrare i nemici.

@export var curve: WaveCurve

var _queue: Array = []
var _timer := 0.0
var _interval := 1.0
var _active := false


func _ready() -> void:
	EventBus.wave_started.connect(_on_wave_started)
	EventBus.prep_started.connect(func(_w): emit_preview())
	EventBus.sector_opened.connect(func(_id): emit_preview())


func is_event_wave(n: int) -> bool:
	return curve.event_every > 0 and n % curve.event_every == 0


## Elenco deterministico dei nemici dell'ondata n: [{enemy, lane, hp_mult}].
func build_wave(n: int) -> Array:
	var lanes: Array = GameState.world.map.active_lanes()
	if lanes.is_empty():
		return []
	var count := curve.base_count + curve.count_per_wave * (n - 1)
	count *= pow(curve.count_growth, n - 1)
	var hp_mult := 1.0 + curve.hp_growth_per_wave * (n - 1)
	if is_event_wave(n):
		count *= curve.event_count_mult
		hp_mult *= curve.event_hp_mult
	var total := int(round(count))
	# pesi dei tipi disponibili
	var types: Array = []
	var weights: Array = []
	var wsum := 0.0
	for i in curve.enemies.size():
		var start := curve.enemy_start_wave[i]
		if n < start:
			continue
		var w := curve.enemy_weight[i] + curve.enemy_weight_growth[i] * (n - start)
		types.append(curve.enemies[i])
		weights.append(w)
		wsum += w
	# ripartizione con resti maggiori
	var counts: Array = []
	var assigned := 0
	var rema: Array = []
	for i in types.size():
		var exact: float = total * weights[i] / wsum
		counts.append(int(exact))
		assigned += int(exact)
		rema.append([exact - int(exact), i])
	rema.sort_custom(func(a, b): return a[0] > b[0])
	for k in total - assigned:
		counts[rema[k % rema.size()][1]] += 1
	var list: Array = []
	for i in types.size():
		for k in counts[i]:
			list.append(types[i])
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7919
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = list[i]
		list[i] = list[j]
		list[j] = tmp
	var out: Array = []
	for i in list.size():
		var lane: Dictionary = lanes[i % lanes.size()]
		var mut := Rules.mutation_bonus(lane["sector"])
		var total_hp: float = hp_mult * (1.0 + mut) * lane.get("hp_mult", 1.0)
		out.append({"enemy": list[i], "lane": lane, "hp_mult": hp_mult * (1.0 + mut),
			"bounty": int(round(list[i].bounty * (1.0 + curve.bounty_hp_scaling * (total_hp - 1.0))))})
	return out


func spawn_interval(n: int) -> float:
	return maxf(curve.spawn_interval_min, curve.spawn_interval * pow(curve.spawn_interval_decay, n - 1))


## Informazioni sulla prossima ondata, per interfaccia ed economia.
func emit_preview() -> void:
	var n := GameState.wave
	var list := build_wave(n)
	var by_type := {}
	var bounty := 0
	for x in list:
		var d: EnemyData = x["enemy"]
		by_type[d.display_name] = by_type.get(d.display_name, 0) + 1
		bounty += x["bounty"]
	EventBus.wave_preview_ready.emit({
		"wave": n, "count": list.size(), "by_type": by_type, "bounty": bounty,
		"event": is_event_wave(n),
	})


func _on_wave_started(n: int) -> void:
	_queue = build_wave(n)
	_interval = spawn_interval(n)
	_timer = 0.0
	_active = true


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	while _timer <= 0.0 and not _queue.is_empty():
		var x: Dictionary = _queue.pop_front()
		var e: Node = GameState.world.spawn_enemy(x["enemy"], x["lane"], x["hp_mult"])
		e.bounty = x["bounty"]
		_timer += _interval
	if _queue.is_empty() and GameState.enemies.is_empty():
		_active = false
		EventBus.wave_cleared.emit()


func is_spawning() -> bool:
	return _active


func remaining() -> int:
	return _queue.size()
