class_name Anecdotes
extends RefCounted
## Anécdotas de las quedadas sin Ren: lo que pasa en ellas (NpcLife.resolve) se
## convierte en historias que alguien le cuenta a Ren por el móvil, a veces. Sin
## interfaz: WorldTime las reparte por franjas (`due`) y el móvil enseña las
## respuestas (`replies` / `answer`). Datos en AnecdoteDB; textos en
## anecdotas.dialogue. Diseño en «Anécdotas» de personajes_y_relaciones.md.
##
## 1. En cada quedada (`from_outing`) se apunta lo que ha pasado («incidentes»):
##    roces y discusiones (una frase que le sienta mal a alguien), risas, si se lo
##    pasaron bien o alguien se aburrió, gente nueva, chispas, tejos, celos, peleas,
##    rupturas y algún suceso tonto. Cada uno con su gravedad (AnecdoteDB.KINDS).
## 2. Por la mañana (`plan`): de cada quedada, lo más gordo; se cuenta o no según
##    la gravedad y lo charlatán que sea quien lo cuenta (que es alguien que estaba
##    y tiene el número de Ren; quien lo ha sufrido se desahoga más, quien la ha
##    liado menos). Como mucho MAX_PER_DAY historias al día. Si es muy gordo, la
##    otra parte también le escribe su versión más tarde. Si nadie de los que
##    estaban puede, se lo cuenta otro amigo de oídas.
## 3. Cada historia va a una franja (`slot`): lo gordo por la mañana, lo demás
##    cuando sea. `due` da las que tocan ya y WorldTime pone sus líneas en el móvil:
##    entrada (con algo gordo, `<id>_anecdota_entrada`), la historia
##    (`anecdota_<tipo>`), a veces un insulto (`anecdota_insulto`) y a veces una
##    pregunta (`anecdota_pregunta`).
## 4. Si pregunta, el chat enseña las respuestas (`replies`) hasta la mañana
##    siguiente; lo que contesta Ren cambia lo que sienten (AnecdoteDB.ANSWER...).

const PROTAGONIST := "ren"
const QUEUE_FLAG := "anecdotas_cola"
const QUESTION_FLAG := "anecdota_pregunta:"

## La historia que se está contando o contestando (para Story.anec_*).
static var current: Dictionary = {}
static var _rng := RandomNumberGenerator.new()


# --- 1. Lo que pasa en una quedada -------------------------------------------------------

