extends PanelContainer
## Legenda del livello di visualizzazione attivo (in alto a sinistra).

var _box: VBoxContainer
var layer := ""
var _networks: Array = []
var _timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 8
	offset_top = 54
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
			_box.add_child(UITheme.title_label("RETE ELETTRICA", 10, Palette.ORE))
			if _networks.is_empty():
				_line("Nessuna rete. Costruisci un Generatore.", Palette.RED)
			for net in _networks:
				var col := Palette.GREEN if net["ratio"] >= 0.999 else (Palette.YELLOW if net["ratio"] >= 0.6 else Palette.RED)
				_line("Rete %d: prodotta %d / richiesta %d  →  cadenza %d%%" % [net["id"], int(round(net["produced"])),
					int(round(net["required"])), int(net["ratio"] * 100)], col)
			var off := 0
			for s in GameState.structures:
				if s.data.energy_use > 0.0 and not s.powered:
					off += 1
			if off > 0:
				_line("%d strutture NON collegate (riquadro rosso)" % off, Palette.RED)
			_line("Linee azzurre: collegamenti · cerchi: raggio dei nodi", Palette.FOG)
	reset_size()
