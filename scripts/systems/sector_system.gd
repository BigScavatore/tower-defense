extends Node
## Sistema Settori: ogni N ondate chiede al giocatore quale settore aprire.

func _ready() -> void:
	EventBus.prep_started.connect(_on_prep_started)
	EventBus.request_open_sector.connect(open_sector)


func _on_prep_started(w: int) -> void:
	GameState.world.map.repaint()
	var every := GameState.balance.sector_choice_every
	var map: GameMap = GameState.world.map
	if every > 0 and w % every == 0 and not map.locked_sectors().is_empty() and not GameState.pending_sector_choice:
		GameState.pending_sector_choice = true
	if GameState.pending_sector_choice:
		EventBus.sector_choice_requested.emit(options())


## Schede di scelta: risorse, nuovo ingresso nemico, rischio.
func options() -> Array:
	var out: Array = []
	for s in GameState.world.map.locked_sectors():
		var entry := Vector2i(s.path[0]) if s.path.size() > 0 else Vector2i.ZERO
		out.append({"id": s.id, "name": s.display_name, "direction": s.direction, "description": s.description,
			"ore": s.ore.size(), "entry": entry, "risk": s.risk, "risk_hp_mult": s.risk_hp_mult,
			"supersedes": s.supersedes, "center": Vector2(s.rect.get_center() * GameMap.TILE)})
	out.sort_custom(func(a, b): return String(a["direction"]) < String(b["direction"]))
	return out


func open_sector(id: StringName) -> void:
	if not GameState.pending_sector_choice:
		return
	GameState.world.map.open_sector(id)
	GameState.pending_sector_choice = false
	EventBus.sector_opened.emit(id)
	var s: SectorData = GameState.world.map.sectors[id]
	EventBus.engineer_says.emit("Nuovo asteroide: " + s.display_name,
		"Prepara le difese: dalla prossima ondata i demoni arriveranno anche dal riquadro tratteggiato lampeggiante.")
