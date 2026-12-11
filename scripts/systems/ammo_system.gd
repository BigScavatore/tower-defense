extends Node
## Sistema Munizioni. Ogni secondo (durante l'ondata):
## 1. le fabbriche producono munizioni (pagandole) e riempiono i depositi entro il loro raggio;
## 2. ogni torre entro il raggio di un deposito viene rifornita fino alla sua scorta interna;
##    il trasporto costa in proporzione alla distanza torre-deposito.

var _t := 0.0


func _ready() -> void:
	EventBus.structure_built.connect(_on_built)
	EventBus.flag_unlocked.connect(func(_f): update_ranges())
	EventBus.prep_started.connect(func(_w): update_ranges())


func _on_built(s: Node) -> void:
	# Una torre nuova arriva con la scorta piena; un deposito nuovo arriva vuoto.
	s.ammo = s.data.ammo_capacity
	if s.data.category == StructureData.Category.BASE:
		s.stock = s.data.depot_capacity
		s.stock_unit_cost = s.data.factory_cost_per_unit
	update_ranges()


func _physics_process(delta: float) -> void:
	if not GameState.is_unlocked(&"ammo"):
		# Ondate iniziali: munizioni infinite e nascoste.
		for s in GameState.structures:
			s.ammo = s.data.ammo_capacity
			s.in_depot_range = true
		return
	if GameState.phase != GameState.Phase.WAVE:
		return
	_t -= delta
	if _t <= 0.0:
		_t += GameState.balance.refill_interval
		tick(GameState.balance.refill_interval)


func update_ranges() -> void:
	for s in GameState.structures:
		if s.data.uses_ammo():
			var r := Logistics.nearest_depot(s.center())
			s.in_depot_range = r["in_range"] or not GameState.is_unlocked(&"ammo")
			s.supplier = r["depot"] if r["in_range"] else null


func tick(interval: float) -> void:
	var depots := Logistics.depots()
	# 1. produzione
	for f in GameState.structures:
		if not f.data.is_factory() or not f.is_working():
			continue
		var eff: float = f.wear_efficiency() * (f.energy_ratio if f.data.energy_use > 0.0 else 1.0)
		if f.data.energy_use > 0.0 and not f.powered:
			eff = 0.0
		var amount: float = f.data.factory_rate * interval * eff
		if amount <= 0.0:
			continue
		var targets: Array = []
		for d in depots:
			if d == f or f.center().distance_to(d.center()) <= f.data.factory_radius * GameMap.TILE + 0.01:
				if d.stock < d.data.depot_capacity:
					targets.append(d)
		targets.sort_custom(func(a, b): return a.stock / a.data.depot_capacity < b.stock / b.data.depot_capacity)
		var produced := 0.0
		for d in targets:
			var put := minf(amount - produced, d.data.depot_capacity - d.stock)
			if put <= 0.0:
				continue
			var unit: float = f.data.factory_cost_per_unit
			d.stock_unit_cost = (d.stock * d.stock_unit_cost + put * unit) / maxf(d.stock + put, 0.001)
			d.stock += put
			produced += put
		if produced > 0.0:
			GameState.spend(produced * f.data.factory_cost_per_unit, &"munizioni", f.uid)
	# 2. rifornimento delle torri: prima le più scariche
	var cost_per_tile := GameState.balance.transport_cost_per_tile
	var towers: Array = GameState.structures.filter(func(s): return s.data.uses_ammo())
	towers.sort_custom(func(a, b): return a.ammo / a.data.ammo_capacity < b.ammo / b.data.ammo_capacity)
	for s in towers:
		var r := Logistics.nearest_depot(s.center())
		s.in_depot_range = r["in_range"]
		s.supplier = r["depot"] if r["in_range"] else null
		if not r["in_range"] or not s.is_working():
			continue
		var need: float = s.data.ammo_capacity - s.ammo
		var d: Structure = r["depot"]
		var take := minf(need, d.stock)
		if take < 0.5:
			continue
		d.stock -= take
		s.ammo += take
		Stats.add_ammo_money(s.uid, take * d.stock_unit_cost)
		var transport: float = take * r["dist_tiles"] * cost_per_tile
		if transport > 0.0:
			GameState.spend(transport, &"trasporto", s.uid)
