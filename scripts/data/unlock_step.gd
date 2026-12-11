class_name UnlockStep
extends Resource
## Una tappa dello sblocco progressivo, spiegata dall'ingegnera. Valori in data/unlocks/.

@export var id: StringName
## All'inizio della preparazione di questa ondata.
@export var wave := 1
## Flag sbloccato (le strutture con questo unlock_flag diventano costruibili).
@export var flag: StringName
@export var title := ""
## 1-2 righe dell'ingegnera.
@export_multiline var text := ""
