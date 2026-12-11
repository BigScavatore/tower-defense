class_name WaveCurve
extends Resource
## Curva di difficoltà parametrica delle ondate. Valori in data/waves/.

@export var base_count := 6
@export var count_per_wave := 2.0
## Crescita esponenziale del numero di nemici (1.0 = lineare).
@export var count_growth := 1.04
@export var hp_growth_per_wave := 0.12
## Le taglie crescono con la vita dei nemici: taglia x (1 + scaling x (molt. vita − 1)).
@export var bounty_hp_scaling := 0.5
@export var event_every := 5
@export var event_count_mult := 1.6
@export var event_hp_mult := 1.25
@export var spawn_interval := 1.0
@export var spawn_interval_min := 0.35
@export var spawn_interval_decay := 0.97

@export_group("Mix dei tipi")
## Elenco dei tipi (EnemyData) e, nelle stesse posizioni, ondata di comparsa e pesi.
@export var enemies: Array = []
@export var enemy_start_wave := PackedInt32Array()
@export var enemy_weight := PackedFloat32Array()
@export var enemy_weight_growth := PackedFloat32Array()
