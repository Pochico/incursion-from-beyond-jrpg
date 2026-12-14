class_name Capture
extends RefCounted
## Dispositivo de captura (capítulo 1, fase 8). Se encuentra en la grieta.
##
## Una carga: en combate, «Capturar» la gasta salga bien o mal (`spend`), y
## queda descargado hasta repararlo. Reparar:
##  - en casa (`repair_home`): REPAIR_HOME yenes y una franja del día;
##  - pidiéndoselo a alguien del grupo (`ask_repair`): el doble, sin gastar tiempo
##    de Ren; está listo a la mañana siguiente (`on_new_day`).
## Probabilidad (`chance`): según los PV que le queden a la criatura; los jefes
## no se pueden capturar. Valores provisionales [PROPUESTA].
##
## Estado en GameState: `capturer` {charged, ready_day, by} y `captured`
## [{id, day}]. La primera captura deja el flag FIRST_SCENE: en la grieta, la
## escena (cue `primera_captura`: la criatura habla y pide clemencia) sale nada
## más acabar el combate y el grupo la deja en la sala de la terminal
## (`leave_captive`, flag CAPTIVE_FLAG) hasta la siguiente incursión, en la que
## la interrogarán (cue `cautivo_interrogar`). Fuera de la grieta, la escena sale
## al volver a la calle (WorldShops.first_capture_scene).

const ITEM := "capturador"
const REPAIR_HOME := 3000
const REPAIR_FRIEND := REPAIR_HOME * 2
## Probabilidad con los PV llenos y extra con la criatura casi muerta.
const BASE_CHANCE := 0.15
const LOW_PV_BONUS := 0.75
## Las de tier 2 o más se resisten más.
const STRONG_TIER_MULT := 0.7
const FIRST_SCENE := "primera_captura_pendiente"
## Dónde dejaron a la criatura: {id, map, level, cell: [x, y], day}.
const CAPTIVE_FLAG := "criatura_cautiva"


static func has_device() -> bool:
	return GameState.item_count(ITEM) > 0


static func charged() -> bool:
	return has_device() and GameState.capturer.get("charged", false)


## ¿Lo tiene, descargado y sin reparación en marcha?
static func needs_repair() -> bool:
	return has_device() and not charged() and int(GameState.capturer.get("ready_day", 0)) == 0


## Recién encontrado: viene cargado.
static func on_found() -> void:
	GameState.capturer = {"charged": true, "ready_day": 0, "by": ""}


## Probabilidad de capturar a un luchador de Battle (0 si no se puede).
static func chance(f: Dictionary) -> float:
	if f.get("boss", false) or f.get("pv", 0) <= 0:
		return 0.0
	var lost := 1.0 - float(f.pv) / maxf(float(f.pv_max), 1.0)
	var p := BASE_CHANCE + LOW_PV_BONUS * lost
	if int(f.get("tier", 1)) >= 2:
		p *= STRONG_TIER_MULT
	return clampf(p, 0.05, 0.95)


static func spend() -> void:
	GameState.capturer.charged = false


## Guarda la criatura capturada. La primera vez, deja pendiente su escena.
static func add(enemy_id: String) -> void:
	if GameState.captured.is_empty():
		GameState.set_flag(FIRST_SCENE, enemy_id)
	GameState.captured.append({"id": enemy_id, "day": GameState.day_number()})


## Criatura de la escena de la primera captura ("" si no toca).
static func pending_scene() -> String:
	var v: Variant = GameState.get_flag(FIRST_SCENE, "")
	return v if v is String else ""


static func scene_done() -> void:
	GameState.flags.erase(FIRST_SCENE)
	GameState.set_flag("primera_captura_vista")


## La criatura capturada se queda en `map`, planta `level`, casilla `cell`.
static func leave_captive(enemy_id: String, map_id: String, level: int, cell: Vector2i) -> void:
	GameState.set_flag(CAPTIVE_FLAG, {"id": enemy_id, "map": map_id, "level": level,
			"cell": [cell.x, cell.y], "day": GameState.day_number()})


## La criatura que dejaron en `map_id` ({} si ninguna).
static func captive_in(map_id: String) -> Dictionary:
	var v: Variant = GameState.get_flag(CAPTIVE_FLAG, {})
	return v if v is Dictionary and v.get("map", "") == map_id else {}


## Reparación en casa. Devuelve un problema ("" si se ha hecho).
static func repair_home() -> String:
	if GameState.money < REPAIR_HOME:
		return Idioma.f("No tienes bastante dinero (¥ %s).", UIStyle.format_money(REPAIR_HOME))
	GameState.money -= REPAIR_HOME
	GameState.capturer.charged = true
	return ""


## Se lo das a `who` para que lo lleve a reparar: listo mañana por la mañana.
static func ask_repair(who: String) -> String:
	if GameState.money < REPAIR_FRIEND:
		return Idioma.f("No tienes bastante dinero (¥ %s).", UIStyle.format_money(REPAIR_FRIEND))
	GameState.money -= REPAIR_FRIEND
	GameState.capturer.ready_day = GameState.day_number() + 1
	GameState.capturer.by = who
	return ""


## Cada mañana: si alguien lo tenía y ya es el día, lo devuelve cargado.
## Devuelve quién ("" si nadie).
static func on_new_day() -> String:
	var ready := int(GameState.capturer.get("ready_day", 0))
	if ready == 0 or GameState.day_number() < ready:
		return ""
	var who: String = GameState.capturer.get("by", "")
	GameState.capturer = {"charged": true, "ready_day": 0, "by": ""}
	return who


## Quién puede llevarlo a reparar: los del grupo que ya son amigos.
static func can_repair(who: String) -> bool:
	return needs_repair() and who in ChapterDB.EXPEDITION and Acquaintance.is_friend(who)
