extends PanelContainer
## Legenda del livello di visualizzazione attivo (in alto a sinistra).

var _box: VBoxContainer
var layer := ""
var _networks: Array = []
var _timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 8
	offset_top = 122
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	visible = false
	EventBus.layer_changed.connect(func(l):
		layer = l
		visible = l != ""
		_refresh())
	EventBus.energy_updated.connect(func(info): _networks = info.get("networks", []))


func _process(delta: float) -> void:
	_timer -= delta
	if visible and _timer <= 0.0:
		_timer = 0.3
		_refresh()


func _line(t: String, c := Palette.WHITE) -> void:
	var l := UITheme.label(t, 14, c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(l)


func _refresh() -> void:
	UITheme.clear(_box)
	match layer:
		"network":
			_box.add_child(UITheme.title_label("RETE ELETTRICA", 10, Palette.POWER))
			if _networks.is_empty():
				_line("Nessuna rete. Costruisci un Generatore.", Palette.BAD)
			for net in _networks:
				var col := Palette.GOOD if net["ratio"] >= 0.999 else (Palette.ACCENT if net["ratio"] >= 0.6 else Palette.BAD)
				_line("Rete %d: prodotta %d / richiesta %d  →  cadenza %d%%" % [net["id"], int(round(net["produced"])),
					int(round(net["required"])), int(net["ratio"] * 100)], col)
			var off := 0
			for s in GameState.structures:
				if s.data.energy_use > 0.0 and not s.powered:
					off += 1
			if off > 0:
				_line("%d strutture NON collegate (segnate con una X)" % off, Palette.BAD)
			_line("Linee spesse: collegamenti · cerchi: raggio dei nodi · tratteggio: energia parziale", Palette.SOFT)
		"supply":
			_box.add_child(UITheme.title_label("RIFORNIMENTI", 10, Palette.SUPPLY))
			var any := false
			for d in GameState.structures:
				if d.data.is_depot():
					any = true
					var name: String = "Base" if d.data.category == StructureData.Category.BASE else "Deposito #%d" % d.uid
					var pct: float = d.stock / d.data.depot_capacity
					_line("%s: %d / %d" % [name, int(d.stock), int(d.data.depot_capacity)],
						Palette.GOOD if pct > 0.3 else (Palette.ACCENT if pct > 0.05 else Palette.BAD))
			if not any:
				_line("Nessun deposito.", Palette.BAD)
			var out := 0
			var empty := 0
			for s in GameState.structures:
				if s.data.uses_ammo():
					if not s.in_depot_range:
						out += 1
					elif s.ammo < s.data.ammo_per_shot:
						empty += 1
			if out > 0:
				_line("%d torri fuori dal raggio di un deposito (X)" % out, Palette.BAD)
			if empty > 0:
				_line("%d torri senza munizioni (tratteggio)" % empty, Palette.WARN)
			_line("Linea doppia: fabbrica → deposito · linea sottile: deposito → torre", Palette.SOFT)
		"heat_pass", "heat_death", "heat_breach":
			_box.add_child(UITheme.title_label("MAPPA DI CALORE", 10, Palette.WARN))
			var names := {"heat_pass": ["Passaggi", "dove i nemici passano più tempo", Palette.ACCENT],
				"heat_death": ["Uccisioni", "dove i nemici muoiono", Palette.BAD],
				"heat_breach": ["Sfondamenti", "il percorso dei nemici che hanno raggiunto la Base", Palette.AIR]}
			for k in ["heat_pass", "heat_death", "heat_breach"]:
				var cur: bool = k == layer
				_line(("▶ " if cur else "   ") + "%s: %s" % [names[k][0], names[k][1]], names[k][2] if cur else Palette.MID)
			_line("Premi H per passare alla vista successiva", Palette.SOFT)
	reset_size()
