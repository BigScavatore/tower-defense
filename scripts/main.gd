extends Node2D
## Controller: modalità, piazzamento, selezione, pausa e velocità.
## Riceve le richieste dell'interfaccia tramite EventBus ed esegue le azioni sul mondo.

@onready var world: GameWorld = $World
@onready var camera: Camera2D = $Camera
@onready var preview: Node2D = $World/Preview

var mode: int = Mode.INSPECT
var build_def: StructureData = null
var selected: Structure = null
var speed := 1
var paused := false
var layer := ""
var _layer_before_link := ""
var _last_info: Array = []


func _ready() -> void:
	var t := GameMap.TILE
	camera.bounds = Rect2(Vector2(world.map.bounds.position * t), Vector2(world.map.bounds.size * t))
	camera.position = world.base_center()
	EventBus.request_mode.connect(set_mode)
	EventBus.request_select.connect(select)
	EventBus.request_demolish.connect(demolish)
	EventBus.request_focus.connect(func(p): camera.focus(p))
	EventBus.request_pause.connect(set_paused)
	EventBus.request_speed.connect(set_speed)
	EventBus.request_new_game.connect(new_game)
	EventBus.request_layer.connect(toggle_layer)
	EventBus.structure_removed.connect(func(s): if s == selected: select(null))
	EventBus.phase_changed.connect(_on_phase_changed)
	start_game()


@onready var save_system: Node = $Systems/SaveSystem


func start_game() -> void:
	var loaded: bool = save_system.load_game()
	GameState.begin_prep()
	set_mode(Mode.INSPECT)
	if loaded:
		get_tree().call_group("banner", "show_banner", "PARTITA CARICATA", "Ondata %d — preparazione" % GameState.wave, Palette.GREEN, 2.0)


## Nuova partita: cancella il salvataggio e ricomincia da capo.
func new_game() -> void:
	set_paused(false)
	set_speed(1)
	save_system.delete_save()
	GameState.reset()
	Stats.reset()
	get_tree().reload_current_scene()


# --- modalità ---------------------------------------------------------------

func set_mode(m: int, def: Resource = null) -> void:
	if m == Mode.BUILD:
		var options := GameState.buildable_defs()
		if def == null:
			def = build_def if build_def in options else (options[0] if options.size() > 0 else null)
		if def == null:
			return
	elif m == Mode.LINK:
		if not GameState.is_unlocked(&"energy") or not GameState.defs.has(&"pylon"):
			return
		def = GameState.defs[&"pylon"]
	if m == Mode.LINK and mode != Mode.LINK:
		_layer_before_link = layer
		set_layer("network")
	elif m != Mode.LINK and mode == Mode.LINK:
		set_layer(_layer_before_link)
	mode = m
	build_def = def
	Input.set_default_cursor_shape(Mode.CURSORS[m])
	EventBus.mode_changed.emit(mode, build_def)


## Livelli di visualizzazione: uno solo alla volta. Premere di nuovo lo spegne.
func toggle_layer(l: String) -> void:
	if l == "heat":
		# Calore: passaggi -> uccisioni -> sfondamenti -> spento
		var order := ["heat_pass", "heat_death", "heat_breach"]
		var i := order.find(layer)
		set_layer(order[i + 1] if i < order.size() - 1 else ("" if i == order.size() - 1 else order[0]))
		return
	set_layer("" if l == layer else l)


func set_layer(l: String) -> void:
	if l == "network" and not GameState.is_unlocked(&"energy"):
		l = ""
	if l == "supply" and not GameState.is_unlocked(&"ammo"):
		l = ""
	if l.begins_with("heat") and not GameState.is_unlocked(&"heatmap"):
		l = ""
	layer = l
	EventBus.layer_changed.emit(layer)


func select(s: Node) -> void:
	selected = s
	EventBus.structure_selected.emit(s)
	if s and not _on_screen(s.center()):
		camera.focus(s.center())


func _on_screen(p: Vector2) -> bool:
	var half := get_viewport_rect().size / camera.zoom * 0.5
	return Rect2(camera.position - half * 0.8, half * 1.6).has_point(p)


# --- azioni -----------------------------------------------------------------

func try_build(d: StructureData, c: Vector2i) -> bool:
	if world.map.build_block_reason(c, d) != "" or not GameState.can_afford(d.cost):
		return false
	world.place_structure(d, c)
	return true


func demolish(s: Node) -> void:
	if s == null or not is_instance_valid(s) or s.data.category == StructureData.Category.BASE:
		return
	var r := Rules.refund(s)
	if r > 0:
		GameState.add_money(r, &"rimborsi", s.uid)
	world.remove_structure(s)


func set_paused(p: bool) -> void:
	if GameState.phase != GameState.Phase.WAVE:
		p = false
	paused = p
	get_tree().paused = p
	EventBus.pause_changed.emit(p)


func set_speed(x: int) -> void:
	speed = clampi(x, 1, 3)
	Engine.time_scale = speed
	EventBus.speed_changed.emit(speed)


