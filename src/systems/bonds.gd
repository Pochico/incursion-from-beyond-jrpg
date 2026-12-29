class_name Bonds
extends RefCounted
## Relaciones entre los demás personajes (sin Ren), que se mueven solas cada noche.
## Sin interfaz: WorldScreen llama a `morning()` al empezar el día y los diálogos
## reaccionan con indicadores. Valores provisionales.
##
## Cada noche:
## - Roce: cada par de personajes se acerca o se distancia un poco (afecto). Al
##   empezar la partida cada par recibe un rumbo al azar (`rumbo`, de -1 a 2): unos
##   tienden a llevarse mejor, otros peor y la mayoría ni fu ni fa. Si se llevan
##   bien, puede saltar la chispa (atracción), más cuanto mejor es el rumbo.
## - Celos: si alguien con pareja siente bastante por Ren (afecto y atracción), su
##   pareja lo nota a veces: le baja lo que siente por ella, se pone triste o se
##   enfada, y quien se fija en Ren se enfría con su pareja. Indicador
##   `celoso_<id>` (vale el id de su pareja) mientras le dure.
## - Rupturas: si quien se fija en Ren ya siente casi lo mismo por Ren que por su
##   pareja, la deja «por_ren» (lo de siempre de Romance: `dejado_por_ren_<id>`).
##   Si el afecto entre ellos cae mucho, lo dejan por celos o por desgaste.
## - Parejas nuevas: dos personajes sin pareja que se quieren y se atraen pueden
##   empezar a salir.
## - Por otra persona: quien sale con alguien y se ha colgado de otro (que conoce,
##   le atrae y siente casi lo mismo que por su pareja) deja a su pareja («por_otra»).
##   Los infieles no la dejan: se lían a escondidas (Fidelity, que también descubre
##   los líos cada noche). Para empezar a salir, cada uno pide además lo poco
##   accesible que es (`Acquaintance.gate(id, "pareja")`).
## Solo entre gente que se conoce (NpcLife); cualquiera puede gustarle a cualquiera
## (no hay orientación en las fichas: decisión del usuario). Entran también los amigos de sus amigos
## que Ren no conoce (LifeDB.EXTRAS).
## Lo nuevo queda en `pareja_nueva:<id>` / `ruptura_nueva:<id>` (vale el id del
## otro) hasta que Ren hable con ellos, y alguien se lo cuenta por el móvil.

const PROTAGONIST := "ren"
## Quién entra en el juego de relaciones (los de la edad de Ren). Los rumbos son solo
## entre ellos; los amigos de fuera (LifeDB.EXTRAS) se mueven por los planes.
const CAST: Array[String] = LifeDB.CAST
const DONE_FLAG := "vinculos_dia"

## Roce: cada noche, afecto += rumbo · (1..3) + ruido (−2..2), en los dos sentidos.
## Rumbos que se reparten al empezar entre los pares que no salen juntos
## (los demás, 0). Las parejas de inicio tienen rumbo 0.
const TRENDS: Array[int] = [2, 1, 1, -1]
const TREND_STEP_MIN := 1
const TREND_STEP_MAX := 3
const NOISE := 2
const TREND_FLAG := "rumbo"
## Chispa: con afecto de este valor o más y rumbo positivo, puede subir la atracción
## (probabilidad y cantidad por punto de rumbo).
const SPARK_AFFECTION := 35.0
const SPARK_CHANCE := 0.3
const SPARK_MIN := 2
const SPARK_MAX := 4
## Empiezan a salir si los dos sienten al menos esto el uno por el otro.
const COUPLE_MIN := {"afecto": 55.0, "atraccion": 45.0}
const COUPLE_CHANCE := 0.5
## Celos: quien siente esto por Ren hace que su pareja lo note (con esta probabilidad;
## más si ha pasado algo: un beso en la mejilla, apoyarse en su hombro...).
const JEALOUS_AFFECTION := 50.0
const JEALOUS_ATTRACTION := 20.0
const JEALOUS_CHANCE := 0.5
const JEALOUS_BOOST_FLAGS := {"yuna": ["beso_mejilla_yuna", "yuna_hombro"], "rika": ["rika_de_casa"]}
const JEALOUS_COST := {"afecto": -4.0, "confianza": -5.0}
const JEALOUS_ON_REN := {"afecto": -2.0, "resentimiento": 2.0}
const COOLING := {"afecto": -1.0, "atraccion": -3.0}
## Deja a su pareja por Ren: afecto por Ren ≥ Romance.BREAK_AFFECTION y atracción por
## Ren ≥ atracción por su pareja − Romance.BREAK_MARGIN.
## Desgaste: si uno siente por el otro menos de esto, lo dejan.
const WEAR_BREAK := 40.0
## Deja a su pareja por otra persona: afecto por ella ≥ esto y atracción ≥ la que
## siente por su pareja − OTHER_MARGIN.
const OTHER_AFFECTION := 50.0
const OTHER_MARGIN := 5.0

