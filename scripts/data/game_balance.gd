class_name GameBalance
extends Resource
## Valori globali di bilanciamento (data/balance.tres).

@export var start_money := 150.0
@export var base_max_health := 20
@export var base_cell := Vector2i(23, 17)
## Flag attivi a inizio partita (lo sblocco progressivo aggiunge gli altri).
@export var start_flags := PackedStringArray(["start"])

## Ogni quante ondate si sceglie un nuovo settore (alla preparazione di quell'ondata).
@export var sector_choice_every := 5

@export_group("Energia")
## Perdita di energia per ogni traliccio attraversato.
@export var pylon_loss := 0.02

@export_group("Munizioni")
@export var refill_interval := 1.0
## Costo di trasporto per unità di munizione per casella di distanza dal deposito.
@export var transport_cost_per_tile := 0.02

@export_group("Economia")
@export var red_waves_for_shutdown := 2
@export var shutdown_fraction := 0.3
@export var demolish_refund := 0.5

@export_group("Usura")
## Costo riparazione = costo struttura * frazione mancante * fattore.
@export var repair_cost_factor := 0.6
@export var wear_threshold := 0.5
## Raggio (caselle) entro cui i nemici a terra usurano le strutture.
@export var contact_radius := 1.0
