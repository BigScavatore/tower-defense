extends Node
## Sblocco progressivo: all'inizio della preparazione attiva le tappe previste in data/unlocks/
## e fa spiegare all'ingegnera cosa cambia.

const DIR := "res://data/unlocks/"
var steps: Array = []


func _ready() -> void:
	steps = DataLoader.load_dir(DIR)
	steps.sort_custom(func(a, b): return a.wave < b.wave)
	EventBus.prep_started.connect(_on_prep_started)


func _on_prep_started(w: int) -> void:
	for st in steps:
		if st.wave > w or GameState.seen_steps.has(st.id):
			continue
		GameState.seen_steps[st.id] = true
		GameState.unlock(st.flag)
		var text: String = st.text
		var names: Array = []
		for d in GameState.defs.values():
			if d.unlock_flag == st.flag and d.category != StructureData.Category.BASE:
				names.append(d.display_name)
		if not names.is_empty() and st.flag != &"start":
			text += "\nNuove strutture: " + ", ".join(names) + "."
		EventBus.engineer_says.emit(st.title, text)
