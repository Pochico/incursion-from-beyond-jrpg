class_name Acquaintance
extends RefCounted
## Gente que Ren no conoce todavía (Akane al principio, compañeros nuevos,
## vendedores…): los que tienen `stranger_name` en CharacterDB. Tres estados:
##
##   desconocido  sale con `stranger_name`; solo se le puede saludar
##                (cue `<id>_presentacion`). No sale en el móvil ni escribe.
##   presentado   ya sale su nombre y en «Relaciones» del móvil; charlas cortas
##                (cue `<id>_charla`; si no tiene, sus conversaciones de siempre)
##                y la opción de pedirle el número.
##   amigo        tiene su número: Contactos, mensajes y planes por el móvil.
##
## Pedir el número (`ask_number`): lo da si aprecia a Ren lo bastante para lo
## accesible que es (`gate(id, "numero")`, la ficha `access` movida un poco al azar
## en cada partida). Si dice que no (cue `<id>_numero_no` o `conocido_numero_no`),
## hasta mañana no se le puede volver a pedir. Si dice que sí, `<id>_amistad` o
## `conocido_amistad`.
##
## Quien no tiene `stranger_name` es amigo desde el principio (salvo los extras).
## El estado se guarda en `GameState.acquaintance` (id -> estado).

const STRANGER := "desconocido"
const INTRODUCED := "presentado"
const FRIEND := "amigo"

## Acciones del menú del personaje mientras no es amigo.
const GREET_ACTION := {"id": "talk", "label": "Saludar", "icon": "speech", "desc": "Presentarte."}
const CHAT_ACTION := {"id": "talk", "label": "Hablar", "icon": "speech", "desc": "Una charla corta."}
const BEFRIEND_ACTION := {"id": "befriend", "label": "Pedir el número", "icon": "people", "desc": "Haceros amigos e intercambiar contactos."}


static func state(id: String) -> String:
	# Los extras van con su nombre (sin `stranger_name`), pero Ren no les conoce hasta
	# que se los presentan (NpcLife.encounter) y nunca pasan de «presentado».
	if not CharacterDB.get_character(id).has("stranger_name") and not CharacterDB.is_extra(id):
		return FRIEND
	return GameState.acquaintance.get(id, STRANGER)


static func is_friend(id: String) -> bool:
	return state(id) == FRIEND


static func is_stranger(id: String) -> bool:
	return state(id) == STRANGER


## ¿Ren sabe quién es? (presentado o amigo): sale en «Relaciones» del móvil.
static func is_known(id: String) -> bool:
	return state(id) != STRANGER


## Los conocidos de `ids` (para «Relaciones»).
static func known(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		if is_known(id):
			out.append(id)
	return out


## Lo accesible que es `id` en esta partida: `kind` = "numero" | "pareja" (ver
## LifeDB.DEFAULT_ACCESS). La primera vez se sortea a partir de la ficha.
static func gate(id: String, kind: String) -> float:
	if not GameState.gates.has(id):
		var base: Dictionary = LifeDB.DEFAULT_ACCESS.duplicate()
		base.merge(CharacterDB.profile(id).get("access", {}), true)
		var g := {}
		for k: String in base:
			g[k] = float(base[k]) + randf_range(-LifeDB.GATE_JITTER, LifeDB.GATE_JITTER)
		GameState.gates[id] = g
	return float(GameState.gates[id].get(kind, 0.0))


## Cuánto quiere darle el número a Ren ahora (aprecio + ánimo).
static func number_score(id: String) -> float:
	var m := Social.mood(id)
	return Lies.affinity(id, CharacterDB.PROTAGONIST) + LifeDB.NUMBER_MOOD.get(m.id, 0.0) * m.intensity / 50.0


## Ren le pide el número: "si" (lo da), "no" (no le aprecia bastante) o
## "ya" (ya se lo pidió hoy y le dijo que no).
static func ask_number(id: String) -> String:
	if is_friend(id):
		return "si"
	if int(GameState.get_flag(LifeDB.NUMBER_ASKED_FLAG + id, 0)) == GameState.day_number():
		return "ya"
	if number_score(id) < gate(id, "numero"):
		GameState.set_flag(LifeDB.NUMBER_ASKED_FLAG + id, GameState.day_number())
		GameState.record("numero_no", CharacterDB.PROTAGONIST, id)
		return "no"
	return "si"   # quien llama hace `befriend` (después de la escena)


## Ren se presenta (o se lo presentan): desde ahora sale su nombre.
static func introduce(id: String) -> void:
	if state(id) == STRANGER:
		GameState.acquaintance[id] = INTRODUCED
		GameState.record("presentacion", CharacterDB.PROTAGONIST, id)


## Intercambian contactos: ya sale en el móvil y puede escribir y proponer planes.
static func befriend(id: String) -> void:
	if state(id) != FRIEND:
		GameState.acquaintance[id] = FRIEND
		GameState.record("amistad", CharacterDB.PROTAGONIST, id)


## Los amigos de `ids` (para las listas del móvil).
static func friends(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		if is_friend(id):
			out.append(id)
	return out


## Acciones del menú para alguien que no es amigo ([] si lo es).
static func menu_actions(id: String) -> Array:
	match state(id):
		STRANGER:
			return [GREET_ACTION]
		INTRODUCED:
			return [CHAT_ACTION, BEFRIEND_ACTION]
	return []


## Cue de la acción `action` con alguien que no es amigo ("" si es amigo).
## `answer` = lo que contestó al pedirle el número (ask_number).
static func cue_for(id: String, action: String, answer := "si") -> String:
	match state(id):
		STRANGER:
			return id + "_presentacion"
		INTRODUCED:
			if action != "befriend":
				return id + "_charla"
			return id + {"si": "_amistad", "no": "_numero_no", "ya": "_numero_ya"}[answer]
	return ""


## ¿Charla corta (cue `<id>_charla` o la genérica)? Quien no tiene una propia y ya
## tiene conversaciones (Yuna) habla con las suyas aunque Ren no tenga su número.
static func short_talk(id: String) -> bool:
	return state(id) == STRANGER or Story.has_cue(id + "_charla") \
			or not CharacterDB.profile(id).has("reactions")
