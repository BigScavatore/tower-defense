class_name Palette
## Tavolozza unica in bianco e nero. Ogni tono usato in grafica e interfaccia viene da qui.
## Il significato non è affidato al colore ma alla luminosità e ai simboli:
## ciò che richiede attenzione è il più chiaro (ALERT), ciò che va bene è tranquillo (GOOD).

# Scala di grigi
const BLACK := Color(0.04, 0.04, 0.045)
const DARK := Color(0.10, 0.10, 0.11)
const DIM := Color(0.21, 0.21, 0.22)
const MID := Color(0.40, 0.40, 0.41)
const SOFT := Color(0.64, 0.64, 0.64)
const LIGHT := Color(0.82, 0.82, 0.81)
const WHITE := Color(0.95, 0.95, 0.93)

# Ruoli (alias della scala)
const ACCENT := Color(1.0, 1.0, 0.98)   # modalità, titoli, selezione
const GOOD := Color(0.74, 0.74, 0.73)   # tutto in ordine: tono calmo
const BAD := Color(1.0, 1.0, 1.0)       # problema: massimo contrasto (sempre con un simbolo)
const WARN := Color(0.88, 0.88, 0.86)   # avviso
const POWER := Color(0.90, 0.90, 0.90)  # rete elettrica, cristalli
const SUPPLY := Color(0.70, 0.70, 0.68) # munizioni e depositi
const AIR := Color(0.55, 0.55, 0.56)    # volanti

const BY_NAME := {
	&"black": BLACK, &"dark": DARK, &"dim": DIM, &"mid": MID, &"soft": SOFT, &"light": LIGHT, &"white": WHITE,
}


static func by_name(n: StringName) -> Color:
	return BY_NAME.get(n, LIGHT)


static func gray(v: float, a := 1.0) -> Color:
	return Color(v, v, v * 0.98, a)
