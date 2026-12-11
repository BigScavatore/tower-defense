extends Node2D
## Livelli di visualizzazione, uno alla volta: rete elettrica, rifornimenti, mappa di calore.
## Solo disegno: i dati arrivano dai sistemi tramite EventBus.

var layer := ""
var _networks: Array = []


func _ready() -> void:
	EventBus.layer_changed.connect(func(l): layer = l)
	EventBus.energy_updated.connect(func(info): _networks = info.get("networks", []))


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	match layer:
		"network": _draw_network()


func _draw_network() -> void:
	draw_rect(Rect2(-4000, -4000, 8000, 8000), Color(Palette.INK, 0.35))
	for net in _networks:
		var col := _ratio_color(net["ratio"])
		for n in net["nodes"]:
			if is_instance_valid(n):
				draw_arc(n.center(), n.data.link_radius * GameMap.TILE, 0, TAU, 48, Color(Palette.ORE, 0.35), 1.0)
		for e in net["edges"]:
			draw_line(e[0], e[1], Color(Palette.ORE, 0.95), 2.0)
		for s in net["consumers"]:
			if not is_instance_valid(s):
				continue
			var node = s.get_meta("power_node", null)
			if node and is_instance_valid(node):
				draw_line(s.center(), node.center(), Color(col, 0.9), 1.0)
			draw_rect(Rect2(Vector2(s.cell * GameMap.TILE), Vector2(s.data.size * GameMap.TILE)), Color(col, 0.35))
	# consumatori scollegati: riquadro rosso
	for s in GameState.structures:
		if s.data.energy_use > 0.0 and not s.powered:
			var r := Rect2(Vector2(s.cell * GameMap.TILE), Vector2(s.data.size * GameMap.TILE))
			draw_rect(r, Color(Palette.RED, 0.45))
			draw_rect(r, Palette.RED, false, 1.0)


static func _ratio_color(r: float) -> Color:
	if r >= 0.999:
		return Palette.GREEN
	if r >= 0.6:
		return Palette.YELLOW
	return Palette.RED
