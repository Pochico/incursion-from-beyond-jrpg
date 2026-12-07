class_name DayCycle
extends RefCounted
## El paso del tiempo y lo que pasa con él, en orden y sin interfaz. Las pantallas
## solo animan lo que devuelve (fundidos, reloj, avisos, escenas):
##
##   pass_slot()     una actividad hecha: franja siguiente, plantones y mensajes nuevos
##   messages()      plantones de planes aceptados y mensajes que tocan a esta hora
##   wake_up()       se duerme hasta mañana: día nuevo, presión de la grieta, capturador
##   morning_news()  ya despierto: noticias que corren, planes de los demás sin Ren,
##                   relaciones entre los demás,
##                   secretos descubiertos y la pareja de Ren (que puede dejarle)
##
## Orden de la mañana (importa: lo que se cuenta hoy se sabe mañana):
##   wake_up: GameState.wake_up_next_day → Pressure.on_new_day → Capture.on_new_day
##   morning_news: RelationEvents.morning → NpcLife.morning → Bonds.morning → Lies.morning
##                 → Romance.morning


## Pasa a la franja siguiente. Si era de noche empieza el día siguiente, pero sin la
## mañana (para eso, wake_up): devuelve {new_day: true}. Si no, {new_day: false,
## senders: quién ha escrito}.
static func pass_slot() -> Dictionary:
	if GameState.advance_slot():
		return {"new_day": true, "senders": [] as Array[String]}
	return {"new_day": false, "senders": messages()}


## Plantones de planes aceptados y mensajes que tocan a esta hora (Invites).
## Devuelve quién ha escrito, sin repetir.
static func messages() -> Array[String]:
	var senders := Invites.check_missed()
	for who in Invites.deliver_due():
		if not senders.has(who):
			senders.append(who)
	return senders


## Ren duerme hasta la mañana siguiente. Devuelve:
##   repaired_by    quién le devuelve el capturador arreglado ("" si nadie)
##   guided         cue del despertar si hoy es un día con guion (ChapterDB.GUIDED_DAYS;
##                  empieza su paso), o ""
##   morning        escena de la mañana de hoy ({cue, npc} de ChapterDB.MORNINGS, o {})
##   forced_rift    hoy es el día límite de la grieta: entran sí o sí
static func wake_up() -> Dictionary:
	GameState.wake_up_next_day()
	Pressure.on_new_day()
	var repaired_by := Capture.on_new_day()
	var morning: Dictionary = ChapterDB.MORNINGS.get(GameState.day_number(), {})
	if not morning.is_empty() and not Story.has_cue(morning.cue):
		morning = {}
	var guided: Dictionary = ChapterDB.GUIDED_DAYS.get(GameState.day_number(), {})
	if not guided.is_empty():
		GameState.story_step = guided.step
	return {"repaired_by": repaired_by, "guided": guided.get("cue", ""), "morning": morning,
		"forced_rift": Pressure.forced_today()}


## Ya despierto: lo que ha pasado durante la noche. Devuelve:
##   life         planes de ayer entre los demás, gente nueva, peleas (NpcLife.morning)
##   bonds        sucesos entre los demás (Bonds.morning)
##   found        secretos de Ren descubiertos (Lies.morning)
##   dumped_by    quién deja a Ren hoy ("" si nadie) y `why`, el motivo
static func morning_news() -> Dictionary:
	RelationEvents.morning()   # antes: lo de esta mañana se cuenta mañana
	var life := NpcLife.morning()
	var bonds := Bonds.morning()
	var found := Lies.morning()
	var partner := Romance.ren_partner()
	var why := Romance.morning()
	return {"life": life, "bonds": bonds, "found": found, "dumped_by": partner if why != "" else "", "why": why}
