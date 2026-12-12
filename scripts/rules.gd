class_name Rules
## Regole di gioco calcolate dai dati di bilanciamento (nessun valore scritto qui).


## Rimborso alla demolizione: una frazione del valore residuo (costo x stato).
static func refund(s: Structure) -> int:
	return int(round(s.data.cost * s.health_pct() * GameState.balance.demolish_refund))


## Costo per riparare completamente: proporzionale alla parte usurata.
static func repair_cost(s: Structure) -> int:
	return int(ceil(s.data.cost * (1.0 - s.health_pct()) * GameState.balance.repair_cost_factor))


static func fmt_money(v: float) -> String:
	return ("+%d" % int(round(v))) if v > 0 else ("%d" % int(round(v)))


## Vita in più dei demoni che entrano da un settore molto inquinato (mutazioni).
static func mutation_bonus(sector: StringName) -> float:
	var e: Dictionary = GameState.env.get(sector, {})
	var b := GameState.balance
	return maxf(e.get("pollution", 0.0) - b.mutation_threshold, 0.0) * b.mutation_hp_per_point


## La pozza ha ancora acqua utilizzabile?
static func pond_usable(cell: Vector2i, need := 1.0) -> bool:
	var p: Dictionary = GameState.ponds.get(cell, {})
	return not p.is_empty() and not p["filled"] and p["volume"] >= need
