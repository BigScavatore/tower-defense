class_name Mode
## Modalità di interazione con la mappa. Sempre una sola attiva, scritta in alto al centro.

enum { INSPECT, BUILD, LINK, DEMOLISH }

const NAMES := {
	INSPECT: "ISPEZIONA",
	BUILD: "COSTRUISCI",
	LINK: "RETE ELETTRICA",
	DEMOLISH: "DEMOLISCI",
}

const HINTS := {
	INSPECT: "Clic su una struttura per vederne i dati",
	BUILD: "Clic: piazza   ·   1-9: cambia struttura   ·   Clic destro/Esc: annulla",
	LINK: "Clic: piazza un Ripetitore   ·   Clic destro/Esc: annulla",
	DEMOLISH: "Clic su una struttura per demolirla (rimborso indicato)",
}

const CURSORS := {
	INSPECT: Input.CURSOR_ARROW,
	BUILD: Input.CURSOR_CROSS,
	LINK: Input.CURSOR_DRAG,
	DEMOLISH: Input.CURSOR_FORBIDDEN,
}
