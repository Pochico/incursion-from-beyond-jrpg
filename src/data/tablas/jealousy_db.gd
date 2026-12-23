class_name JealousyDB
extends RefCounted
## Celos al ver ligar a su pareja (Jealousy): cómo reacciona cada uno. El carácter
## va en la ficha (`citas.celos`, por ánimo como `desamor`). Valores provisionales.
##
## Caracteres:
## - territorial: marca territorio de primeras (se acerca, rodea con el brazo, «¿de
##   qué habláis?», pasivo-agresiva); si es descarado, manda a la mierda a quien
##   liga y a su pareja si le sigue el rollo. (Akane)
## - yandere: dulce y un poco inquietante; no deja a nadie, se aferra. (Yuna)
## - inseguro: bromas que duelen, se calla y se viene abajo. (Kenji)
## - competitivo: se mete en medio, se luce y si hace falta liga con otro delante. (Rika)
## - frio: mira, se aparta y corta. (Shiori)
## - controlador: interrumpe y se lleva a su pareja. (Kaito)
## - expone: lo dice en voz alta delante de todos y saca el móvil. (Emi)

const KINDS: Array[String] = ["territorial", "yandere", "inseguro", "competitivo", "frio", "controlador", "expone"]
## Sin carácter en la ficha (los extras).
const DEFAULT := "territorial"

## Nivel: la primera vez del día que lo ve, aviso; a partir de la segunda, descarado.
const BLATANT_FROM := 2

## Quien recibe la caña le sigue el rollo si le atrae Ren al menos esto (y, si es
## fiel, mucho más) y le tiene algo de afecto.
const FOLLOW_ATTRACTION := 30.0
const FOLLOW_ATTRACTION_FAITHFUL := 60.0
const FOLLOW_AFFECTION := 25.0

## Costes base (lo que siente quien lo ve). `ren`: hacia quien liga (o hacia Ren si
## es su pareja). `pareja`: hacia su pareja, si sigue el rollo. `rival`: hacia la
## otra persona, si la pareja que liga es Ren y le siguen el rollo.
const COSTS := {
	"aviso": {
		"ren": {"afecto": -2.0, "resentimiento": 4.0},
		"pareja": {"confianza": -4.0, "resentimiento": 2.0},
		"rival": {"resentimiento": 5.0},
	},
	"descarado": {
		"ren": {"afecto": -6.0, "respeto": -4.0, "resentimiento": 12.0},
		"pareja": {"afecto": -10.0, "confianza": -12.0, "resentimiento": 8.0},
		"rival": {"afecto": -5.0, "resentimiento": 14.0},
	},
}

## Por carácter: multiplicadores de los costes, probabilidad de dejar a su pareja si
## es descarado y le sigue el rollo, y ánimo en que se queda.
const STYLES := {
	"territorial": {"ren": 1.5, "pareja": 1.0, "rival": 1.5, "breakup": 0.4, "mood": "irritado"},
	"yandere": {"ren": 1.2, "pareja": 0.5, "rival": 2.0, "breakup": 0.0, "mood": "ansioso"},
	"inseguro": {"ren": 0.5, "pareja": 1.0, "rival": 0.8, "breakup": 0.1, "mood": "triste"},
	"competitivo": {"ren": 1.0, "pareja": 1.0, "rival": 1.2, "breakup": 0.3, "mood": "irritado"},
	"frio": {"ren": 1.0, "pareja": 1.5, "rival": 0.5, "breakup": 0.5, "mood": "triste"},
	"controlador": {"ren": 1.0, "pareja": 1.2, "rival": 1.0, "breakup": 0.2, "mood": "irritado"},
	"expone": {"ren": 1.3, "pareja": 1.0, "rival": 1.3, "breakup": 0.3, "mood": "irritado"},
}

## Si no estaba delante: alguien que lo vio se lo cuenta al día siguiente si le
## aprecia más que a Ren por este margen (afinidad de Lies). Cuesta como un aviso.
const TELL_MARGIN := 10.0


static func style(kind: String) -> Dictionary:
	return STYLES.get(kind, STYLES[DEFAULT])
