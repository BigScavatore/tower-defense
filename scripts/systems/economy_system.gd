extends Node
## Sistema Economia.
## Entrate: taglie per uccisione, reddito delle miniere a fine ondata.
## Uscite: manutenzione a fine ondata (le munizioni e il trasporto li paga il sistema Munizioni,
## le riparazioni il sistema Usura). Se i soldi restano in rosso per N ondate consecutive,
## all'inizio dell'ondata successiva una parte delle strutture si ferma a caso.

var _bounty_preview := 0


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.wave_ended.connect(_on_wave_ended)
	EventBus.wave_started.connect(_on_wave_started)
	EventBus.prep_started.connect(func(_w): _clear_shutdown())
	EventBus.wave_preview_ready.connect(func(i):
		_bounty_preview = i["bounty"]
		update_forecast())
	EventBus.structure_built.connect(func(_s): update_forecast())
	EventBus.structure_removed.connect(func(_s): call_deferred("update_forecast"))


func _on_enemy_killed(enemy: Node, _killer: Node) -> void:
	GameState.add_money(enemy.data.bounty, &"taglie")


func mine_income(s: Structure) -> float:
	if s.data.income_per_wave <= 0 or not s.is_working():
		return 0.0
	return round(s.data.income_per_wave * s.wear_efficiency())


func upkeep_total() -> float:
	if not GameState.is_unlocked(&"wear"):
		return 0.0
	var t := 0.0
	for s in GameState.structures:
		t += s.data.upkeep
	return t


func _on_wave_ended(_w: int) -> void:
	for s in GameState.structures.duplicate():
		var inc := mine_income(s)
		if inc > 0.0:
			GameState.add_money(inc, &"miniere", s.uid)
	if GameState.is_unlocked(&"wear"):
		for s in GameState.structures.duplicate():
			if s.data.upkeep > 0:
				GameState.spend(s.data.upkeep, &"manutenzione", s.uid)
	GameState.red_streak = GameState.red_streak + 1 if GameState.money < 0.0 else 0


func _on_wave_started(_w: int) -> void:
	var need := GameState.balance.red_waves_for_shutdown
	if GameState.red_streak < need or GameState.money >= 0.0:
		return
	var pool: Array = GameState.structures.filter(func(s): return s.data.category != StructureData.Category.BASE)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.wave * 31 + pool.size()
	var count := int(ceil(pool.size() * GameState.balance.shutdown_fraction))
	for i in count:
		if pool.is_empty():
			break
		var s: Structure = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		s.shutdown = true
	EventBus.shutdown_applied.emit(count)


func _clear_shutdown() -> void:
	for s in GameState.structures:
		s.shutdown = false
	update_forecast()


## Saldo previsto: taglie della prossima ondata + miniere − manutenzione − munizioni e
## trasporto (stimati dall'ultima ondata).
func forecast() -> float:
	var f := float(_bounty_preview)
	for s in GameState.structures:
		f += mine_income(s)
	f -= upkeep_total()
	f += Stats.last_ledger.get(&"munizioni", 0.0) + Stats.last_ledger.get(&"trasporto", 0.0)
	return f


func update_forecast() -> void:
	EventBus.forecast_updated.emit(forecast())