const JEALOUS_FLAG := "celoso_"
const NEW_COUPLE := "pareja_nueva:"
const NEW_BREAKUP := "ruptura_nueva:"

## Cotilleo por el móvil (de alguien que no está implicado).
const COUPLE_NEWS: Array[String] = [
	"¿Te has enterado? %s y %s están saliendo. Lo que yo te diga.",
	"Noticia del día: %s y %s. Juntos. Sí, juntos juntos.",
	"Me acabo de enterar de que %s y %s están liados. Me lo veía venir.",
]
const BREAKUP_NEWS: Array[String] = [
	"Oye, %s y %s lo han dejado. No sé más. Bueno, sí, pero no te lo digo por aquí.",
	"Mal rollo: %s y %s ya no están juntos.",
	"¿Sabías que %s y %s lo han dejado? Qué movida.",
]

static var _rng := RandomNumberGenerator.new()


## Lo que ha pasado esta noche entre los demás: [{kind: drift|spark|jealous|couple|breakup, a, b, ...}].
## Solo una vez por día.
static func morning() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if int(GameState.get_flag(DONE_FLAG, 0)) == GameState.day_number():
		return out
	GameState.set_flag(DONE_FLAG, GameState.day_number())
	_rng.randomize()
	for id: String in CAST:
		GameState.flags.erase(JEALOUS_FLAG + id)
	out.append_array(_drift())
	out.append_array(_jealousy())
	out.append_array(_breakups())
	out.append_array(Fidelity.morning())
	out.append_array(_new_couples())
	out.append_array(Heartbreak.morning())   # despecho: mensajes, volver, rebotes
	out.append_array(Jealousy.morning())   # le cuentan que Ren ligó con su pareja
	_log(out)
	_gossip(out)
	return out


# --- Pasos ---------------------------------------------------------------------------

static func _drift() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var trends := trends()
	for pair: Array in _pairs():
		var a: String = pair[0]
		var b: String = pair[1]
		var trend: int = int(trends.get(_key(a, b), 0))
		var base := trend * _rng.randi_range(TREND_STEP_MIN, TREND_STEP_MAX)
		for who: Array in [[a, b], [b, a]]:
			var d := base + _rng.randi_range(-NOISE, NOISE)
			if d != 0:
				Social.change(who[0], who[1], {"afecto": float(d)}, 1.0, "roce")
			if trend > 0 and Social.value(who[0], who[1], "afecto") >= SPARK_AFFECTION \
					and _rng.randf() < SPARK_CHANCE * trend:
				Social.change(who[0], who[1], {"atraccion": float(_rng.randi_range(SPARK_MIN, SPARK_MAX) * trend)}, 1.0, "chispa")
				out.append({"kind": "spark", "a": who[0], "b": who[1]})
		if absi(base) >= 3:
			out.append({"kind": "drift", "a": a, "b": b, "amount": base})
	return out


## Rumbo de cada par ("a|b" -> -1..2). Se reparte al azar la primera vez.
static func trends() -> Dictionary:
	var t: Variant = GameState.get_flag(TREND_FLAG, {})
	if t is Dictionary and not t.is_empty():
		return t
	var out := {}
	var free := _cast_pairs().filter(func(p: Array) -> bool: return Romance.partner_of(p[0]) != p[1])
	_shuffle(free)
	for i in free.size():
		out[_key(free[i][0], free[i][1])] = TRENDS[i] if i < TRENDS.size() else 0
	GameState.set_flag(TREND_FLAG, out)
	return out


