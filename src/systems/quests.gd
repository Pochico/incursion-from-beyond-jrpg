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
