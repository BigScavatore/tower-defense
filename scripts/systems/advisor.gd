class_name Advisor
## Analisi automatica: elenco di problemi con l'azione suggerita (scheda Problemi).
## Usa l'ultima ondata chiusa, oppure i dati totali se non c'è ancora storico.

const IDLE_LIMIT := 0.4


static func label(s: Structure) -> String:
	return "%s #%d" % [s.data.display_name, s.uid]


## [{text, action, severity (0 info, 1 avviso, 2 grave), structure}]
static func problems(networks: Array) -> Array:
	var out: Array = []
	if GameState.money < 0.0:
		out.append({"text": "Soldi in rosso (%d): dopo %d ondate in rosso alcune strutture si fermano." % [int(GameState.money), GameState.balance.red_waves_for_shutdown],
			"action": "Demolisci le strutture con il costo per uccisione peggiore o costruisci Trivelle.", "severity": 2, "structure": null})
	for s in GameState.structures:
		if s.data.category == StructureData.Category.BASE:
			continue
		var name := label(s)
		if s.health <= 0.0:
			out.append({"text": "%s ferma: usura al 0%%." % name, "action": "Ripara (−%d) o demolisci." % Rules.repair_cost(s), "severity": 2, "structure": s})
		elif GameState.is_unlocked(&"wear") and s.health_pct() < GameState.balance.wear_threshold:
			out.append({"text": "%s usurata al %d%%: efficienza ridotta." % [name, int(s.health_pct() * 100)],
				"action": "Ripara (−%d)." % Rules.repair_cost(s), "severity": 1, "structure": s})
		if s.data.is_tower():
			var lw := Stats.last_wave(s.uid)
			var t: Dictionary = lw["time"] if not lw.is_empty() else Stats.record(s.uid)["time"]
			var idle: Array = Stats.idle_from_time(t)
			if idle[0] >= IDLE_LIMIT and idle[1] != &"":
				var pct := int(idle[0] * 100)
				match idle[1]:
					&"munizioni":
						if not s.in_depot_range:
							out.append({"text": "%s inattivo il %d%% del tempo: niente munizioni (fuori dal raggio di un hangar)." % [name, pct],
								"action": "Costruisci un Hangar entro 4 caselle.", "severity": 2, "structure": s})
						else:
							out.append({"text": "%s inattivo il %d%% del tempo: niente munizioni (hangar vuoto)." % [name, pct],
								"action": "Aggiungi una Fonderia vicino all'hangar.", "severity": 2, "structure": s})
					&"energia":
						if not s.powered:
							out.append({"text": "%s inattivo il %d%% del tempo: niente energia (non collegato)." % [name, pct],
								"action": "Costruisci un Ripetitore o un Reattore vicino.", "severity": 2, "structure": s})
						else:
							out.append({"text": "%s inattivo il %d%% del tempo: energia insufficiente." % [name, pct],
								"action": "Aggiungi un Reattore alla sua rete.", "severity": 1, "structure": s})
					&"bersagli":
						out.append({"text": "%s inattivo il %d%% del tempo: niente bersagli nel raggio." % [name, pct],
							"action": "Spostalo più vicino al percorso (Demolisci e ricostruisci).", "severity": 0, "structure": s})
					&"ferma":
						out.append({"text": "%s fermo il %d%% del tempo." % [name, pct],
							"action": "Ripara o rimetti in positivo il bilancio.", "severity": 1, "structure": s})
		if s.cooling_factor() < 1.0:
			out.append({"text": "%s surriscaldato: nessun ghiaccio entro %s caselle." % [name, StructureInfo._n(GameState.balance.cooling_radius)],
				"action": "Spostalo vicino a una lastra di ghiaccio, o lascia riposare il ghiaccio (la riserva lo riforma).", "severity": 2, "structure": s})
		if GameState.is_unlocked(&"energy") and s.data.energy_use > 0.0 and s.is_working() and not s.powered and not s.data.is_tower():
			out.append({"text": "%s non collegata alla rete elettrica." % name, "action": "Costruisci un Ripetitore vicino.", "severity": 2, "structure": s})
		if GameState.is_unlocked(&"ammo") and s.data.is_factory():
			var n := 0
			for d in Logistics.depots():
				if d.data.category != StructureData.Category.BASE and s.center().distance_to(d.center()) <= s.data.factory_radius * GameMap.TILE:
					n += 1
			if n == 0:
				out.append({"text": "%s non ha hangar nel raggio: non produce." % name, "action": "Costruisci un Hangar entro %s caselle." % StructureInfo._n(s.data.factory_radius), "severity": 2, "structure": s})
		if GameState.is_unlocked(&"ammo") and s.data.is_depot() and s.stock < 1.0 and GameState.wave > 1:
			out.append({"text": "%s vuoto." % name, "action": "Avvicina una Fonderia o aggiungine una.", "severity": 1, "structure": s})
	if GameState.is_unlocked(&"energy"):
		for net in networks:
			if net["ratio"] < 0.999 and not net["consumers"].is_empty():
				out.append({"text": "Rete %d al %d%%: tutte le sue navi sparano più lentamente." % [net["id"], int(net["ratio"] * 100)],
					"action": "Aggiungi un Reattore (manca %d energia)." % int(ceil(net["required"] - net["produced"])),
					"severity": 1, "structure": net["consumers"][0]})
	if GameState.is_unlocked(&"environment"):
		for sec in GameState.world.map.open_sectors:
			var e: Dictionary = GameState.env.get(sec, {})
			if e.is_empty():
				continue
			var nm: String = GameState.world.map.sectors[sec].display_name
			if e["aquifer"] < 40.0:
				out.append({"text": "Riserva di ghiaccio di %s al %d%%: il ghiaccio si riforma piano." % [nm, int(e["aquifer"])],
					"action": "Consuma meno ghiaccio su questo asteroide e non spianare altre lastre.", "severity": 1, "structure": null})
			var b := GameState.balance
			if e["pollution"] >= b.polluted_threshold * 0.7:
				out.append({"text": "Detriti attorno a %s: %d (micrometeoriti a %d, corazze dei demoni a %d, effetto Kessler a %d)." % [nm, int(e["pollution"]),
					int(b.polluted_threshold), int(b.mutation_threshold), int(b.kessler_threshold)],
					"action": "Una Fregata laser ripulisce l'orbita; meno Trivelle, Fonderie e Cannoniere.", "severity": 1, "structure": null})
			if e.get("stability", 100.0) < b.tremor_threshold + 10.0:
				out.append({"text": "Stabilità di %s al %d%% (scosse sotto %d, fratture sotto %d)." % [nm, int(e.get("stability", 100.0)),
					int(b.tremor_threshold), int(b.fracture_threshold)],
					"action": "Ferma o demolisci qualche Trivella: l'asteroide si assesta da solo.", "severity": 2 if e.get("stability", 100.0) < b.tremor_threshold else 1, "structure": null})
	out.sort_custom(func(a, b): return a["severity"] > b["severity"])
	return out
