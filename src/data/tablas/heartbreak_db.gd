class_name HeartbreakDB
extends RefCounted
## Cómo lleva cada uno el desamor (Heartbreak): cuántos cuernos aguanta, si suplica,
## si se calla, si escribe, si pide volver o si se lía con otro por despecho. Cada
## personaje tiene su carácter en la ficha (`citas.desamor`, que puede cambiar con
## el ánimo: {"default": "frio", "triste": "dependiente"}). Valores provisionales.
##
## Caracteres:
## - dependiente: no acepta que le dejen; suplica, escribe, pide volver y perdona
##   mucho (aunque cada vez duele más).
## - toxico: culpa, chantaje y celos; escribe para hacer daño, pide volver y perdona
##   para cobrárselo después.
## - agresivo: estalla; un par de días sin hablarte, un mensaje fuerte y bronca.
## - frio: corta en seco; días sin hablarte, ni un mensaje y no perdona.
## - orgulloso: hace como que le da igual; un día sin hablarte y se lía con otra
##   persona por despecho, a ser posible delante.

const KINDS: Array[String] = ["dependiente", "toxico", "agresivo", "frio", "orgulloso"]

## Días que dura el despecho después de que Ren le deje (luego se le pasa: queda ex).
const DAYS := 7

## Por carácter:
## - cheats: cuernos de Ren (citas con otra que descubre) que hacen que le deje;
##   también cuántos líos de su pareja aguanta antes de dejarla (perdona cheats − 1).
## - trust_floor: con la confianza en Ren por debajo de esto, le deja.
## - silence: días sin querer hablar con Ren después de que le deje.
## - texts: días en que le escribe por su cuenta (cada mañana, con `text_chance`).
## - back_day: a partir de qué día pide volver (0 = nunca).
## - rebound: probabilidad cada mañana de liarse con otra persona por despecho.
const STYLES := {
	"dependiente": {"cheats": 3, "trust_floor": -30.0, "silence": 0, "texts": 4, "text_chance": 0.8, "back_day": 2, "rebound": 0.0},
	"toxico": {"cheats": 3, "trust_floor": -20.0, "silence": 0, "texts": 5, "text_chance": 0.6, "back_day": 3, "rebound": 0.15},
	"agresivo": {"cheats": 2, "trust_floor": 0.0, "silence": 2, "texts": 1, "text_chance": 1.0, "back_day": 0, "rebound": 0.0},
	"frio": {"cheats": 1, "trust_floor": 0.0, "silence": 3, "texts": 0, "text_chance": 0.0, "back_day": 0, "rebound": 0.0},
	"orgulloso": {"cheats": 1, "trust_floor": 0.0, "silence": 1, "texts": 0, "text_chance": 0.0, "back_day": 0, "rebound": 0.5},
}
## Sin carácter en la ficha: lo de siempre (dos cuernos y la deja; no hace nada más).
const NONE := {"cheats": 2, "trust_floor": 0.0, "silence": 0, "texts": 0, "text_chance": 0.0, "back_day": 0, "rebound": 0.0}

## Rebote: se lía con alguien que conoce, le atrae y le tiene al menos este afecto
## (menos de lo que pide una pareja normal, Bonds.COUPLE_MIN: es despecho).
const REBOUND_AFFECTION := 30.0

## Un lío perdonado entre otros (Fidelity): alguien se lo cuenta a Ren (%s = quien
## engaña, %s = su pareja, que le perdona).
const FORGIVEN_NEWS: Array[String] = [
	"¿Te has enterado? %s le puso los cuernos a %s. Y siguen juntos. Flipa.",
	"Lo de %s ya lo sabe %s. Y le ha perdonado. Yo no lo entiendo, la verdad.",
]


## Datos del carácter `kind` ("" o desconocido → NONE).
static func style(kind: String) -> Dictionary:
	return STYLES.get(kind, NONE)
