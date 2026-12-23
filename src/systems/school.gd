class_name School
extends RefCounted
## Las clases de entre semana: de lunes a viernes por la mañana, al llegar al
## instituto, hay clase con la profesora (escena del momento «clase» de
## profesora.dialogue) y pasa la franja (mañana → día). Así los días sin guion
## también avanzan, y al despertar se avisa del objetivo («Ve a clase»).
## Los días con guion (ChapterDB.GUIDED_DAYS) tienen sus propias clases. Un plan
## en el instituto por la mañana (Historia a primera, Matemáticas II) cuenta como
## la clase del día. Faltar no tiene consecuencias (por ahora).

const PLACE := "instituto"
const SLOT := "manana"
## Franja de después de la clase: los de clase se quedan en el instituto.
const AFTER_SLOT := "dia"
## Día en que Ren fue a clase por última vez.
const ATTENDED_FLAG := "clase_dia"
## Quién está en clase (reaccionan a las opciones de Ren).
const CAST: Array[String] = ["rika", "shiori", "kaito", "emi"]


## ¿Hay clase el día `day`? De lunes a viernes, salvo los días con guion.
static func is_school_day(day: int) -> bool:
	return (day - 1) % 7 < 5 and not ChapterDB.GUIDED_DAYS.has(day)


## ¿Le toca a Ren ir a clase ahora? (día lectivo, por la mañana y sin haber ido)
static func pending() -> bool:
	return is_school_day(GameState.day_number()) and GameState.slot_id() == SLOT \
			and int(GameState.get_flag(ATTENDED_FLAG, 0)) != GameState.day_number() \
			and GameState.story_step == ""


## ¿Empieza la clase al llegar a `location_id`? (los planes del sitio van antes)
static func class_at(location_id: String) -> bool:
	return location_id == PLACE and pending()


## Ren ha ido a clase hoy (la escena o un plan en el instituto por la mañana).
static func attend() -> void:
	GameState.set_flag(ATTENDED_FLAG, GameState.day_number())
	GameState.record("clase", CharacterDB.PROTAGONIST, "profesora")


## ¿Este plan es en el instituto en horario de clase? (cuenta como ir a clase)
static func is_class_plan(plan: Dictionary) -> bool:
	return plan.get("target", "") == PLACE and SLOT in plan.get("slots", [])


## Los de clase que conoce Ren (los presentes de la escena).
static func present() -> Array[String]:
	var out: Array[String] = []
	for id: String in CAST:
		if Acquaintance.is_known(id):
			out.append(id)
	return out


## ¿Ha ido Ren a clase hoy?
static func attended_today() -> bool:
	return int(GameState.get_flag(ATTENDED_FLAG, 0)) == GameState.day_number()


## ¿Está `id` en el instituto ahora, después de la clase? (al mediodía de un día
## de clase, haya ido Ren o no; LocationDB lo saca de su sitio de siempre y
## NpcLife no le hace quedar con nadie a esa hora)
static func staying(id: String) -> bool:
	return stays(id, GameState.day_number(), GameState.slot_id())


static func stays(id: String, day: int, slot: String) -> bool:
	return id in CAST and slot == AFTER_SLOT and is_school_day(day)
