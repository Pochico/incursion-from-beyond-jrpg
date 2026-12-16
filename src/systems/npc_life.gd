class_name NpcLife
extends RefCounted
## La vida de los demás sin Ren: quedan entre ellos, conocen a gente que Ren no
## conoce, hablan cada uno a su manera y eso les acerca o les separa. Sin interfaz:
## WorldScreen la nota en quién está dónde (LocationDB.cast) y en los mensajes.
## Datos y valores provisionales en LifeDB.
##
## - Conocidos: `GameState.npc_known` («a|b» -> día). Solo se tratan (planes,
##   roces de Bonds, parejas) los que se conocen. Se conoce gente en los planes:
##   el que organiza a veces se trae a un amigo que el resto no conoce.
## - Planes sin Ren: cada día se hacen unos cuantos (`GameState.outings`:
##   {day, slot, activity, place, who}); quien está en uno no está en otro sitio a
##   esa hora (LocationDB.cast). Si Ren llega al sitio, los ve allí. Al día
##   siguiente se resuelven: en cada intervención alguien dice algo con un estilo
##   según su carácter y ánimo (LifeDB.LINE_STYLES) y los demás reaccionan según su
##   ficha (Social.on_line), más la afinidad de carácter (`likes_in_people`), lo
##   bien que se lo pasan (`likes`) y alguna chispa (según `attracted_to`).
## - Peleas (`GameState.feuds`): si el resentimiento o el afecto entre dos llega
##   al límite, no quieren estar en el mismo sitio ni quedar juntos (ni en los
##   planes de Ren). Se les pasa con los días. Indicador `pelea_<id>` = el otro.
## - Si Ren queda con alguien a la hora de uno de estos planes, va con Ren (leave).

const FEUD_FLAG := "pelea_"
const PLANNED_FLAG := "salidas_dia"

static var _rng := RandomNumberGenerator.new()


# --- Quién ---------------------------------------------------------------------------

## Todos los que entran en esta vida: los del grupo, los compañeros de clase y los
## amigos de sus amigos.
static func cast() -> Array[String]:
	var out: Array[String] = []
	out.assign(LifeDB.PLANNERS + LifeDB.EXTRAS)
	return out


static func key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func initial_known() -> Dictionary:
	var out := {}
	for pair: Array in LifeDB.KNOWN_AT_START:
		out[key(pair[0], pair[1])] = 0
	return out


static func knows(a: String, b: String) -> bool:
	return GameState.npc_known.has(key(a, b))


## A quién conoce `who` (de los de esta vida).
static func acquaintances(who: String) -> Array[String]:
	var out: Array[String] = []
	for other: String in cast():
		if other != who and knows(who, other):
			out.append(other)
	return out


## `a` y `b` se conocen. La primera impresión depende de cómo es cada uno
## (afinidad de carácter). Devuelve true si no se conocían.
static func meet(a: String, b: String) -> bool:
	if a == b or knows(a, b):
		return false
	GameState.npc_known[key(a, b)] = GameState.day_number()
	for side: Array in [[a, b], [b, a]]:
		var aff := affinity(side[0], side[1])
		var first := clampf(aff, -LifeDB.FIRST_IMPRESSION_MAX, LifeDB.FIRST_IMPRESSION_MAX)
		Social.change(side[0], side[1], {"afecto": first, "respeto": first * 0.5}, 1.0, "se_conocen")
	GameState.record("se_conocen", a, b)
	return true


## Cuánto le gusta a `who` cómo es `other`: su `likes_in_people` (rasgo -> peso)
## por lo que se aparta de 50 cada rasgo de `other`, en puntos de afecto.
static func affinity(who: String, other: String) -> float:
	var likes: Dictionary = CharacterDB.profile(who).get("likes_in_people", {})
	var traits: Dictionary = CharacterDB.profile(other).get("traits", {})
	var out := 0.0
	for t: String in likes:
		out += float(likes[t]) * (float(traits.get(t, 50)) - 50.0) / 25.0
	return out


## ¿Le atrae a `who` alguien del género de `other`? (ficha: identity.attracted_to;
## sin dato, cualquiera).
static func attracted(who: String, other: String) -> bool:
	return attraction(who, other) > 0.0


