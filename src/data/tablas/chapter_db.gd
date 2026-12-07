class_name ChapterDB
extends RefCounted
## Guion del capítulo 1: los pasos de los días con guion y los planes de los demás.
##
## Cada paso tiene un objetivo (se avisa con un toast), un destino y las escenas
## que se reproducen al llegar. Mientras hay un paso activo
## (`GameState.story_step`), solo se puede viajar al destino, no aparecen
## personajes sueltos por el mapa y no hay combates.
##
## Escenas: {cue, npc} = conversación con `npc` a la derecha (y quien hable se
## turna en ese retrato); {cue, black = true} = narración sobre negro.
## `cast` = quién está en la escena: son los que reaccionan a las opciones de Ren.
## `advance_time` = al terminar pasa a la franja siguiente del día (es una actividad).
## `end_day` = al terminar, Ren se duerme y empieza el día siguiente.

## Días con guion (pasos obligatorios): Ren despierta con su propia escena (en vez
## de la intro de rutina) y empieza el paso `step`. El 1 es la vuelta a clase tras el
## verano (lunes 7 de septiembre); el 8, el lunes siguiente, en el que Kenji le
## presenta a Yuna (los cues `dia1_*` son de ese día: se llaman así de antes).
const GUIDED_DAYS := {
	1: {"cue": "vuelta_despertar", "step": "vuelta_instituto"},
	8: {"cue": "dia1_despertar", "step": "dia1_instituto"},
}
const START_CUE: String = GUIDED_DAYS[1].cue
const FIRST_STEP: String = GUIDED_DAYS[1].step

## Los datos del capítulo viven en src/data/capitulo1/ (un archivo por tema);
## aquí se exponen con los nombres de siempre.
const STEPS := Chapter1Steps.STEPS
const PLANS := Chapter1Plans.PLANS
const REN_ACTIVITIES := Chapter1Plans.REN_ACTIVITIES
const REN_MISSED_TEXT := Chapter1Plans.REN_MISSED_TEXT
const BEATS := Chapter1Beats.BEATS
const MORNINGS := Chapter1Messages.MORNINGS
const MESSAGES := Chapter1Messages.MESSAGES


static func step(id: String) -> Dictionary:
	return STEPS.get(id, {})


## La grieta (fase 6): quién puede entrar con Ren (los que ya conoce; Akane no) y
## cuántos como mucho (el grupo es de 4 contando a Ren). Mapa en
## src/data/contenido/mazmorras/<RIFT_MAP>.json.
const EXPEDITION: Array[String] = ["rika", "yuna", "kenji", "shiori"]
const EXPEDITION_SIZE := 3
const RIFT_MAP := "grieta"


const PLAN_DONE := "plan_hecho:"
const PLAN_INVITED := "plan_invitado:"
## Día en que se hizo un plan (lo pone WorldScreen._play_plan): para `after_plan`.
const PLAN_DAY := "plan_dia:"


static func plan(id: String) -> Dictionary:
	if id.begins_with(Invites.REN_PREFIX):
		return Invites.ren_plan(id)
	return PLANS.get(id, {})


## Todos los planes: los del guion y los que ha propuesto Ren.
static func all_ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(PLANS.keys())
	for id: String in GameState.ren_plans:
		out.append(id)
	return out


## ¿Se puede hacer hoy el plan `id`? (día, fase y que no esté hecho; la franja aparte)
static func plan_available(id: String) -> bool:
	var p := plan(id)
	if p.is_empty() or GameState.get_flag(PLAN_DONE + id) or GameState.story_step != "":
		return false
	if p.has("day") and GameState.day_number() != int(p.day):
		return false
	if p.has("phase") and not GameState.phase_at_least(p.phase):
		return false
	if p.has("before_phase") and GameState.phase_at_least(p.before_phase):
		return false
	if p.get("ren", false) and p.cast.is_empty():
		return false   # plan de Ren al que nadie ha dicho que sí
	if p.has("invite") and not Acquaintance.is_friend(p.invite.from):
		return false   # quien no tiene el número de Ren no le invita
	if p.has("min_day") and GameState.day_number() < int(p.min_day):
		return false
	# Solo después de haber hecho otro plan (y no el mismo día: hay que dormir entre medias).
	if p.has("after_plan"):
		if not GameState.get_flag(PLAN_DONE + p.after_plan):
			return false
		if int(GameState.get_flag(PLAN_DAY + p.after_plan, 0)) >= GameState.day_number():
			return false
	if p.has("days_after_phase"):
		var since: int = int(GameState.get_flag(GameState.PHASE_DAY + p.phase, 0))
		if GameState.day_number() - since < int(p.days_after_phase):
			return false
	return true


static func plan_in_slot(id: String, slot: String) -> bool:
	var slots: Array = plan(id).get("slots", [])
	return slot in slots if not slots.is_empty() else slot != "noche"


## Planes que quedan hoy (aún se puede llegar a su franja).
static func plans_today() -> Array[String]:
	var out: Array[String] = []
	for id: String in all_ids():
		if not plan_available(id):
			continue
		var slots: Array = plan(id).get("slots", [])
		var later := slots.is_empty()
		for s: String in slots:
			if GameState.TIME_SLOTS.map(func(t: Dictionary) -> String: return t.id).find(s) >= GameState.time_slot:
				later = true
		if later:
			out.append(id)
	return out


## Plan que empieza al llegar ahora a `location_id` ("" si no hay).
static func plan_at(location_id: String) -> String:
	for id: String in all_ids():
		if plan(id).target == location_id and plan_available(id) and plan_in_slot(id, GameState.slot_id()):
			return id
	return ""


## «Bowls (tarde)»: para el aviso de planes del día.
static func plan_label(id: String) -> String:
	var p := plan(id)
	var slots: Array = p.get("slots", [])
	var names: Array = slots.map(func(s: String) -> String:
		for t: Dictionary in GameState.TIME_SLOTS:
			if t.id == s:
				return String(t.name).to_lower()
		return s)
	var where := LocationDB.display_name(p.target)
	return "%s · %s%s" % [p.title, where, (" (%s)" % ", ".join(names)) if not names.is_empty() else ""]
