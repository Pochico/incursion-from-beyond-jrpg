class_name ScheduleDB
extends RefCounted
## Rutina de cada personaje: dónde suele estar cuando no tiene nada mejor (ni
## plan con Ren, ni plan con otros, ni clase). Schedule sortea con esto una agenda
## por semana (día × franja) y la mantiene toda la semana. Pesos provisionales.
##
## Cada entrada: {place, slots, weight, days?}. `place` = id de LocationDB o ""
## (en casa o por ahí, fuera del mapa: no sale en ningún sitio). `days`: 0 = lunes
## … 6 = domingo; sin `days`, cualquier día. Un sitio que aún no está abierto (las
## Cloacas antes de la primera incursión) cuenta como "".

const AWAY := ""

## Van a clase de lunes a viernes por la mañana (los de la clase de Ren y los de
## la de Kenji): esa franja no están en ningún sitio del mapa (School).
const STUDENTS: Array[String] = ["kenji", "yuna", "rika", "shiori", "akane", "kaito", "emi"]

## Peso de quedarse en casa en cada franja, además de lo que diga la rutina.
const HOME_WEIGHT := {"manana": 3.0, "dia": 1.0, "tarde": 1.0, "noche": 8.0}

const WEEKEND: Array[int] = [5, 6]

const ROUTINES := {
	"kenji": [
		{"place": "plaza", "slots": ["dia", "tarde"], "weight": 3.0},
		{"place": "lago", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "cloacas", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "galeria", "slots": ["tarde"], "weight": 1.0},
		{"place": AWAY, "slots": ["dia", "tarde"], "weight": 2.0},   # grabando bases en casa
		{"place": "plaza", "slots": ["manana"], "weight": 2.0, "days": WEEKEND},
		{"place": "plaza", "slots": ["noche"], "weight": 1.0, "days": [4, 5]},
	],
	"yuna": [
		{"place": "plaza", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "lago", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "cloacas", "slots": ["tarde"], "weight": 1.0},
		{"place": AWAY, "slots": ["tarde"], "weight": 6.0, "days": [1, 3]},   # taekwondo
		{"place": AWAY, "slots": ["manana"], "weight": 3.0, "days": [5]},     # taekwondo
		{"place": "parque", "slots": ["manana"], "weight": 1.0, "days": WEEKEND},
	],
	"rika": [
		{"place": "plaza", "slots": ["dia", "tarde"], "weight": 3.0},
		{"place": "galeria", "slots": ["tarde"], "weight": 2.0},
		{"place": "lago", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "cloacas", "slots": ["tarde"], "weight": 1.0},
		{"place": "galeria", "slots": ["manana", "dia"], "weight": 2.0, "days": WEEKEND},
	],
	"shiori": [
		{"place": "campus", "slots": ["dia", "tarde"], "weight": 4.0},
		{"place": "cloacas", "slots": ["tarde"], "weight": 1.0},
		{"place": "lago", "slots": ["dia"], "weight": 1.0},
		{"place": AWAY, "slots": ["dia", "tarde"], "weight": 2.0},   # leyendo en casa
		{"place": "campus", "slots": ["manana"], "weight": 3.0, "days": WEEKEND},
	],
	"akane": [
		{"place": "galeria", "slots": ["tarde"], "weight": 3.0},
		{"place": "galeria", "slots": ["noche"], "weight": 12.0, "days": [3, 4, 5]},   # turno de noche en las recreativas
		{"place": "cloacas", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "lago", "slots": ["dia"], "weight": 1.0},
		{"place": AWAY, "slots": ["dia", "tarde"], "weight": 1.0},   # ensayo con la banda
	],
	"kaito": [
		{"place": AWAY, "slots": ["tarde"], "weight": 6.0, "days": [0, 2, 4]},   # entrena en el club de natación
		{"place": "parque", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "plaza", "slots": ["tarde"], "weight": 1.0},
		{"place": "campus", "slots": ["dia"], "weight": 1.0},
		{"place": AWAY, "slots": ["manana"], "weight": 4.0, "days": [5]},   # competición
	],
	"emi": [
		{"place": "galeria", "slots": ["dia", "tarde"], "weight": 2.0},
		{"place": "plaza", "slots": ["tarde"], "weight": 2.0},
		{"place": AWAY, "slots": ["dia", "tarde"], "weight": 3.0},   # directos
	],
}


## Entradas de la rutina de `who` que valen para el día de la semana `dow` y la franja `slot`.
static func options(who: String, dow: int, slot: String) -> Array:
	return (ROUTINES.get(who, []) as Array).filter(func(e: Dictionary) -> bool:
		return slot in e.slots and (not e.has("days") or dow in e.days))


## Sitios del mapa a los que suele ir `who` (para el editor del mapa).
static func places(who: String) -> Array:
	var out := []
	for e: Dictionary in ROUTINES.get(who, []):
		if e.place != AWAY and not e.place in out:
			out.append(e.place)
	return out
