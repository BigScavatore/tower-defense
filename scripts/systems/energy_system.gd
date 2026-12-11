extends Node
## Sistema Energia. La rete è un grafo: generatori, tralicci e Base sono nodi collegati se
## entro raggio. Ogni rete divide la sua produzione tra i consumatori collegati: se la domanda
## supera l'offerta tutte le torri della rete perdono cadenza in proporzione.
## Ogni traliccio attraversato fa perdere una frazione di energia (pylon_loss).

const TICK := 0.25

var networks: Array = []
var _t := 0.0


func _ready() -> void:
	EventBus.structure_built.connect(func(_s): _t = 0.0)
	EventBus.structure_removed.connect(func(_s): call_deferred("recompute"))
	EventBus.flag_unlocked.connect(func(_f): recompute())
	EventBus.prep_started.connect(func(_w): recompute())


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = TICK
		recompute()
	if GameState.phase == GameState.Phase.WAVE and GameState.is_unlocked(&"energy"):
		for s in GameState.structures:
			if s.data.energy_use > 0.0 and s.powered and s.is_working():
				Stats.add_energy(s.uid, s.data.energy_use * s.energy_ratio * delta)


func recompute() -> void:
	var consumers: Array = GameState.structures.filter(func(s): return s.data.energy_use > 0.0)
	if not GameState.is_unlocked(&"energy"):
		# Ondate iniziali: energia infinita e nascosta.
		for s in consumers:
			s.powered = true
			s.energy_ratio = 1.0
		networks = []
		EventBus.energy_updated.emit({"produced": 0.0, "required": 0.0, "networks": []})
		return
	var nodes: Array = Logistics.power_nodes()
	var n := nodes.size()
	# componenti connesse
	var comp := []
	comp.resize(n)
	comp.fill(-1)
	var ncomp := 0
	for i in n:
		if comp[i] != -1:
			continue
		var stack := [i]
		comp[i] = ncomp
		while not stack.is_empty():
			var a: int = stack.pop_back()
			for b in n:
				if comp[b] == -1 and Logistics.nodes_linked(nodes[a].center(), nodes[a].data.link_radius, nodes[b]):
					comp[b] = ncomp
					stack.append(b)
		ncomp += 1
	# tralicci attraversati dal generatore più vicino (rilassamento semplice, grafi piccoli)
	var hops := []
	hops.resize(n)
	for i in n:
		hops[i] = 0 if nodes[i].data.energy_output > 0.0 else 9999
	var changed := true
	while changed:
		changed = false
		for a in n:
			if hops[a] >= 9999:
				continue
			for b in n:
				if b == a or comp[b] != comp[a] or nodes[b].data.energy_output > 0.0:
					continue
				if hops[a] + 1 < hops[b] and Logistics.nodes_linked(nodes[a].center(), nodes[a].data.link_radius, nodes[b]):
					hops[b] = hops[a] + 1
					changed = true
	networks = []
	for c in ncomp:
		networks.append({"id": c + 1, "nodes": [], "consumers": [], "edges": [],
			"produced": 0.0, "required": 0.0, "demand": 0.0, "ratio": 1.0})
	for i in n:
		var net: Dictionary = networks[comp[i]]
		net["nodes"].append(nodes[i])
		net["produced"] += nodes[i].data.energy_output * nodes[i].wear_efficiency()
		for j in range(i + 1, n):
			if comp[j] == comp[i] and Logistics.nodes_linked(nodes[i].center(), nodes[i].data.link_radius, nodes[j]):
				net["edges"].append([nodes[i].center(), nodes[j].center()])
	# collegamento dei consumatori al nodo con meno tralicci in mezzo
	var total_required := 0.0
	var loss := GameState.balance.pylon_loss
	for s in consumers:
		if not s.is_working():
			s.powered = false
			s.energy_ratio = 0.0
			continue
		total_required += s.data.energy_use
		var best := -1
		var best_h := 99999
		for i in n:
			if Logistics.node_serves(nodes[i], s.center()) and hops[i] < best_h:
				best = i
				best_h = hops[i]
		if best == -1 or best_h >= 9999:
			s.powered = false
			s.energy_ratio = 0.0
			s.set_meta("power_node", null)
			continue
		var net: Dictionary = networks[comp[best]]
		var factor := pow(1.0 - loss, best_h)
		net["consumers"].append(s)
		net["demand"] += s.data.energy_use
		net["required"] += s.data.energy_use / maxf(factor, 0.01)
		s.powered = true
		s.set_meta("power_node", nodes[best])
		s.set_meta("power_hops", best_h)
	var unpowered := 0
	for s in consumers:
		if s.is_working() and not s.powered:
			unpowered += 1
	var total_produced := 0.0
	for net in networks:
		total_produced += net["produced"]
		net["ratio"] = 1.0 if net["required"] <= 0.0 else clampf(net["produced"] / net["required"], 0.0, 1.0)
		for s in net["consumers"]:
			s.energy_ratio = net["ratio"]
	EventBus.energy_updated.emit({"produced": total_produced, "required": total_required, "networks": networks, "unpowered": unpowered})
