class_name Bitacora
extends RefCounted
## Registro de lo que pasa entre los personajes, en frases sencillas: quién siente
## qué, citas, parejas, rupturas, cuernos, celos, despecho... Solo al jugar con
## depuración (desde el editor de Godot): sale en la pestaña Salida. Las pruebas lo
## apagan. Ejemplo:
##   [Día 9 · tarde] Celos: Akane ve a Ren ligar con Yuna (su pareja). Aviso. Yuna le sigue el rollo.

static var on := OS.is_debug_build()

const DIMS := {"afecto": "afecto", "confianza": "confianza", "respeto": "respeto", "atraccion": "atracción",
	"miedo": "miedo", "asco": "asco", "resentimiento": "rencor"}


## Apunta una línea: `area` = de qué va (Celos, Pareja, Despecho...).
static func nota(area: String, text: String) -> void:
	if not on:
		return
	var slot: String = GameState.TIME_SLOTS[GameState.time_slot].name
	print("[Día %d · %s] %s: %s" % [GameState.day_number(), slot.to_lower(), area, text])


## Nombre de verdad (aunque Ren no le conozca todavía).
static func who(id: String) -> String:
	var n: String = CharacterDB.get_character(id).get("name", "")
	return n if n != "" else id.capitalize()


## Motivos de las rupturas (Romance.break_up), en cristiano.
const WHY := {"ren_deja": "Ren corta", "por_ren": "por Ren", "descuido": "Ren la tiene descuidada", "infiel": "cuernos de Ren",
	"frio": "se le ha enfriado", "celos": "celos", "desgaste": "desgaste", "por_otra": "por otra persona", "cuernos": "cuernos"}

## Cómo se lo toma cada carácter (Heartbreak, Jealousy), para leer.
const KIND := {"dependiente": "dependiente", "toxico": "tóxico", "agresivo": "agresivo", "frio": "frío",
	"orgulloso": "orgulloso", "territorial": "territorial", "yandere": "yandere", "inseguro": "inseguro",
	"competitivo": "competitivo", "controlador": "controlador", "expone": "lo expone"}


static func why(id: String) -> String:
	return WHY.get(id, id)


static func kind(id: String) -> String:
	return KIND.get(id, id)


## «afecto −3, rencor +6».
static func dims(deltas: Dictionary) -> String:
	var parts: Array[String] = []
	for dim: String in deltas:
		var v := float(deltas[dim])
		if absf(v) < 0.05:
			continue
		var n := snappedf(absf(v), 0.1)
		parts.append("%s %s%s" % [DIMS.get(dim, dim), "+" if v > 0.0 else "−", str(int(n)) if is_equal_approx(n, roundf(n)) else str(n)])
	return ", ".join(parts) if not parts.is_empty() else "nada"
