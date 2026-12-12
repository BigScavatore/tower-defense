class_name Logistics
## Domande geometriche su rete elettrica e rifornimenti, condivise tra sistemi e anteprima.
## Funzioni pure: leggono le strutture, non modificano nulla.


static func power_nodes() -> Array:
	return GameState.structures.filter(func(s): return s.data.is_power_node() and s.is_working())


## Due nodi sono collegati se la distanza è entro il raggio maggiore dei due.
static func nodes_linked(a_pos: Vector2, a_radius: float, b: Structure) -> bool:
	var r := maxf(a_radius, b.data.link_radius) * GameMap.TILE
	return a_pos.distance_to(b.center()) <= r + 0.01


## Un consumatore è servito da un nodo se è entro il raggio di collegamento del nodo.
static func node_serves(node: Structure, pos: Vector2) -> bool:
	return pos.distance_to(node.center()) <= node.data.link_radius * GameMap.TILE + 0.01


## Nodo più vicino per un consumatore in pos: {node, in_range}. node null se non ci sono nodi.
static func nearest_power_node(pos: Vector2) -> Dictionary:
	var best: Structure = null
	var best_d := INF
	var best_in := false
	for n in power_nodes():
		var inr: bool = node_serves(n, pos)
		var d: float = pos.distance_to(n.center())
		# preferisci i nodi che servono la posizione, poi il più vicino
		if (inr and not best_in) or (inr == best_in and d < best_d):
			best = n
			best_d = d
			best_in = inr
	return {"node": best, "in_range": best_in}


static func depots() -> Array:
	return GameState.structures.filter(func(s): return s.data.is_depot() and s.is_working())


## Deposito che può rifornire una torre in pos: {depot, in_range, dist_tiles}.
static func nearest_depot(pos: Vector2) -> Dictionary:
	var best: Structure = null
	var best_d := INF
	var best_in := false
	for d in depots():
		var dist: float = pos.distance_to(d.center())
		var inr: bool = dist <= d.data.depot_radius * GameMap.TILE + 0.01
		if (inr and not best_in) or (inr == best_in and dist < best_d):
			best = d
			best_d = dist
			best_in = inr
	return {"depot": best, "in_range": best_in, "dist_tiles": best_d / GameMap.TILE}
