class_name StructureData
extends Resource
## Definizione di una struttura (torre, logistica o Base).
## Tutti i valori di bilanciamento vivono nei file .tres in data/structures/.

enum Category { TOWER, LOGISTICS, BASE }
enum AmmoType { NONE, LIGHT, HEAVY }
## Sagoma del segnaposto grafico (vedi scripts/view/art.gd).
enum Shape { SQUARE, CIRCLE, DIAMOND, TRIANGLE, CROSS, PYLON, CRATE, FACTORY, MINE, BASE }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var category: Category = Category.TOWER
## Flag di sblocco necessario per costruirla (vedi data/unlocks/).
@export var unlock_flag: StringName = &"start"
## Ordine (e tasto numerico) nel menu Costruisci.
@export var menu_order := 0

@export_group("Economia")
@export var cost := 50
@export var upkeep := 5
@export var income_per_wave := 0
@export var requires_ore := false

@export_group("Energia")
@export var energy_use := 0.0
@export var energy_output := 0.0
## Raggio di collegamento alla rete (in caselle). Solo generatori, tralicci e Base.
@export var link_radius := 0.0

@export_group("Ambiente")
## Acqua di raffreddamento consumata a ogni ondata (da una pozza entro il raggio di raffreddamento).
@export var water_use := 0.0
## Inquinamento aggiunto al settore a ogni ondata.
@export var pollution := 0.0

@export_group("Munizioni")
@export var ammo_type: AmmoType = AmmoType.NONE
@export var ammo_per_shot := 0.0
@export var ammo_capacity := 0.0
@export var depot_capacity := 0.0
@export var depot_radius := 0.0
@export var factory_rate := 0.0
@export var factory_cost_per_unit := 0.0
@export var factory_radius := 0.0

@export_group("Combattimento")
@export var fire_range := 0.0
@export var damage := 0.0
@export var fire_rate := 0.0
@export var splash_radius := 0.0
@export var slow_factor := 0.0
@export var slow_duration := 0.0
@export var targets_ground := true
@export var targets_air := false

@export_group("Usura")
@export var max_health := 100.0
@export var wear_per_shot := 0.0

@export_group("Grafica")
@export var shape: Shape = Shape.SQUARE
@export var palette_color: StringName = &"white"
## Nome del file in assets/sprites/ (senza .png) che sostituisce il segnaposto.
@export var sprite_name := ""
@export var size := Vector2i(1, 1)


func is_tower() -> bool:
	return category == Category.TOWER


func uses_ammo() -> bool:
	return ammo_type != AmmoType.NONE and ammo_per_shot > 0.0


func is_power_node() -> bool:
	return link_radius > 0.0


func is_depot() -> bool:
	return depot_capacity > 0.0


func is_factory() -> bool:
	return factory_rate > 0.0