## Incidentes de una quedada a partir de lo que ha pasado en NpcLife.resolve:
## `exchanges` = [{speaker, style, target, reactions}] y `events` lo que devuelve
## resolve (met, spark, flirt, feud). Devuelve [{kind: "incident", type, a, b, c, ...}].
static func from_outing(o: Dictionary, exchanges: Array, events: Array, fun: Dictionary) -> Array[Dictionary]:
	_rng.randomize()
	var who: Array = o.who
	var out: Array[Dictionary] = []
	var base := {"kind": "incident", "who": who.duplicate(), "activity": o.activity}
	# Roces y risas: cada frase que le sienta mal (o muy bien) a quien va dirigida.
	var clashes := {}   # "a|b" -> {a, b, style, bad, times}
	var best_laugh := {}
	for e: Dictionary in exchanges:
		var r: Dictionary = e.reactions.get(e.target, {})
		var bad := Social.displeasure(r)
		if e.style in AnecdoteDB.CLASH_STYLES and bad >= AnecdoteDB.CLASH_MIN:
			var k := "%s|%s" % [e.speaker, e.target]
			var c: Dictionary = clashes.get(k, {"a": e.speaker, "b": e.target, "style": e.style, "bad": 0.0, "times": 0})
			c.bad += bad
			c.times += 1
			if bad >= c.bad - bad:
				c.style = e.style
			clashes[k] = c
		elif e.style in AnecdoteDB.FUN_STYLES:
			var good := 0.0
			for dim: String in r:
				if dim in Social.GOOD_DIMENSIONS:
					good += maxf(float(r[dim]), 0.0)
			if good >= AnecdoteDB.LAUGH_MIN and good > float(best_laugh.get("good", 0.0)):
				best_laugh = {"a": e.speaker, "b": e.target, "good": good}
	for c: Dictionary in clashes.values():
		var t := "discusion" if c.bad >= AnecdoteDB.CLASH_BIG or c.times >= 2 else "roce"
		out.append(_incident(base, t, c.a, c.b, "", {"style": c.style}))
	if not best_laugh.is_empty():
		out.append(_incident(base, "risas", best_laugh.a, best_laugh.b))
	for e: Dictionary in events:
		match e.get("kind", ""):
			"met":
				# Uno de los dos es nuevo para el grupo (un extra): lo cuenta el otro.
				for side: Array in [[e.a, e.b], [e.b, e.a]]:
					if CharacterDB.is_extra(side[1]) and not CharacterDB.is_extra(side[0]):
						out.append(_incident(base, "conocer", side[0], side[1], "",
								{"good": Social.value(side[0], side[1], "afecto") >= 0.0}))
						break
			"spark":
				out.append(_incident(base, "chispa", e.a, e.b))
			"flirt":
				if e.get("couple", false):
					continue
				var seen: Array = e.get("seen", [])
				# c = la pareja que lo ve; `by_partner` = es la pareja de quien liga (si no, de a quien).
				var x := {"follows": e.follows, "by_partner": e.get("by_partner", false)}
				if e.get("broke_up", "") != "":
					out.append(_incident(base, "ruptura", e.a, e.b, e.broke_up, x))
				elif not seen.is_empty():
					out.append(_incident(base, "celos", e.a, e.b, seen[0], x))
				else:
					out.append(_incident(base, "tejos_sigue" if e.follows else "tejos_corte", e.a, e.b))
			"feud":
				out.append(_incident(base, "pelea", e.a, e.b, "", {"style": _worst_style(clashes, e.a, e.b)}))
	# Cómo fue el plan: alguien se aburrió, o se lo pasaron bien.
	var bored := who.filter(func(w: String) -> bool: return int(fun.get(w, 0)) < 0)
	if not bored.is_empty():
		out.append(_incident(base, "aburrido", bored[_rng.randi_range(0, bored.size() - 1)], ""))
	else:
		var total := 0
		for w: String in who:
			total += int(fun.get(w, 0))
		if total >= 1:
			out.append(_incident(base, "bien", "", ""))
	if _rng.randf() < AnecdoteDB.SUCESO_CHANCE:
		out.append(_incident(base, "suceso", who[_rng.randi_range(0, who.size() - 1)], ""))
	return out


## Las paces (NpcLife._cool_down): lo cuenta alguien que les conoce.
static func from_peace(a: String, b: String) -> Dictionary:
	return _incident({"kind": "incident", "who": [a, b], "activity": ""}, "paces", a, b)


static func _incident(base: Dictionary, type: String, a: String, b: String, c: String = "", extra: Dictionary = {}) -> Dictionary:
	var d := base.duplicate()
	d.merge({"type": type, "a": a, "b": b, "c": c, "sev": AnecdoteDB.sev(type)})
	d.merge(extra)
	return d


static func _worst_style(clashes: Dictionary, a: String, b: String) -> String:
	for k: String in ["%s|%s" % [a, b], "%s|%s" % [b, a]]:
		if clashes.has(k):
			return clashes[k].style
	return "cortante"


# --- 2. Quién se lo cuenta a Ren y cuándo ---------------------------------------------

