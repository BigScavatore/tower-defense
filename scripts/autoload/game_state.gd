extends Node
## Stato condiviso della partita: soldi, ondata, fase, flag di sblocco, registro delle entità.

enum Phase { PREP, WAVE, GAMEOVER }

const STRUCTURES_DIR := "res://data/structures/"

var balance: GameBalance
## id -> StructureData
var defs: Dictionary = {}
var money := 0.0
## In PREPARAZIONE: numero della prossima ondata. In ONDATA: numero di quella in corso.
var wave := 1
var phase: Phase = Phase.PREP
var base_health := 0
var flags: Dictionary = {}
var structures: Array = []
var enemies: Array = []
var next_uid := 1
## Ondate consecutive chiuse con i soldi in negativo.
var red_streak := 0
## Tappe di sblocco già spiegate dall'ingegnera.
var seen_steps: Dictionary = {}
## In attesa che il giocatore scelga un settore (l'ondata non può partire).
var pending_sector_choice := false
## Ambiente per settore: {id: {aquifer, pollution, flags}} (gestito dal sistema Ambiente).
var env: Dictionary = {}
## Pozze d'acqua: {Vector2i: {volume, filled}}.
var ponds: Dictionary = {}
## Vero mentre si ricarica una partita (le ricostruzioni non sono nuove decisioni).
var loading := false
## Riferimento al mondo (GameWorld): mappa, piazzamento strutture, nemici.
var world: Node = null


func _ready() -> void:
	balance = load("res://data/balance.tres")
	for d in DataLoader.load_dir(STRUCTURES_DIR):
		defs[d.id] = d
	EventBus.wave_cleared.connect(_on_wave_cleared)
	EventBus.enemy_reached_base.connect(_on_enemy_reached_base)
	reset()


func reset() -> void:
	money = balance.start_money
	wave = 1
	phase = Phase.PREP
	base_health = balance.base_max_health
	flags = {}
	for f in balance.start_flags:
		flags[StringName(f)] = true
	structures.clear()
	enemies.clear()
	next_uid = 1
	red_streak = 0
	seen_steps = {}
	pending_sector_choice = false
	env = {}
	ponds = {}


func unlock(flag: StringName) -> void:
	if not flags.has(flag):
		flags[flag] = true
		EventBus.flag_unlocked.emit(flag)


func is_unlocked(flag: StringName) -> bool:
	return flags.has(flag)


func buildable_defs() -> Array:
	var out: Array = []
	for d in defs.values():
		if d.category != StructureData.Category.BASE and is_unlocked(d.unlock_flag):
			out.append(d)
	out.sort_custom(func(a, b): return a.menu_order < b.menu_order)
	return out


# --- soldi ------------------------------------------------------------------

func can_afford(amount: float) -> bool:
	return money >= amount


## Movimento di denaro registrato nel bilancio per voce (category) e, se c'è, per struttura (uid).
func add_money(amount: float, category: StringName, uid := 0) -> void:
	money += amount
	Stats.record_money(category, amount, uid)
	EventBus.money_changed.emit(money)


func spend(amount: float, category: StringName, uid := 0) -> void:
	add_money(-amount, category, uid)


# --- fasi -------------------------------------------------------------------

func can_start_wave() -> bool:
	return phase == Phase.PREP and not pending_sector_choice


func start_wave() -> void:
	if not can_start_wave():
		return
	phase = Phase.WAVE
	EventBus.phase_changed.emit(phase)
	EventBus.wave_started.emit(wave)


func _on_wave_cleared() -> void:
	if phase != Phase.WAVE:
		return
	EventBus.wave_ended.emit(wave)   # i sistemi fanno i conti di fine ondata
	EventBus.wave_closed.emit(wave)  # il registro chiude lo storico, compare il rapporto
	wave += 1
	begin_prep()


func begin_prep() -> void:
	phase = Phase.PREP
	EventBus.phase_changed.emit(phase)
	EventBus.prep_started.emit(wave)


func _on_enemy_reached_base(enemy: Node) -> void:
	if phase == Phase.GAMEOVER:
		return
	base_health = maxi(base_health - enemy.data.base_damage, 0)
	EventBus.base_health_changed.emit(base_health, balance.base_max_health)
	if base_health <= 0:
		phase = Phase.GAMEOVER
		EventBus.phase_changed.emit(phase)
		EventBus.game_over.emit()


func new_uid() -> int:
	next_uid += 1
	return next_uid - 1