static func _key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func _jealousy() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pair: Array in _couples():
		for side: Array in [[pair[0], pair[1]], [pair[1], pair[0]]]:
			var fond: String = side[0]     # quien se fija en Ren
			var jealous: String = side[1]  # su pareja, que lo nota
			if not into_ren(fond):
				continue
			var chance := JEALOUS_CHANCE
			for f: String in JEALOUS_BOOST_FLAGS.get(fond, []):
				if GameState.get_flag(f):
					chance += 0.2
			if _rng.randf() >= chance:
				continue
			Social.change(jealous, fond, JEALOUS_COST, 1.0, "celos")
			Social.change(fond, jealous, COOLING, 1.0, "se_enfria")
			Social.change(jealous, PROTAGONIST, JEALOUS_ON_REN, 1.0, "celos")
			Social.set_mood(jealous, "triste" if _rng.randf() < 0.5 else "irritado", 65.0)
			GameState.set_flag(JEALOUS_FLAG + jealous, fond)
			out.append({"kind": "jealous", "a": jealous, "b": fond})
	return out


static func _breakups() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pair: Array in _couples():
		var a: String = pair[0]
		var b: String = pair[1]
		var leaver := ""
		var why := ""
		for side: Array in [[a, b], [b, a]]:
			if prefers_ren(side[0], side[1]):
				leaver = side[0]
				why = "por_ren"
		if leaver == "":
			for side: Array in [[a, b], [b, a]]:
				if not Fidelity.is_unfaithful(side[0]) and prefers_other(side[0], side[1]) != "":
					leaver = side[0]
					why = "por_otra"
		if leaver == "":
			var ab := Social.value(a, b, "afecto")
			var ba := Social.value(b, a, "afecto")
			if minf(ab, ba) < WEAR_BREAK:
				leaver = a if ab < ba else b   # deja quien quiere menos
				var other := b if leaver == a else a
				why = "celos" if GameState.get_flag(JEALOUS_FLAG + other) or GameState.get_flag(JEALOUS_FLAG + leaver) else "desgaste"
		if leaver == "":
			continue
		var left := b if leaver == a else a
		Romance.break_up(leaver, left, why)
		# Kenji y Yuna ya tienen sus escenas para cuando uno deja al otro por Ren.
		if not (why == "por_ren" and leaver in ["kenji", "yuna"] and left in ["kenji", "yuna"]):
			GameState.set_flag(NEW_BREAKUP + leaver, left)
			GameState.set_flag(NEW_BREAKUP + left, leaver)
		out.append({"kind": "breakup", "a": leaver, "b": left, "why": why})
	return out


static func _new_couples() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pair: Array in _pairs():
		var a: String = pair[0]
		var b: String = pair[1]
		if Romance.partner_of(a) != "" or Romance.partner_of(b) != "":
			continue
		if not (_wants(a, b) and _wants(b, a)) or _rng.randf() >= COUPLE_CHANCE:
			continue
		GameState.partners[a] = b
		GameState.partners[b] = a
		var ids := [a, b]
		ids.sort()
		GameState.flags.erase("%s_%s_rotos" % ids)
		RelationEvents.record_couple(a, b)
		GameState.set_flag(NEW_COUPLE + a, b)
		GameState.set_flag(NEW_COUPLE + b, a)
		out.append({"kind": "couple", "a": a, "b": b})
	return out