## Cada mañana (NpcLife.morning), con lo que ha pasado: elige qué se le cuenta a
## Ren, quién y en qué franja, y lo deja en la cola. Las preguntas de ayer caducan.
static func plan(news: Array) -> void:
	_rng.randomize()
	_expire_questions()
	var queue: Array = []
	# Por quedada, lo más gordo (y un segundo si también es gordo).
	var by_outing := {}
	for n: Dictionary in news:
		if n.get("kind", "") != "incident" or not _nameable(n):
			continue
		var k := ",".join(n.who) + "/" + String(n.activity)
		if not by_outing.has(k):
			by_outing[k] = []
		by_outing[k].append(n)
	var chosen: Array[Dictionary] = []
	for list: Array in by_outing.values():
		list.shuffle()
		list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.sev) > int(y.sev))
		chosen.append(list[0])
		if list.size() > 1 and int(list[1].sev) >= 2:
			chosen.append(list[1])
	chosen.shuffle()
	chosen.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.sev) > int(y.sev))
	var tellers_today: Array[String] = []
	var stories := 0   # la otra versión de una historia no cuenta como otra
	for n: Dictionary in chosen:
		if stories >= AnecdoteDB.MAX_PER_DAY:
			break
		var t := _teller(n, tellers_today)
		if t.is_empty() or (n.type in ["bien", "aburrido"] and not _others_nameable(n, t.id)):
			continue
		if _rng.randf() >= AnecdoteDB.TELL_CHANCE[int(n.sev)] * _chatty(t.id):
			Bitacora.nota("Anécdotas", "%s no le cuenta a Ren lo de %s." % [Bitacora.who(t.id), _summary(n)])
			continue
		var item := _item(n, t.id, t.role, t.heard)
		queue.append(item)
		stories += 1
		tellers_today.append(t.id)
		Bitacora.nota("Anécdotas", "%s le contará a Ren lo de %s (%s, %s)." % [Bitacora.who(t.id), _summary(n),
				GameState.TIME_SLOTS[item.slot].name.to_lower(), "pregunta" if item.ask != "" else "sin pregunta"])
		# Algo muy gordo: la otra parte también da su versión, más tarde.
		if int(n.sev) >= AnecdoteDB.SECOND_VERSION_SEV:
			var other := _other_side(n, t.id, tellers_today)
			if other != "":
				var second := _item(n, other, _role(n, other), false)
				second.second = t.id
				second.slot = mini(int(item.slot) + 1 + _rng.randi_range(0, 1), 3)
				queue.append(second)
				tellers_today.append(other)
				Bitacora.nota("Anécdotas", "Y %s le dará su versión." % Bitacora.who(other))
	GameState.set_flag(QUEUE_FLAG, queue)


## ¿Se puede contar sin nombrar a nadie que Ren no conoce? (los extras, sí)
static func _nameable(n: Dictionary) -> bool:
	for k: String in ["a", "b", "c"]:
		var id: String = n.get(k, "")
		if id != "" and id != PROTAGONIST and not CharacterDB.is_extra(id) and Acquaintance.is_stranger(id):
			return false
	return true


## «Fuimos con X»: tiene que haber alguien más a quien Ren pueda poner cara.
static func _others_nameable(n: Dictionary, teller: String) -> bool:
	for w: String in n.who:
		if w != teller and (CharacterDB.is_extra(w) or not Acquaintance.is_stranger(w)):
			return true
	return false


## Quién lo cuenta: {id, role, heard} o {} si nadie puede.
static func _teller(n: Dictionary, taken: Array[String]) -> Dictionary:
	var options: Array[String] = []
	var weights: Array[float] = []
	for w: String in n.who:
		if not _can_tell(w) or w in taken:
			continue
		var role := _role(n, w)
		var wt := float(AnecdoteDB.ROLE_WEIGHT.get(role, 1.0)) * _chatty(w)
		if int(n.sev) == 0 and role == "a" and n.type == "aburrido":
			wt *= 1.5   # quien se aburrió es quien se queja
		options.append(w)
		weights.append(wt)
	if not options.is_empty():
		var id := options[_pick_weighted(weights)]
		return {"id": id, "role": _role(n, id), "heard": false}
	# Nadie de los que estaban: si es gordo, un amigo de Ren que les conoce, de oídas.
	if int(n.sev) < 2 and n.type != "paces":
		return {}
	for id: String in LifeDB.PLANNERS:
		if _can_tell(id) and not id in taken and not id in [n.a, n.b, n.c] \
				and (NpcLife.knows(id, n.a) or NpcLife.knows(id, n.b)):
			return {"id": id, "role": "testigo", "heard": n.type != "paces"}
	return {}