func _on_phase_changed(_phase: int) -> void:
	if GameState.phase != GameState.Phase.WAVE and paused:
		set_paused(false)


# --- input ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.keycode)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			set_mode(Mode.INSPECT)
			select(null)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_on_click(world.map.world_to_cell(get_global_mouse_position()))


func _on_key(k: int) -> void:
	match k:
		KEY_B: set_mode(Mode.INSPECT if mode == Mode.BUILD else Mode.BUILD)
		KEY_C: set_mode(Mode.INSPECT if mode == Mode.LINK else Mode.LINK)
		KEY_I: set_mode(Mode.INSPECT)
		KEY_X: set_mode(Mode.INSPECT if mode == Mode.DEMOLISH else Mode.DEMOLISH)
		KEY_ESCAPE:
			set_mode(Mode.INSPECT)
			select(null)
		KEY_ENTER, KEY_KP_ENTER: GameState.start_wave()
		KEY_SPACE: set_paused(not paused)
		KEY_F1: set_speed(1)
		KEY_F2: set_speed(2)
		KEY_F3: set_speed(3)
		KEY_E: toggle_layer("network")
		KEY_R: toggle_layer("supply")
		KEY_H: toggle_layer("heat")
		_:
			if mode == Mode.BUILD and k >= KEY_1 and k <= KEY_9:
				var opts := GameState.buildable_defs()
				var i := k - KEY_1
				if i < opts.size():
					set_mode(Mode.BUILD, opts[i])


func _on_click(c: Vector2i) -> void:
	var hit := world.map.structure_at(c)
	match mode:
		Mode.INSPECT:
			select(hit)
		Mode.BUILD, Mode.LINK:
			try_build(build_def, c)
		Mode.DEMOLISH:
			if hit:
				demolish(hit)


# --- anteprima ----------------------------------------------------------------

func _process(_delta: float) -> void:
	var over_ui := get_viewport().gui_get_hovered_control() != null
	var c := world.map.world_to_cell(get_global_mouse_position())
	var hover := world.map.structure_at(c)
	if selected != null and not is_instance_valid(selected):
		selected = null
	var st := {"mode": mode, "def": build_def, "cell": c, "show": not over_ui,
		"hover": hover, "selected": selected}
	var info: Array = []
	if not over_ui:
		match mode:
			Mode.BUILD, Mode.LINK:
				info = _build_info(build_def, c, st)
			Mode.DEMOLISH:
				if hover and hover.data.category != StructureData.Category.BASE:
					info = [["Demolisci %s: rimborso %s" % [hover.data.display_name, Rules.fmt_money(Rules.refund(hover))], Palette.YELLOW]]
			Mode.INSPECT:
				if hover:
					info = [[hover.data.display_name, Palette.WHITE]]
	preview.set_state(st)
	if info != _last_info:
		_last_info = info
		EventBus.cursor_info.emit(info)


## Righe di testo dell'anteprima di costruzione: costo, manutenzione, validità, rete, depositi.
func _build_info(d: StructureData, c: Vector2i, st: Dictionary) -> Array:
	if d == null:
		return []
	var lines: Array = []
	var reason := world.map.build_block_reason(c, d)
	if reason == "" and not GameState.can_afford(d.cost):
		reason = "Soldi insufficienti"
	st["valid"] = reason == ""
	lines.append(["%s — Costo %d" % [d.display_name, d.cost], Palette.WHITE])
	if GameState.is_unlocked(&"wear") and d.upkeep > 0:
		lines.append(["Manutenzione %d / ondata" % d.upkeep, Palette.FOG])
	if reason != "":
		lines.append(["Non valido: " + reason, Palette.RED])
	var center := Vector2(c * GameMap.TILE) + Vector2(d.size * GameMap.TILE) * 0.5
	if GameState.is_unlocked(&"energy"):
		if d.energy_use > 0.0:
			var p := Logistics.nearest_power_node(center)
			if p["node"]:
				st["power_line"] = {"to": p["node"].center(), "ok": p["in_range"]}
			if p["in_range"]:
				lines.append(["Rete elettrica: collegata (consumo %s)" % StructureInfo._n(d.energy_use), Palette.GREEN])
			else:
				lines.append(["Rete elettrica: NON collegata", Palette.RED])
		elif d.is_power_node():
			var links := 0
			var nearest: Structure = null
			for n in Logistics.power_nodes():
				if Logistics.nodes_linked(center, d.link_radius, n):
					links += 1
					if nearest == null or center.distance_to(n.center()) < center.distance_to(nearest.center()):
						nearest = n
			if nearest:
				st["power_line"] = {"to": nearest.center(), "ok": true}
			if d.energy_output > 0.0:
				lines.append(["Produce %s energia" % StructureInfo._n(d.energy_output), Palette.GREEN])
			lines.append(["Collegato a %d nodi della rete" % links if links > 0 else "Nessun nodo vicino: rete separata",
				Palette.GREEN if links > 0 or d.energy_output > 0.0 else Palette.RED])
	return lines
