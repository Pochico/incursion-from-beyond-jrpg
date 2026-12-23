class_name Tagalong
extends RefCounted
## Gente que viene con alguien del grupo antes de ser del grupo: Yuna con Kenji
## (CharacterDB `brought_by`). Sin interfaz: WorldScreen._play_plan pregunta.
##
## En un plan con los dos, antes de empezar, quien la trae pregunta si puede venir
## (cue `<quien>_trae_<id>`) y responden los presentes: quien no la traga
## (`objector`: le aprecia menos de OBJECT_AFFINITY o está peleado con ella) dice
## que no; si no, Ren elige. Si viene, cuenta como presente; si no viene, no está
## y sus líneas no se dicen (GameState.scene_absent). Si quien la trae no está en
## el plan (un plan suyo) o el plan la pone `there_anyway`, está sin preguntar. Tras JOIN_TIMES veces seguidas sin pegas, ya es del
## grupo (`flag del_grupo:<id>`): desde entonces va como cualquiera y, si Ren no
## tiene su número, se lo pide ella (cue `<id>_pide_numero`). Un «no» vuelve a
## empezar la cuenta. Valores provisionales.

const JOIN_TIMES := 3
const OBJECT_AFFINITY := -10.0
const COUNT_FLAG := "traida:"
const GROUP_FLAG := "del_grupo:"
## Lo pone el diálogo si alguien (o Ren) dice que no.
const REFUSED_FLAG := "traer_no"

## Quien está preguntando ahora y quién se opone (para el diálogo).
static var current := ""
static var objector := ""


static func brought_by(id: String) -> String:
	return CharacterDB.get_character(id).get("brought_by", "")


## ¿Ya es del grupo? (quien no viene de la mano de nadie, siempre).
static func in_group(id: String) -> bool:
	return brought_by(id) == "" or bool(GameState.get_flag(GROUP_FLAG + id, false))


## Los de `cast` que aún vienen de la mano de alguien.
static func pending(cast: Array) -> Array:
	return cast.filter(func(c: String) -> bool: return not in_group(c))


## Quién de los presentes no quiere que venga ("" si nadie).
static func objector_among(id: String, present: Array) -> String:
	for p: String in present:
		if p == id or p == brought_by(id) or p == CharacterDB.PROTAGONIST:
			continue
		if NpcLife.feuding(p, id) or Lies.affinity(p, id) <= OBJECT_AFFINITY:
			return p
	return ""


## Viene sin pegas. Devuelve true si con esta ya es del grupo.
static func accept(id: String) -> bool:
	var n := int(GameState.get_flag(COUNT_FLAG + id, 0)) + 1
	GameState.set_flag(COUNT_FLAG + id, n)
	if n < JOIN_TIMES:
		return false
	GameState.set_flag(GROUP_FLAG + id)
	GameState.record("del_grupo", id, brought_by(id))
	return true


## Alguien ha dicho que no: la cuenta vuelve a empezar.
static func refuse(id: String) -> void:
	GameState.set_flag(COUNT_FLAG + id, 0)