static func _other_side(n: Dictionary, first: String, taken: Array[String]) -> String:
	for k: String in ["b", "a", "c"]:
		var id: String = n.get(k, "")
		if id != "" and id != first and _can_tell(id) and not id in taken:
			return id
	return ""


static func _role(n: Dictionary, who: String) -> String:
	for k: String in ["a", "b", "c"]:
		if n.get(k, "") == who:
			return k
	return "testigo"


static func _can_tell(who: String) -> bool:
	return who in LifeDB.PLANNERS and Acquaintance.is_friend(who) and not Heartbreak.silent(who)


static func _chatty(who: String) -> float:
	var extro := float(CharacterDB.profile(who).get("traits", {}).get("extroversion", 50))
	return AnecdoteDB.CHATTY_BASE + extro / 100.0 + clampf(Social.value(who, PROTAGONIST, "afecto"), -50.0, 100.0) / 200.0


static func _item(n: Dictionary, teller: String, role: String, heard: bool) -> Dictionary:
	var item := n.duplicate()
	item.erase("kind")
	item.teller = teller
	item.role = role
	item.heard = heard
	item.day = GameState.day_number()
	item.second = ""
	var slots: Array = AnecdoteDB.SLOT_BY_SEV[int(n.sev)]
	item.slot = int(slots[_rng.randi_range(0, slots.size() - 1)])
	var spec := AnecdoteDB.kind(n.type)
	item.ask = String(spec.ask) if _rng.randf() < float(spec.ask_chance) and _can_ask(item) else ""
	item.insult = _insult_target(item)
	return item


## ¿Tiene sentido preguntar? (no le preguntas a Ren si hacen buena pareja si tú eres
## quien ha cortado los tejos, ni con quién va quien lo cuenta de oídas).
static func _can_ask(item: Dictionary) -> bool:
	match String(AnecdoteDB.kind(item.type).ask):
		"pareja":
			return item.role != "b" or item.type == "chispa"
		"bando":
			return not item.heard
	return true


## A quién le suelta algo quien lo cuenta ("" a nadie): al que la ha liado (o, si
## la ha liado quien lo cuenta, al otro), si le tiene ganas.
static func _insult_target(item: Dictionary) -> String:
	var sev := int(item.sev)
	if not item.type in ["roce", "discusion", "pelea", "celos", "ruptura", "tejos_corte"]:
		return ""
	var t: String = item.teller
	var target: String = item.a if item.role != "a" else item.b
	if item.type == "tejos_corte" and item.role == "testigo":
		return ""
	if item.type in ["celos", "ruptura"] and item.role == "a":
		target = item.c
	if target == "" or target == t:
		return ""
	var traits: Dictionary = CharacterDB.profile(t).get("traits", {})
	var edge := (float(traits.get("franqueza", 50)) + float(traits.get("impulsividad", 50))) / 200.0
	var grudge: bool = Social.value(t, target, "resentimiento") > 0.0 or Social.value(t, target, "afecto") < 20.0 or item.role in ["b", "c"]
	if grudge and _rng.randf() < float(AnecdoteDB.INSULT_CHANCE[sev]) * (0.5 + edge):
		return target
	return ""


static func _summary(n: Dictionary) -> String:
	var names: Array[String] = []
	for k: String in ["a", "b", "c"]:
		if n.get(k, "") != "":
			names.append(Bitacora.who(n[k]))
	return "%s%s" % [n.type, (" (" + ", ".join(names) + ")") if not names.is_empty() else ""]


