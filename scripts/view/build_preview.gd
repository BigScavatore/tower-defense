extends Node2D
## Disegna nel mondo l'anteprima della modalità attiva: sagoma fantasma, raggio, caselle
## valide/non valide, linee verso rete e depositi, selezione. Riceve lo stato dal controller.
## In bianco e nero: valido = contorno pieno, non valido = tratteggio con una X.

var state: Dictionary = {}


func set_state(s: Dictionary) -> void:
	state = s
	queue_redraw()


func _process(_d: float) -> void:
	queue_redraw()


func _range_circle(center: Vector2, cells: float, dashed := false) -> void:
	if cells <= 0.0:
		return
	var r := cells * GameMap.TILE
	draw_circle(center, r, Color(Palette.WHITE, 0.06))
	if dashed:
		var n := 48
		for i in n:
			if i % 2 == 0:
				draw_arc(center, r, TAU * i / n, TAU * (i + 1) / n, 4, Color(Palette.WHITE, 0.8), 2.0)
	else:
		draw_arc(center, r, 0, TAU, 96, Color(Palette.WHITE, 0.8), 2.0)


func _footprint(cell: Vector2i, size: Vector2i, valid: bool, fill := 0.15) -> void:
	var r := Rect2(Vector2(cell * GameMap.TILE), Vector2(size * GameMap.TILE))
	if valid:
		draw_rect(r, Color(Palette.WHITE, fill))
		draw_rect(r, Palette.WHITE, false, 3.0)
	else:
		draw_rect(r, Color(Palette.BLACK, 0.45))
		var x := r.position.x - r.size.y
		while x < r.end.x:
			var a := Vector2(maxf(x, r.position.x), r.end.y - maxf(r.position.x - x, 0.0))
			var b := Vector2(minf(x + r.size.y, r.end.x), r.position.y + maxf(x + r.size.y - r.end.x, 0.0))
			draw_line(a, b, Color(Palette.WHITE, 0.55), 2.0)
			x += 12.0
		draw_line(r.position + Vector2(10, 10), r.end - Vector2(10, 10), Palette.WHITE, 5.0)
		draw_line(Vector2(r.end.x - 10, r.position.y + 10), Vector2(r.position.x + 10, r.end.y - 10), Palette.WHITE, 5.0)
		draw_rect(r, Palette.WHITE, false, 3.0)


func _corners(cell: Vector2i, size: Vector2i, col: Color) -> void:
	var r := Rect2(Vector2(cell * GameMap.TILE), Vector2(size * GameMap.TILE)).grow(2)
	var L := 14.0
	for c in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
			[r.end, Vector2(-1, -1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)]]:
		var p: Vector2 = c[0]
		var d: Vector2 = c[1]
		draw_line(p, p + Vector2(d.x * L, 0), col, 3.0)
		draw_line(p, p + Vector2(0, d.y * L), col, 3.0)


func _draw() -> void:
	var sel = state.get("selected")
	if sel != null and is_instance_valid(sel):
		_corners(sel.cell, sel.data.size, Palette.ACCENT)
		_range_circle(sel.center(), sel.data.fire_range)
		_range_circle(sel.center(), sel.data.depot_radius, true)
		_range_circle(sel.center(), sel.data.link_radius, true)
	if not state.get("show", false):
		return
	var mode: int = state.get("mode", Mode.INSPECT)
	var cell: Vector2i = state.get("cell", Vector2i.ZERO)
	var hover = state.get("hover")
	if hover != null and not is_instance_valid(hover):
		hover = null
	match mode:
		Mode.INSPECT:
			if hover:
				_corners(hover.cell, hover.data.size, Color(Palette.WHITE, 0.7))
			else:
				_corners(cell, Vector2i.ONE, Color(Palette.WHITE, 0.35))
		Mode.DEMOLISH:
			if hover and hover.data.category != StructureData.Category.BASE:
				_footprint(hover.cell, hover.data.size, false)
			else:
				_corners(cell, Vector2i.ONE, Color(Palette.WHITE, 0.35))
		Mode.BUILD, Mode.LINK:
			var d: StructureData = state.get("def")
			if d == null:
				return
			var valid: bool = state.get("valid", false)
			var origin := Vector2(cell * GameMap.TILE)
			var center := origin + Vector2(d.size * GameMap.TILE) * 0.5
			# linee verso rete elettrica e deposito: piena = collegato, tratteggiata = no
			for key in ["power_line", "depot_line", "water_line"]:
				var l: Dictionary = state.get(key, {})
				if not l.is_empty():
					if l["ok"]:
						draw_line(center, l["to"], Palette.WHITE, 3.0)
						draw_circle(l["to"], 6.0, Palette.WHITE)
					else:
						draw_dashed_line(center, l["to"], Color(Palette.WHITE, 0.7), 3.0, 10.0)
						draw_arc(l["to"], 8.0, 0, TAU, 16, Palette.WHITE, 2.0)
			_range_circle(center, d.fire_range)
			_range_circle(center, d.link_radius, true)
			_range_circle(center, d.depot_radius, true)
			_range_circle(center, d.factory_radius, true)
			_footprint(cell, d.size, valid, 0.08)
			draw_texture(Art.structure(d), origin, Color(1, 1, 1, 0.7) if valid else Color(1, 1, 1, 0.3))
