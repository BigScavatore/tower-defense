class_name StructureInfo
## Testi descrittivi delle strutture (suggerimenti e pannelli), mostrando solo ciò che è sbloccato.

const IDLE_NAMES := {
	&"attiva": "attiva",
	&"energia": "niente energia",
	&"munizioni": "niente munizioni",
	&"bersagli": "niente bersagli",
	&"ferma": "ferma",
}


static func describe(d: StructureData) -> String:
	var lines: Array = [d.display_name, d.description, ""]
	lines.append("Costo: %d" % d.cost)
	if GameState.is_unlocked(&"wear") and d.upkeep > 0:
		lines.append("Manutenzione: %d / ondata" % d.upkeep)
	if GameState.is_unlocked(&"energy"):
		if d.energy_use > 0:
			lines.append("Consumo energia: %s" % _n(d.energy_use))
		if d.energy_output > 0:
			lines.append("Produce energia: %s" % _n(d.energy_output))
		if d.link_radius > 0:
			lines.append("Raggio di collegamento: %s caselle" % _n(d.link_radius))
	if GameState.is_unlocked(&"ammo"):
		if d.uses_ammo():
			lines.append("Munizioni %s: %s per colpo (scorta %d)" % [
				"leggere" if d.ammo_type == StructureData.AmmoType.LIGHT else "pesanti", _n(d.ammo_per_shot), int(d.ammo_capacity)])
		if d.is_depot():
			lines.append("Deposito: %d munizioni, raggio %s" % [int(d.depot_capacity), _n(d.depot_radius)])
		if d.is_factory():
			lines.append("Produce %s munizioni/s (costo %s l'una), raggio %s" % [_n(d.factory_rate), _n(d.factory_cost_per_unit), _n(d.factory_radius)])
	if d.income_per_wave > 0:
		lines.append("Reddito: %d / ondata (solo su giacimento)" % d.income_per_wave)
	if d.is_tower():
		lines.append("Raggio: %s   Cadenza: %s/s" % [_n(d.fire_range), _n(d.fire_rate)])
		if d.damage > 0:
			lines.append("Danno: %s%s" % [_n(d.damage), "  (ad area)" if d.splash_radius > 0 else ""])
		if d.slow_factor > 0:
			lines.append("Rallenta del %d%% per %ss" % [int(d.slow_factor * 100), _n(d.slow_duration)])
		lines.append("Bersagli: " + ("solo volanti" if d.targets_air and not d.targets_ground else ("a terra" if not d.targets_air else "tutti")))
	return "\n".join(lines)


static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v


## % di tempo inattivo e motivo principale, dal registro.
static func idle_summary(rec: Dictionary) -> Array:
	var t: Dictionary = rec.get("time", {})
	var total := 0.0
	for k in t:
		total += t[k]
	if total <= 0.0:
		return [0.0, ""]
	var idle := 0.0
	var worst := ""
	var worst_v := 0.0
	for k in t:
		if k == &"attiva":
			continue
		idle += t[k]
		if t[k] > worst_v:
			worst_v = t[k]
			worst = IDLE_NAMES.get(k, String(k))
	return [idle / total, worst]