static func _pick_weighted(weights: Array[float]) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var r := _rng.randf() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return i
	return weights.size() - 1


# --- 3. Las que tocan ya ------------------------------------------------------------------

## Las historias de la cola que tocan en esta franja (o antes): salen de la cola.
static func due() -> Array[Dictionary]:
	var queue: Array = GameState.get_flag(QUEUE_FLAG, [])
	if not queue is Array or queue.is_empty():
		return []
	var out: Array[Dictionary] = []
	var rest: Array = []
	for item: Dictionary in queue:
		if int(item.day) == GameState.day_number() and int(item.slot) <= GameState.time_slot:
			out.append(item)
		elif int(item.day) == GameState.day_number():
			rest.append(item)
	if rest.is_empty():
		GameState.flags.erase(QUEUE_FLAG)
	else:
		GameState.set_flag(QUEUE_FLAG, rest)
	return out


## Las cues que forman la historia de `item`, en orden.
static func cues(item: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var teller: String = item.teller
	if item.get("second", "") != "":
		out.append("anecdota_otra_version")
	elif int(item.sev) >= AnecdoteDB.OPENER_SEV and Story.has_cue(teller + "_anecdota_entrada"):
		out.append(teller + "_anecdota_entrada")
	if item.get("heard", false):
		out.append("anecdota_oido")
	out.append("anecdota_" + String(item.type))
	if item.get("insult", "") != "":
		out.append("anecdota_insulto")
	if item.get("ask", "") != "":
		out.append("anecdota_pregunta")
	return out


## Ya contada: si pregunta algo, queda la pregunta abierta en su chat.
static func told(item: Dictionary) -> void:
	GameState.record("anecdota", item.teller, item.get("a", ""), {"type": item.type, "b": item.get("b", ""), "c": item.get("c", "")})
	Bitacora.nota("Anécdotas", "%s le cuenta a Ren lo de %s." % [Bitacora.who(item.teller), _summary(item)])
	if item.get("ask", "") != "":
		GameState.set_flag(QUESTION_FLAG + String(item.teller), item)


# --- 4. Lo que contesta Ren -----------------------------------------------------------------

static func question(contact: String) -> Dictionary:
	var q: Variant = GameState.get_flag(QUESTION_FLAG + contact, {})
	return q if q is Dictionary else {}


## Botones del chat si `contact` le ha preguntado algo: [{label, reply: "anecdota", answer, side}].
static func replies(contact: String) -> Array[Dictionary]:
	var q := question(contact)
	var out: Array[Dictionary] = []
	if q.is_empty():
		return out
	match String(q.ask):
		"bando":
			for side: String in _sides(q):
				var label := Idioma.t("Tienes razón tú") if side == contact \
						else Idioma.f("Tiene razón %s", CharacterDB.display_name(side))
				out.append({"label": label, "reply": "anecdota", "answer": "bando", "side": side})
			out.append({"label": Idioma.t("Yo no me meto"), "reply": "anecdota", "answer": "neutral", "side": ""})
		"pareja":
			out.append({"label": Idioma.t("Hacen buena pareja"), "reply": "anecdota", "answer": "pareja_si", "side": ""})
			out.append({"label": Idioma.t("Ni de broma"), "reply": "anecdota", "answer": "pareja_no", "side": ""})
			out.append({"label": Idioma.t("Ni idea"), "reply": "anecdota", "answer": "neutral", "side": ""})
		"invita":
			out.append({"label": Idioma.t("La próxima me apunto"), "reply": "anecdota", "answer": "invita_si", "side": ""})
			out.append({"label": Idioma.t("Ya veremos"), "reply": "anecdota", "answer": "neutral", "side": ""})
	return out


## Los dos lados de una historia con bandos.
static func _sides(q: Dictionary) -> Array[String]:
	if q.type in ["celos", "ruptura"]:
		return [String(q.a), String(q.c)]
	return [String(q.a), String(q.b)]


## Lado de quien lo cuenta: el suyo si es uno de los dos; si no, a quien aprecia más.
static func teller_side(q: Dictionary) -> String:
	var sides := _sides(q)
	var t: String = q.teller
	if t in sides:
		return t
	return sides[0] if Social.value(t, sides[0], "afecto") > Social.value(t, sides[1], "afecto") else sides[1]


## Ren contesta: aplica lo que toca y devuelve la respuesta de quien preguntó
## (`<id>_anecdota_respuesta` o la genérica).
static func answer(contact: String, option: Dictionary) -> Dictionary:
	var q := question(contact)
	if q.is_empty():
		return {}
	GameState.flags.erase(QUESTION_FLAG + contact)
	var verdict := "neutral"
	match String(option.answer):
		"bando":
			var mine := teller_side(q)
			verdict = "a_favor" if option.side == mine else "en_contra"
			# A quien le da (o le quita) la razón, si no es quien pregunta, se puede enterar.
			for side: String in _sides(q):
				if side != contact and side != "" and _rng.randf() < AnecdoteDB.SIDE_GETS_BACK:
					Social.change(side, PROTAGONIST, AnecdoteDB.SIDE_WITH if side == option.side else AnecdoteDB.SIDE_AGAINST, 1.0, "anecdota")
					Bitacora.nota("Anécdotas", "%s se entera de lo que ha dicho Ren." % Bitacora.who(side))
		"pareja_si", "pareja_no":
			verdict = "a_favor" if option.answer == "pareja_si" else "en_contra"
			if q.role == "b" and q.type == "chispa":
				verdict = "en_contra" if option.answer == "pareja_si" else "a_favor"   # le da corte
			var d: Dictionary = AnecdoteDB.MATCH_YES if option.answer == "pareja_si" else AnecdoteDB.MATCH_NO
			Social.change(q.a, q.b, d, 1.0, "anecdota")
			Social.change(q.b, q.a, d, 0.5, "anecdota")
		"invita_si":
			verdict = "a_favor"
	Social.change(contact, PROTAGONIST, AnecdoteDB.ANSWER[verdict], 1.0, "anecdota")
	Bitacora.nota("Anécdotas", "Ren le contesta a %s (%s): %s." % [Bitacora.who(contact), String(option.answer), verdict])
	q.verdict = verdict
	q.answer = option.answer
	q.side = option.get("side", "")
	current = q
	var own := contact + "_anecdota_respuesta"
	return Story.cue(own if Story.has_cue(own) else "anecdota_respuesta")


## Las preguntas sin contestar caducan; si era algo gordo, dejarle en visto escuece.
static func _expire_questions() -> void:
	for key: String in GameState.flags.keys():
		if not key.begins_with(QUESTION_FLAG):
			continue
		var q: Variant = GameState.flags[key]
		GameState.flags.erase(key)
		if q is Dictionary and int(q.get("sev", 0)) >= 2:
			Social.change(String(q.teller), PROTAGONIST, AnecdoteDB.SEEN_COST, 1.0, "visto")
			Bitacora.nota("Anécdotas", "Ren deja en visto a %s." % Bitacora.who(String(q.teller)))


# --- Para los diálogos (Story.anec_*) --------------------------------------------------------

## Id del papel `k` ("a", "b", "c", "teller", "second") de la historia actual.
static func id_of(k: String) -> String:
	return String(current.get(k, ""))


## Los que estaban, menos quien lo cuenta (y los que Ren no conoce), por su nombre.
static func others_names() -> String:
	var t := id_of("teller")
	var ids: Array = current.get("who", []).filter(func(w: String) -> bool:
		return w != t and (CharacterDB.is_extra(w) or not Acquaintance.is_stranger(w)))
	var names: Array = ids.map(func(w: String) -> String: return CharacterDB.display_name(w))
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " y " + names.back()
