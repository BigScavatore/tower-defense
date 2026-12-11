class_name EnemyData
extends Resource
## Definizione di un tipo di nemico. Valori in data/enemies/.

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var max_health := 30.0
## Velocità in caselle al secondo.
@export var speed := 1.5
@export var bounty := 5
@export var base_damage := 1
@export var flying := false
## Riduzione del danno subito dalle munizioni leggere (0.7 = -70%).
@export var light_ammo_reduction := 0.0
## Danno al secondo alle strutture vicine al percorso (usura da contatto).
@export var structure_dps := 0.0

@export_group("Grafica")
@export var palette_color: StringName = &"red"
@export var sprite_name := ""
