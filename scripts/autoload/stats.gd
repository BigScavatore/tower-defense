extends Node
## Registro statistiche: libro dei conti per voce e scheda di ogni struttura.

## voce -> importo, per l'ondata in corso (entrate positive, uscite negative).
var ledger: Dictionary = {}
## uid -> scheda della struttura
var records: Dictionary = {}


func _ready() -> void:
	EventBus.enemy_damaged.connect(_on_enemy_damaged)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.wave_started.connect(func(_w): ledger.clear())


func reset() -> void:
	ledger.clear()
	records.clear()


func record(uid: int) -> Dictionary:
	if not records.has(uid):
		records[uid] = {"damage": 0.0, "kills": 0, "spent": 0.0, "time": {}}
	return records[uid]


func record_money(category: StringName, amount: float, uid := 0) -> void:
	ledger[category] = ledger.get(category, 0.0) + amount
	if uid != 0 and amount < 0.0:
		record(uid)["spent"] += -amount


func _on_enemy_damaged(_enemy: Node, source: Node, amount: float) -> void:
	if source != null and is_instance_valid(source) and "uid" in source:
		record(source.uid)["damage"] += amount


func _on_enemy_killed(_enemy: Node, killer: Node) -> void:
	if killer != null and is_instance_valid(killer) and "uid" in killer:
		record(killer.uid)["kills"] += 1


## Tempo passato da una torre in ciascuno stato (attiva / energia / munizioni / bersagli / ferma).
func add_time(uid: int, reason: StringName, dt: float) -> void:
	var t: Dictionary = record(uid)["time"]
	t[reason] = t.get(reason, 0.0) + dt