## Cuánto le atrae a `who` el género de `other`, de 0 a 1. `attracted_to` es una
## lista (["hombre", "mujer"]: todos 1) o pesos por género ({"hombre": 1, "mujer":
## 0.5}: bisexual con preferencia). Multiplica la probabilidad de las chispas.
static func attraction(who: String, other: String) -> float:
	var identity: Dictionary = CharacterDB.profile(who).get("identity", {})
	if not identity.has("attracted_to"):
		return 1.0
	var gender: String = CharacterDB.profile(other).get("identity", {}).get("gender", "")
	var to: Variant = identity.attracted_to
	if to is Dictionary:
		return clampf(float(to.get(gender, 0.0)), 0.0, 1.0)
	return 1.0 if gender in to else 0.0


# --- Peleas --------------------------------------------------------------------------

static func feuding(a: String, b: String) -> bool:
	return GameState.feuds.has(key(a, b))


## Con quién está peleado `who` (ids).
static func feuds_of(who: String) -> Array[String]:
	var out: Array[String] = []
	for k: String in GameState.feuds:
		var pair := k.split("|")
		if who in pair:
			out.append(pair[1] if pair[0] == who else pair[0])
	return out


## ¿Está `who` peleado con alguno de `others`?
static func feuds_with_any(who: String, others: Array) -> bool:
	for o: String in others:
		if feuding(who, o):
			return true
	return false


static func _bad_blood(a: String, b: String) -> bool:
	for side: Array in [[a, b], [b, a]]:
		if Social.value(side[0], side[1], "resentimiento") >= LifeDB.FEUD_RESENTMENT \
				or Social.value(side[0], side[1], "afecto") <= LifeDB.FEUD_AFFECTION:
			return true
	return false


static func _start_feud(a: String, b: String) -> void:
	GameState.feuds[key(a, b)] = {"day": GameState.day_number()}
	GameState.set_flag(FEUD_FLAG + a, b)
	GameState.set_flag(FEUD_FLAG + b, a)
	GameState.record("pelea", a, b, {}, [a, b])


## Cada noche: se les pasa un poco; si ya no hay mal rollo, hacen las paces.
## Devuelve [{kind: peace, a, b}].
static func _cool_down() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: String in GameState.feuds.keys():
		var pair := k.split("|")
		for side: Array in [[pair[0], pair[1]], [pair[1], pair[0]]]:
			Social.change(side[0], side[1], {"resentimiento": -LifeDB.FEUD_COOLDOWN}, 1.0, "se_pasa")
		var calm := true
		for side: Array in [[pair[0], pair[1]], [pair[1], pair[0]]]:
			if Social.value(side[0], side[1], "resentimiento") >= LifeDB.PEACE_RESENTMENT \
					or Social.value(side[0], side[1], "afecto") < 0.0:
				calm = false
		if calm:
			GameState.feuds.erase(k)
			for who: String in pair:
				if GameState.get_flag(FEUD_FLAG + who) == (pair[1] if who == pair[0] else pair[0]):
					GameState.flags.erase(FEUD_FLAG + who)
			GameState.record("paces", pair[0], pair[1], {}, [pair[0], pair[1]])
			out.append({"kind": "peace", "a": pair[0], "b": pair[1]})
	return out


