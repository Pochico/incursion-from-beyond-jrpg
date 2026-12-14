class_name Quests
extends RefCounted
## Lo que lista la app Misiones del móvil, en dos apartados:
##   missions()  lo que hay que hacer: el objetivo del guion (paso en curso), ir a
##               clase (School) y la grieta (Pressure) mientras no hayan entrado.
##   plans()     los planes de hoy (Invites.agenda_entries): propuestos, aceptados
##               y los que ha propuesto Ren.
## Cada entrada: {title, detail}. Sin interfaz: la dibuja PhoneOverlay.


static func missions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var step := ChapterDB.step(GameState.story_step)
	if not step.is_empty():
		out.append({"title": step.objective, "detail": Idioma.f("Historia · %s", LocationDB.display_name(step.target))})
	if School.pending():
		out.append({"title": "Ve a clase", "detail": Idioma.f("%s · por la mañana", LocationDB.display_name(School.PLACE))})
	if GameState.phase_at_least(Pressure.PHASE) and not GameState.phase_at_least("exploracion_1"):
		var days := Pressure.LIMIT_DAYS - Pressure.days_since()
		out.append({"title": "Decidid si entráis en la grieta",
			"detail": "Colinas · %s" % ("hoy es el último día" if days <= 1 else Idioma.f("quedan %d días", days))})
	return out


static func plans() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in Invites.agenda_entries():
		out.append({"title": e.title, "detail": e.detail})
	return out


## App Agenda: los próximos `days` días desde hoy, cada uno con su cabecera
## («Hoy · Lunes 14 SEP») y lo que hay: clase (días lectivos), los planes
## (hoy, los de Invites.agenda_entries; después, los que Ren ha aceptado,
## propuesto o tiene sin contestar) o «Libre».
## [{header, entries: [{title, detail}]}]
static func agenda(days := 7) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var today := GameState.day_number()
	for k in days:
		var d := today + k
		var entries: Array[Dictionary] = []
		if School.is_school_day(d):
			var done := k == 0 and School.attended_today()
			entries.append({"title": "Clase", "detail": Idioma.f("%s · por la mañana", LocationDB.display_name(School.PLACE)) \
					+ (Idioma.t(" · ya has ido") if done else "")})
		if k == 0:
			entries.append_array(plans())
		else:
			for id: String in ChapterDB.all_ids():
				var p := ChapterDB.plan(id)
				if not p.has("day") or int(p.day) != d or GameState.get_flag(ChapterDB.PLAN_DONE + id):
					continue
				var status := ""
				if Invites.is_ren(id):
					if (p.get("cast", []) as Array).is_empty():
						continue
					status = Idioma.f("Tu plan con %s", Invites.guest_names(id))
				elif Invites.said_yes(id):
					status = "Has quedado"
				elif Invites.invited(id) and not Invites.answered(id):
					status = "Sin contestar"
				else:
					continue
				entries.append({"title": p.title, "detail": Idioma.t(status) + " · " + ChapterDB.plan_label(id).trim_prefix(String(p.title) + " · ")})
		out.append({"header": day_header(k), "entries": entries})
	return out


## «Hoy · Lunes 14 SEP», «Mañana · Martes 15 SEP» o «Jueves 17 SEP».
static func day_header(offset: int) -> String:
	var unix := Time.get_unix_time_from_datetime_dict({"year": GameState.date.year, "month": GameState.date.month,
		"day": GameState.date.day, "hour": 12, "minute": 0, "second": 0}) + offset * 86400
	var d := Time.get_datetime_dict_from_unix_time(unix)
	var text := "%s %d %s" % [Idioma.t(GameState.WEEKDAYS_LONG[d.weekday]), d.day, Idioma.t(GameState.MONTHS_SHORT[d.month - 1])]
	if offset == 0:
		return Idioma.f("Hoy · %s", text)
	if offset == 1:
		return Idioma.f("Mañana · %s", text)
	return text
