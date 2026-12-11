class_name SectorData
extends Resource
## Un settore della mappa. Valori in data/sectors/.

@export var id: StringName
@export var display_name := ""
@export var direction := ""
@export_multiline var description := ""
## Area del settore in caselle globali.
@export var rect := Rect2i(0, 0, 16, 12)
## Punti di svolta (caselle) del percorso, dall'ingresso nemico fino alla Base.
@export var path := PackedVector2Array()
## Caselle con giacimenti di minerale.
@export var ore := PackedVector2Array()
## Pozze d'acqua: raffreddano Generatori, Laser e Fabbriche; si possono riempire per costruire.
@export var water := PackedVector2Array()
## 1 = basso, 2 = medio, 3 = alto.
@export var risk := 1
## Moltiplicatore di vita dei nemici che entrano da questo settore.
@export var risk_hp_mult := 1.0
## Se aperto, sostituisce l'ingresso di questo settore (il percorso lo attraversa).
@export var supersedes: StringName
@export var start_open := false
