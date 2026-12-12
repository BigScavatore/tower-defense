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

@export_group("Ambiente")
## Costo per riempire una pozza (la casella diventa costruibile).
@export var fill_pond_cost := 30.0
@export var pond_capacity := 100.0
## Ricarica di ogni pozza per ondata con la falda al 100% (in proporzione alla falda).
@export var pond_recharge := 22.0
## Falda persa (punti %) per ogni pozza riempita.
@export var fill_aquifer_loss := 20.0
## Recupero naturale della falda per ondata, se non è sovrasfruttata.
@export var aquifer_regen := 2.0
## Falda persa per ogni unità d'acqua consumata oltre la ricarica del settore.
@export var overdraw_aquifer_factor := 0.15
## Raggio (caselle) entro cui una struttura trova l'acqua per raffreddarsi.
@export var cooling_radius := 4.0
## Rendimento di una struttura surriscaldata (senz'acqua).
@export var overheat_efficiency := 0.6
@export var pollution_decay := 1.0
## Inquinamento filtrato a ogni ondata da ogni pozza con acqua.
@export var pond_filter := 1.5
## Oltre questa soglia l'acqua è inquinata e corrode chi la usa.
@export var polluted_threshold := 30.0
## Usura per ondata delle strutture raffreddate con acqua inquinata.
@export var corrosion_wear := 6.0
## Oltre questa soglia i demoni del settore mutano: vita in più per ogni punto oltre la soglia.
@export var mutation_threshold := 50.0
@export var mutation_hp_per_point := 0.006

## Detriti vaporizzati a ogni ondata da ogni Fregata laser in funzione sul suo asteroide.
@export var laser_debris_clean := 2.5
## Detriti lasciati da ogni demone distrutto (di più se ucciso da un'esplosione).
@export var kill_debris := 0.1
@export var explosive_kill_debris := 0.5
## Oltre questa soglia i detriti si moltiplicano da soli (effetto Kessler).
@export var kessler_threshold := 40.0
@export var kessler_growth := 0.08
## Stabilità dell'asteroide persa a ogni ondata per ogni Trivella, e per ogni ghiaccio spianato.
@export var drill_instability := 3.0
@export var fill_instability := 5.0
@export var stability_regen := 1.0
## Sotto questa stabilità ci sono scosse; sotto l'altra si aprono fratture.
@export var tremor_threshold := 60.0
@export var tremor_hits := 2
@export var tremor_damage := 15.0
@export var fracture_threshold := 30.0

@export_group("Usura")
## Costo riparazione = costo struttura * frazione mancante * fattore.
@export var repair_cost_factor := 0.6
@export var wear_threshold := 0.5
## Raggio (caselle) entro cui i nemici a terra usurano le strutture.
@export var contact_radius := 1.0