## Mira si alguno de `who` ha llegado al límite con otro. Devuelve [{kind: feud, a, b}].
static func _check_feuds(who: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in who.size():
		for j in range(i + 1, who.size()):
			var a: String = who[i]
			var b: String = who[j]
			if not feuding(a, b) and _bad_blood(a, b):
				_start_feud(a, b)
				out.append({"kind": "feud", "a": a, "b": b})
	return out


# --- Planes --------------------------------------------------------------------------

## Planes de hoy (los hace la primera vez que se piden).
static func today() -> Array:
	var day := GameState.day_number()
	if int(GameState.get_flag(PLANNED_FLAG, 0)) != day:
		GameState.set_flag(PLANNED_FLAG, day)
		_plan_day(day)
	return GameState.outings.filter(func(o: Dictionary) -> bool: return int(o.day) == day)


## El plan en el que está `who` ahora mismo ({} si no está en ninguno).
static func outing_now(who: String) -> Dictionary:
	var slot := GameState.slot_id()
	for o: Dictionary in today():
		if o.slot == slot and who in o.who:
			return o
	return {}


## Quién está ahora en `location_id` por un plan entre ellos (los extras también:
## salen en el sitio si tienen retrato, pero sin menú).
static func here_now(location_id: String) -> Array[String]:
	var out: Array[String] = []
	var slot := GameState.slot_id()
	for o: Dictionary in today():
		if o.slot != slot or o.place != location_id:
			continue
		for w: String in o.who:
			if not w in out:
				out.append(w)
	return out


# --- Encontrárselos --------------------------------------------------------------------

## El plan entre ellos que hay ahora en `location_id` y con el que Ren aún no se
## ha cruzado, si alguno de los que están conoce a Ren y le saluda. {} si no hay.
static func encounter(location_id: String) -> Dictionary:
	var slot := GameState.slot_id()
	for o: Dictionary in today():
		if o.slot == slot and o.place == location_id and not o.get("ren", false) and greeter(o) != "":
			return o
	return {}


## Quién saluda a Ren en un plan: el primero que le conoce (no los extras).
static func greeter(o: Dictionary) -> String:
	for w: String in o.who:
		if w in LifeDB.PLANNERS and Acquaintance.is_known(w):
			return w
	return ""


## Quién le presenta a Ren un extra del plan: alguien que conoce a los dos (el que
## saluda, si no).
static func introducer(o: Dictionary, extra: String) -> String:
	for w: String in o.who:
		if w in LifeDB.PLANNERS and Acquaintance.is_known(w) and knows(w, extra):
			return w
	return greeter(o)


## Los extras de un plan (a quienes Ren se encuentra allí).
static func extras_in(o: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for w: String in o.who:
		if CharacterDB.is_extra(w):
			out.append(w)
	return out


## Ren ya se ha cruzado con este plan: no se repite la escena.
static func mark_encountered(o: Dictionary) -> void:
	o["ren"] = true
	GameState.record("encuentro", CharacterDB.PROTAGONIST, greeter(o), {"activity": o.activity}, o.who.duplicate())


## `who` deja el plan que tenía ese día y franja (ha quedado con Ren). Si se
## queda uno solo, el plan se anula. Los fijos del guion (LifeDB.FIXED) no.
static func leave(who: String, day: int, slot: String) -> void:
	for o: Dictionary in GameState.outings.duplicate():
		if int(o.day) == day and o.slot == slot and who in o.who and not o.get("fixed", false):
			o.who.erase(who)
			if o.who.size() < 2:
				GameState.outings.erase(o)


static func _weekend(day: int) -> bool:
	return (day - 1) % 7 >= 5


static func _busy(who: String, day: int, slot: String) -> bool:
	if Invites.busy_with(who, day, slot) != "":
		return true   # un plan del guion o de Ren a esa hora
	if School.stays(who, day, slot):
		return true   # después de clase, en el instituto
	for o: Dictionary in GameState.outings:
		if int(o.day) == day and o.slot == slot and who in o.who:
			return true
	return false


static func _plan_day(day: int) -> void:
	_rng.randomize()
	for f: Dictionary in LifeDB.FIXED:
		if int(f.day) == day:
			_add_outing(day, f.slot, f.activity, f.who, true)
	var slots: Array[String] = LifeDB.WEEKEND_SLOTS if _weekend(day) else LifeDB.WEEKDAY_SLOTS
	if ChapterDB.GUIDED_DAYS.has(day):
		slots = LifeDB.GUIDED_DAY_SLOTS
	var range_: Vector2i = LifeDB.OUTINGS_WEEKEND if _weekend(day) else LifeDB.OUTINGS_WEEKDAY
	for i in _rng.randi_range(range_.x, range_.y):
		_random_outing(day, slots)


## Alguien del grupo organiza algo con gente que conoce (y que se lleva bien con él
## y entre sí); a veces se trae a un amigo que los demás no conocen.
static func _random_outing(day: int, slots: Array[String]) -> void:
	# Solo actividades que se pueden hacer hoy (la optativa, sin franjas, no sale).
	var fits: Array = LifeDB.ACTIVITIES.keys().filter(func(k: String) -> bool:
		return LifeDB.ACTIVITIES[k].slots.any(func(s: String) -> bool: return s in slots))
	if fits.is_empty():
		return
	var activity: String = fits[_rng.randi_range(0, fits.size() - 1)]
	var act: Dictionary = LifeDB.ACTIVITIES[activity]
	var options: Array = act.slots.filter(func(s: String) -> bool: return s in slots)
	var slot: String = options[_rng.randi_range(0, options.size() - 1)]
	var free := LifeDB.PLANNERS.filter(func(w: String) -> bool: return not _busy(w, day, slot))
	if free.is_empty():
		return
	var host: String = _weighted(free, func(w: String) -> float:
		return 1.0 + float(CharacterDB.profile(w).get("traits", {}).get("extroversion", 50)) / 25.0)
	var group: Array[String] = [host]
	var size := _rng.randi_range(LifeDB.GROUP_SIZE.x, LifeDB.GROUP_SIZE.y)
	var pool := acquaintances(host).filter(func(w: String) -> bool:
		return w in LifeDB.PLANNERS and not _busy(w, day, slot))
	while group.size() < size and not pool.is_empty():
		var pick: String = _weighted(pool, func(w: String) -> float:
			return maxf(0.5, 1.0 + Social.value(host, w, "afecto") / 20.0))
		pool.erase(pick)
		if not feuds_with_any(pick, group):
			group.append(pick)
	# Un amigo de fuera del grupo que el resto no conoce.
	if _rng.randf() < LifeDB.BRING_STRANGER_CHANCE:
		var outsiders := acquaintances(host).filter(func(w: String) -> bool:
			return w in LifeDB.EXTRAS and not _busy(w, day, slot) and not feuds_with_any(w, group) \
					and group.any(func(g: String) -> bool: return g != host and not knows(g, w)))
		if not outsiders.is_empty():
			group.append(outsiders[_rng.randi_range(0, outsiders.size() - 1)])
	if group.size() >= 2:
		_add_outing(day, slot, activity, group)


static func _add_outing(day: int, slot: String, activity: String, who: Array, fixed := false) -> void:
	var act: Dictionary = LifeDB.ACTIVITIES[activity]
	var o := {"day": day, "slot": slot, "activity": activity, "place": act.place, "who": who.duplicate()}
	if fixed:
		o["fixed"] = true
	GameState.outings.append(o)


static func _weighted(list: Array, weight: Callable) -> String:
	var total := 0.0
	for w: String in list:
		total += weight.call(w)
	var r := _rng.randf() * total
	for w: String in list:
		r -= weight.call(w)
		if r <= 0.0:
			return w
	return list.back()


# --- Resolver ------------------------------------------------------------------------

## Cada mañana: se resuelven los planes de días anteriores, se les pasan las
## peleas y se hacen los de hoy. Alguien se lo cuenta a Ren por el móvil.
## Devuelve lo que ha pasado: [{kind: outing|met|feud|peace, ...}].
static func morning() -> Array[Dictionary]:
	_rng.randomize()
	var out: Array[Dictionary] = []
	var day := GameState.day_number()
	for o: Dictionary in GameState.outings.duplicate():
		if int(o.day) < day:
			GameState.outings.erase(o)
			out.append_array(resolve(o))
	out.append_array(_cool_down())
	today()
	_tell_ren(out)
	return out


## Lo que pasa en un plan: se conocen, hablan, se lo pasan bien o mal, salta alguna
## chispa o alguna pelea.
static func resolve(o: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var who: Array = o.who
	for i in who.size():
		for j in range(i + 1, who.size()):
			if meet(who[i], who[j]):
				out.append({"kind": "met", "a": who[i], "b": who[j]})
	var fun := {}
	for w: String in who:
		fun[w] = _fun(w, o.activity)
	for i in _rng.randi_range(LifeDB.EXCHANGES.x, LifeDB.EXCHANGES.y):
		var speaker: String = who[_rng.randi_range(0, who.size() - 1)]
		var style := pick_style(speaker)
		var listeners := who.filter(func(w: String) -> bool: return w != speaker)
		var target: String = listeners[_rng.randi_range(0, listeners.size() - 1)]
		Social.on_line(speaker, [style], listeners, [target], LifeDB.LINE_WEIGHT, Idioma.f("plan «%s»", o.activity))
	for a: String in who:
		for b: String in who:
			if a == b:
				continue
			var d: float = affinity(a, b) * LifeDB.AFFINITY_PER_OUTING + LifeDB.FUN_AFFECTION * fun[a]
			if d != 0.0:
				Social.change(a, b, {"afecto": d}, 1.0, "plan")
			if attracted(a, b) and Social.value(a, b, "afecto") >= LifeDB.SPARK_AFFECTION \
					and affinity(a, b) > 0.0 and _rng.randf() < LifeDB.SPARK_CHANCE * attraction(a, b):
				Social.change(a, b, {"atraccion": float(_rng.randi_range(LifeDB.SPARK_AMOUNT.x, LifeDB.SPARK_AMOUNT.y))}, 1.0, "chispa")
				out.append({"kind": "spark", "a": a, "b": b})
	var good := 0
	for w: String in who:
		good += fun[w]
	GameState.record("salida", who[0], "", {"activity": o.activity, "who": who.duplicate(), "fun": good}, who)
	out.append({"kind": "outing", "who": who.duplicate(), "activity": o.activity, "fun": fun,
		"fixed": o.get("fixed", false)})
	out.append_array(_check_feuds(who))
	return out


## +1 si la actividad encaja con sus gustos, −1 si con lo que no le gusta, 0 si no.
static func _fun(who: String, activity: String) -> int:
	var words: Array = LifeDB.ACTIVITIES[activity].get("likes", [])
	var p := CharacterDB.profile(who)
	for list_key: String in ["likes", "dislikes"]:
		for item: String in p.get(list_key, []):
			for w: String in words:
				if w in item.to_lower():
					return 1 if list_key == "likes" else -1
	return 0


## Cómo dice algo `who` ahora: un estilo al azar según su carácter y su ánimo.
static func pick_style(who: String) -> String:
	var traits: Dictionary = CharacterDB.profile(who).get("traits", {})
	var mood_mult: Dictionary = LifeDB.MOOD_STYLES.get(Social.mood(who).id, {})
	var weights := {}
	var total := 0.0
	for style: String in LifeDB.LINE_STYLES:
		var w := LifeDB.STYLE_BASE
		var spec: Dictionary = LifeDB.LINE_STYLES[style]
		for t: String in spec:
			var v := float(traits.get(t, 50))
			w += spec[t] * v if spec[t] > 0.0 else -spec[t] * (100.0 - v)
		w *= float(mood_mult.get(style, 1.0))
		weights[style] = w
		total += w
	var r := _rng.randf() * total
	for style: String in weights:
		r -= weights[style]
		if r <= 0.0:
			return style
	return weights.keys().back()


# --- Mensajes a Ren ------------------------------------------------------------------

static func _tell_ren(news: Array[Dictionary]) -> void:
	var told := false
	for n: Dictionary in news:
		match n.kind:
			"feud", "peace":
				_gossip(n)
			"outing":
				if told or n.fixed or _rng.randf() >= LifeDB.TELL_CHANCE:
					continue
				var teller := _teller(n.who)
				if teller == "":
					continue
				# A quien Ren no conoce no se le nombra (los extras, sí: se los presentan).
				var others: Array = n.who.filter(func(w: String) -> bool:
					return w != teller and (CharacterDB.is_extra(w) or not Acquaintance.is_stranger(w)))
				if others.is_empty():
					continue
				var pool: Array[String] = LifeDB.OUTING_GOOD if n.fun.get(teller, 0) >= 0 else LifeDB.OUTING_BAD
				GameState.add_message(teller, teller, _pick(pool) % [LifeDB.ACTIVITIES[n.activity].name, _names(others)])
				told = true
			"met":
				# Quien conoce a alguien que Ren no conoce se lo cuenta (a veces).
				for side: Array in [[n.a, n.b], [n.b, n.a]]:
					if not CharacterDB.is_extra(side[1]) or not _can_tell(side[0]) or _rng.randf() >= LifeDB.TELL_CHANCE:
						continue
					var liked: bool = Social.value(side[0], side[1], "afecto") >= 0.0
					GameState.add_message(side[0], side[0], _pick(LifeDB.MET_GOOD if liked else LifeDB.MET_BAD)
							% [CharacterDB.display_name(side[1]), Story.lower_first(CharacterDB.tagline(side[1]))])
					break


## Un tercero (amigo de Ren, que no está implicado) cuenta una pelea o unas paces
## (si Ren conoce a los dos).
static func _gossip(n: Dictionary) -> void:
	if Acquaintance.is_stranger(n.a) or Acquaintance.is_stranger(n.b):
		return
	var teller := ""
	for id: String in LifeDB.PLANNERS:
		if id != n.a and id != n.b and _can_tell(id) and (knows(id, n.a) or knows(id, n.b)):
			teller = id
			break
	if teller == "":
		return
	var pool: Array[String] = LifeDB.FEUD_NEWS if n.kind == "feud" else LifeDB.PEACE_NEWS
	GameState.add_message(teller, teller, _pick(pool) % [CharacterDB.display_name(n.a), CharacterDB.display_name(n.b)])


static func _teller(who: Array) -> String:
	var options := who.filter(func(w: String) -> bool: return _can_tell(w))
	return options[_rng.randi_range(0, options.size() - 1)] if not options.is_empty() else ""


static func _can_tell(who: String) -> bool:
	return who in LifeDB.PLANNERS and Acquaintance.is_friend(who)


static func _names(ids: Array) -> String:
	var names: Array = ids.map(func(w: String) -> String: return CharacterDB.display_name(w))
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " y " + names.back()


static func _pick(pool: Array[String]) -> String:
	return pool[_rng.randi_range(0, pool.size() - 1)]
