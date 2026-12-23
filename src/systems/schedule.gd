class_name Schedule
extends RefCounted
## Dónde está cada personaje en cada franja. Sin interfaz: LocationDB.cast pregunta
## quién está en un sitio y RiftCall si alguien puede venir. Nadie está en dos
## sitios a la vez: cada uno tiene una sola respuesta por día y franja.
##
## Por orden, gana lo primero que haya:
## 1. `grieta`: Ren le ha avisado para entrar en la grieta (RiftCall) → la grieta.
## 2. `plan`: un plan del guion o de Ren a esa hora (Invites.busy_with) → su sitio.
## 3. `salida`: un plan con otros sin Ren (NpcLife, GameState.outings) → su sitio.
## 4. `clase`: mañana de día lectivo (ScheduleDB.STUDENTS) → en clase, fuera del
##    mapa; al mediodía los de la clase de Ren se quedan en el instituto (School).
## 5. `rutina`: su agenda de la semana (ScheduleDB.ROUTINES), sorteada una vez por
##    semana y estable (misma semilla) → un sitio o "" (en casa / por ahí).
## Quien no tiene agenda (el dependiente del Pidl) sigue con el `cast` de LocationDB.

const RIFT := "grieta"
const PLAN := "plan"
const OUTING := "salida"
const CLASS := "clase"
const AFTER_CLASS := "despues_clase"
const ROUTINE := "rutina"
## Motivos que atan a alguien a un sitio (no se le puede llamar para otra cosa).
const COMMITTED: Array[String] = [RIFT, PLAN, OUTING, CLASS]

static var _weeks: Dictionary = {}   # "who|semana" -> [ {franja: sitio} × 7 ]


## Los que tienen agenda: el grupo, los compañeros de clase y los extras.
static func people() -> Array[String]:
	return NpcLife.cast()


static func has_schedule(who: String) -> bool:
	return who in people()


## Dónde está `who` (id de LocationDB o "" si no está en el mapa). Por defecto, ahora.
static func where(who: String, day: int = -1, slot: String = "") -> String:
	return locate(who, day, slot).place


## Por qué está donde está (RIFT, PLAN, OUTING, CLASS, AFTER_CLASS, ROUTINE).
static func why(who: String, day: int = -1, slot: String = "") -> String:
	return locate(who, day, slot).why


## ¿Está ocupado (no puede venir a otra cosa)? Devuelve el motivo o "".
static func busy(who: String, day: int = -1, slot: String = "") -> String:
	var r: String = locate(who, day, slot).why
	return r if r in COMMITTED else ""


## {place, why} de `who` en (`day`, `slot`).
static func locate(who: String, day: int = -1, slot: String = "") -> Dictionary:
	var now := day < 0 or (day == GameState.day_number() and (slot == "" or slot == GameState.slot_id()))
	if day < 0:
		day = GameState.day_number()
	if slot == "":
		slot = GameState.slot_id()
	if now and who in RiftCall.called():
		return {"place": RiftCall.place(), "why": RIFT}
	var plan_id := Invites.busy_with(who, day, slot)
	if plan_id != "":
		return {"place": _open(ChapterDB.plan(plan_id).get("target", "")), "why": PLAN}
	if day == GameState.day_number():
		NpcLife.today()   # que estén sorteados los planes de hoy
	for o: Dictionary in GameState.outings:
		if int(o.day) == day and o.slot == slot and who in o.who:
			return {"place": o.place, "why": OUTING}
	if who in ScheduleDB.STUDENTS and slot == School.SLOT and School.is_school_day(day):
		return {"place": ScheduleDB.AWAY, "why": CLASS}
	if School.stays(who, day, slot):
		return {"place": School.PLACE, "why": AFTER_CLASS}
	return {"place": _open(routine(who, day, slot)), "why": ROUTINE}


## Lo que dice su agenda de la semana para ese día y franja (sin planes ni clase).
static func routine(who: String, day: int, slot: String) -> String:
	var dow := (day - 1) % 7
	return week(who, (day - 1) / 7)[dow].get(slot, ScheduleDB.AWAY)


## Agenda de la semana `w` (0 = la del día 1): 7 días (de lunes a domingo) con
## {franja: sitio}. Se sortea una vez con una semilla fija por persona y semana.
static func week(who: String, w: int) -> Array:
	var key := "%s|%d" % [who, w]
	if _weeks.has(key):
		return _weeks[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("agenda|%s|%d|%s" % [who, w, str(GameState.start_date)])
	var days := []
	for dow in 7:
		var cells := {}
		for s: Dictionary in GameState.TIME_SLOTS:
			cells[s.id] = _pick(rng, ScheduleDB.options(who, dow, s.id), float(ScheduleDB.HOME_WEIGHT.get(s.id, 1.0)))
		days.append(cells)
	_weeks[key] = days
	return days


## Olvida las agendas sorteadas (al cargar otra partida o en las pruebas).
static func reset() -> void:
	_weeks.clear()


static func _pick(rng: RandomNumberGenerator, options: Array, home: float) -> String:
	var total := home
	for e: Dictionary in options:
		total += float(e.weight)
	var r: float = rng.randf() * total
	for e: Dictionary in options:
		r -= float(e.weight)
		if r < 0.0:
			return e.place
	return ScheduleDB.AWAY


## Un sitio que aún no está abierto (fase de la historia) cuenta como fuera del mapa.
static func _open(place: String) -> String:
	if place == "":
		return ""
	var loc := LocationDB.get_location(place)
	if loc.is_empty() or not GameState.phase_at_least(loc.get("unlock_phase", GameState.PHASES[0])) \
			or (loc.has("cast_phase") and not GameState.phase_at_least(loc.cast_phase)):
		return ""
	return place


## Quién está ahora en `location_id` por su agenda: primero los que tienen algo ahí
## (grieta, plan, salida) y después los demás.
static func here(location_id: String) -> Array[String]:
	var fixed: Array[String] = []
	var rest: Array[String] = []
	for who: String in people():
		var r: Dictionary = locate(who)
		if r.place != location_id:
			continue
		if r.why in [RIFT, PLAN, OUTING]:
			fixed.append(who)
		else:
			rest.append(who)
	return fixed + rest
