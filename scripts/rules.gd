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
