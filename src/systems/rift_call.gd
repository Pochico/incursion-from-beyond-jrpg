class_name RiftCall
## Avisar al equipo antes de entrar en la grieta: desde la ubicación de la grieta
## (Colinas con `rift`), Ren escribe por el móvil a quien quiere que venga
## (chat → «Avisar: vente a la grieta», cue `grieta_aviso_<id>` o `grieta_aviso`).
## Los avisados de esta franja son el equipo con el que entra desde «La grieta»
## (`grieta_mirar` lo pregunta con `Story.rift_called` / `Story.rift_team`).
## El aviso vale solo para el día y la franja en que se manda. Los avisados están
## en la grieta (Schedule los pone allí: se les ve llegar) y en ningún otro sitio.
## Quien está ocupado (plan, salida o clase: Schedule.busy) no puede venir y lo
## dice (cue `grieta_aviso_ocupado`); no cuenta como avisado.

const FLAG := "grieta_avisados"   ## {"when": "día:franja", "who": [ids], "place": id}
const BUSY_CUE := "grieta_aviso_ocupado"

## Por qué no ha podido venir el último al que se avisó ("" si viene).
static var busy_reason := ""


static func _now() -> String:
	return "%d:%d" % [GameState.day_number(), GameState.time_slot]


static func at_rift() -> bool:
	return LocationDB.get_location(GameState.location_id).get("rift", false)


## Los avisados de ahora (vacío si el aviso era de otra franja).
static func called() -> Array:
	var v: Variant = GameState.get_flag(FLAG, {})
	if not v is Dictionary or v.get("when", "") != _now():
		return []
	return (v.get("who", []) as Array).duplicate()


## Dónde está la grieta a la que se ha avisado (la ubicación de Ren al avisar).
static func place() -> String:
	var v: Variant = GameState.get_flag(FLAG, {})
	return (v as Dictionary).get("place", GameState.location_id) if v is Dictionary else GameState.location_id


## ¿Puede Ren avisar a `who` ahora? (otra cosa es que pueda venir: `call_member`)
static func can_call(who: String) -> bool:
	if not at_rift() or not who in ChapterDB.EXPEDITION or not Acquaintance.is_friend(who):
		return false
	var c := called()
	return not who in c and c.size() < ChapterDB.EXPEDITION_SIZE


## Avisa a `who` y devuelve su conversación de móvil. Si está ocupado, no viene
## (`busy_reason`, cue BUSY_CUE); si no, queda apuntado y va a la grieta.
static func call_member(who: String) -> Dictionary:
	busy_reason = Schedule.busy(who)
	if busy_reason != "":
		return Story.cue(BUSY_CUE)
	var c := called()
	c.append(who)
	GameState.set_flag(FLAG, {"when": _now(), "who": c, "place": GameState.location_id})
	var own := "grieta_aviso_" + who
	return Story.cue(own if Story.has_cue(own) else "grieta_aviso")


## Ya dentro: el aviso no sirve para otra vez.
static func clear() -> void:
	GameState.flags.erase(FLAG)


## «Kenji y Rika», «Kenji, Rika y Yuna».
static func team_names() -> String:
	var names: Array = called().map(func(w: String) -> String: return CharacterDB.display_name(w))
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, names.size() - 1)) + " y " + names[-1]
