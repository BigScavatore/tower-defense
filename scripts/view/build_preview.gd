extends Node2D
## Disegna nel mondo l'anteprima della modalità attiva: sagoma fantasma, raggio, caselle
## valide/non valide, linee verso rete e depositi, selezione. Riceve lo stato dal controller.

var state: Dictionary = {}


func set_state(s: Dictionary) -> void:
	state = s
	queue_redraw()


func _process(_d: float) -> void:
	queue_redraw()


func _range_circle(center: Vector2, cells: float, col: Color) -> void:
	if cells <= 0.0:
		return
	var r := cells * GameMap.TILE
	draw_circle(center, r, Color(col, 0.10))
	draw_arc(center, r, 0, TAU, 64, Color(col, 0.85), 1.0)


func _footprint(cell: Vector2i, size: Vector2i, col: Color, fill := 0.35) -> void:
	var r := Rect2(Vector2(cell * GameMap.TILE), Vector2(size * GameMap.TILE))
	draw_rect(r, Color(col, fill))
	draw_rect(r, col, false, 1.0)


func _draw() -> void:
	var sel: Structure = state.get("selected")
	if sel and is_instance_valid(sel):
		_footprint(sel.cell, sel.data.size, Palette.YELLOW, 0.0)
		_range_circle(sel.center(), sel.data.fire_range, Palette.YELLOW)
		_range_circle(sel.center(), sel.data.depot_radius, Palette.SAND)
		_range_circle(sel.center(), sel.data.link_radius, Palette.ORE)
	if not state.get("show", false):
		return
	var mode: int = state.get("mode", Mode.INSPECT)
	var cell: Vector2i = state.get("cell", Vector2i.ZERO)
	var hover: Structure = state.get("hover")
	match mode:
		Mode.INSPECT:
			if hover and is_instance_valid(hover):
				_footprint(hover.cell, hover.data.size, Palette.WHITE, 0.12)
			else:
				_footprint(cell, Vector2i.ONE, Palette.WHITE, 0.0)
		Mode.DEMOLISH:
			if hover and is_instance_valid(hover) and hover.data.category != StructureData.Category.BASE:
				_footprint(hover.cell, hover.data.size, Palette.RED, 0.45)
			else:
				_footprint(cell, Vector2i.ONE, Palette.RED, 0.0)
		Mode.BUILD, Mode.LINK:
			var d: StructureData = state.get("def")
			if d == null:
				return
			var valid: bool = state.get("valid", false)
			var col := Palette.GREEN if valid else Palette.RED
			var origin := Vector2(cell * GameMap.TILE)
			var center := origin + Vector2(d.size * GameMap.TILE) * 0.5
			# linee verso rete elettrica e deposito (verde = collegato, rosso = no)
			for key in ["power_line", "depot_line"]:
				var l: Dictionary = state.get(key, {})
				if not l.is_empty():
					var lc := Palette.GREEN if l["ok"] else Palette.RED
					draw_line(center, l["to"], Color(lc, 0.9), 1.0)
					draw_circle(l["to"], 2.0, lc)
			_range_circle(center, d.fire_range, Palette.WHITE)
			_range_circle(center, d.link_radius, Palette.ORE)
			_range_circle(center, d.depot_radius, Palette.SAND)
			_range_circle(center, d.factory_radius, Palette.ORANGE)
			_footprint(cell, d.size, col)
			var tex := Art.structure(d)
			draw_texture(tex, origin, Color(1, 1, 1, 0.65) if valid else Color(1, 0.4, 0.4, 0.55))
