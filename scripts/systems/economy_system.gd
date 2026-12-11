extends Node
## Sistema Economia: taglie per uccisione.


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)


func _on_enemy_killed(enemy: Node, _killer: Node) -> void:
	GameState.add_money(enemy.data.bounty, &"taglie")
