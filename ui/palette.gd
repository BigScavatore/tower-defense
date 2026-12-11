class_name Palette
## Tavolozza unica del gioco (17 colori). Ogni colore usato in grafica e interfaccia viene da qui.

const INK := Color("14161f")
const NIGHT := Color("252a3a")
const SLATE := Color("3e4a5e")
const STEEL := Color("6b7a8f")
const FOG := Color("a8b5c4")
const WHITE := Color("eef2f5")
const GRASS_D := Color("3f5e36")
const GRASS := Color("5d7d45")
const SAND := Color("b8a070")
const ORE := Color("4fb0c8")
const RED := Color("d04848")
const ORANGE := Color("e8873a")
const YELLOW := Color("f2d15a")
const GREEN := Color("5ec46a")
const BLUE := Color("4a7ae0")
const PURPLE := Color("a05ac8")
const PINK := Color("f08cb0")

const BY_NAME := {
	&"ink": INK, &"night": NIGHT, &"slate": SLATE, &"steel": STEEL, &"fog": FOG,
	&"white": WHITE, &"grass_d": GRASS_D, &"grass": GRASS, &"sand": SAND, &"ore": ORE,
	&"red": RED, &"orange": ORANGE, &"yellow": YELLOW, &"green": GREEN, &"blue": BLUE,
	&"purple": PURPLE, &"pink": PINK,
}


static func by_name(n: StringName) -> Color:
	return BY_NAME.get(n, WHITE)