## Al registro legible (Bitacora) lo que ha pasado esta noche entre ellos.
static func _log(news: Array[Dictionary]) -> void:
	for n: Dictionary in news:
		var a := Bitacora.who(String(n.get("a", "")))
		var b := Bitacora.who(String(n.get("b", "")))
		match n.kind:
			"spark":
				Bitacora.nota("Entre ellos", "Salta la chispa: a %s le empieza a atraer %s." % [a, b])
			"jealous":
				Bitacora.nota("Entre ellos", "%s nota que su pareja, %s, se fija en Ren. Celos." % [a, b])
			"breakup":
				Bitacora.nota("Entre ellos", "%s deja a %s (%s)." % [a, b, n.get("why", "")])
			"couple":
				Bitacora.nota("Entre ellos", "%s y %s empiezan a salir." % [a, b])
			"affair":
				Bitacora.nota("Entre ellos", "%s se lía con %s a espaldas de %s." % [a, b, Bitacora.who(String(n.get("partner", "")))])
			"affair_found":
				Bitacora.nota("Entre ellos", "%s se entera de que %s se lió con %s." % [Bitacora.who(String(n.get("partner", ""))), a, b])


## Alguien que no está implicado se lo cuenta a Ren por el móvil.
static func _gossip(news: Array[Dictionary]) -> void:
	for n: Dictionary in news:
		if not n.kind in ["couple", "breakup"] or Acquaintance.is_stranger(n.a) or Acquaintance.is_stranger(n.b):
			continue   # de quien Ren no conoce no le cuentan nada
		var teller := ""
		for id: String in CAST:
			if id != n.a and id != n.b and Acquaintance.is_friend(id):
				if teller == "" or Lies.affinity(id, n.a) + Lies.affinity(id, n.b) > Lies.affinity(teller, n.a) + Lies.affinity(teller, n.b):
					teller = id
		if teller == "":
			continue
		var pool: Array[String] = COUPLE_NEWS if n.kind == "couple" else BREAKUP_NEWS
		var text := Idioma.f(pool[_rng.randi_range(0, pool.size() - 1)], [CharacterDB.display_name(n.a), CharacterDB.display_name(n.b)])
		GameState.add_message(teller, teller, text)


# --- Consultas -----------------------------------------------------------------------

## ¿Siente `who` lo bastante por Ren como para que su pareja lo note?
static func into_ren(who: String) -> bool:
	return Social.value(who, PROTAGONIST, "afecto") >= JEALOUS_AFFECTION \
			and Social.value(who, PROTAGONIST, "atraccion") >= JEALOUS_ATTRACTION


## ¿Dejaría `who` a `partner` por Ren?
static func prefers_ren(who: String, partner: String) -> bool:
	return Social.value(who, PROTAGONIST, "afecto") >= Romance.BREAK_AFFECTION \
			and Social.value(who, PROTAGONIST, "atraccion") >= Social.value(who, partner, "atraccion") - Romance.BREAK_MARGIN


## ¿Por quién dejaría `who` a `partner`? ("" si por nadie): alguien que conoce, que
## le atrae, por quien siente bastante y casi lo mismo que por su pareja.
static func prefers_other(who: String, partner: String) -> String:
	for other: String in NpcLife.acquaintances(who):
		if other == partner:
			continue
		if Social.value(who, other, "afecto") >= OTHER_AFFECTION \
				and Social.value(who, other, "atraccion") >= Social.value(who, partner, "atraccion") - OTHER_MARGIN:
			return other
	return ""


static func _wants(a: String, b: String) -> bool:
	for dim: String in COUPLE_MIN:
		if Social.value(a, b, dim) < COUPLE_MIN[dim] + Acquaintance.gate(a, "pareja"):
			return false
	return true


## Parejas de gente que se conoce (el grupo y sus amigos), sin repetir: [[a, b], ...].
static func _pairs() -> Array:
	var people := NpcLife.cast()
	var out := []
	for i in people.size():
		for j in range(i + 1, people.size()):
			if NpcLife.knows(people[i], people[j]):
				out.append([people[i], people[j]])
	return out


## Parejas del grupo (para los rumbos), se conozcan o no todavía.
static func _cast_pairs() -> Array:
	var out := []
	for i in CAST.size():
		for j in range(i + 1, CAST.size()):
			out.append([CAST[i], CAST[j]])
	return out


## Parejas que salen juntas (sin Ren).
static func _couples() -> Array:
	var out := []
	for pair: Array in _pairs():
		if Romance.partner_of(pair[0]) == pair[1]:
			out.append(pair)
	return out


static func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp
