class_name Fidelity
extends RefCounted
## Fidelidad y líos a espaldas de la pareja. Sin interfaz: Romance pregunta al
## aceptar una cita y Bonds llama a `morning()` cada noche. Valores en LifeDB
## (provisionales). Diseño en «Fidelidad y líos» de personajes_y_relaciones.md.
##
## Cada uno es `fiel`, `normal` o `infiel` (ficha `identity.fidelity`):
## - fiel: con pareja no acepta una cita de Ren (ni de nadie): tiene que romper
##   antes (Bonds lo hace si se cuelga de otro).
## - normal: acepta solo si ya iba a dejar a su pareja, y la deja antes («rompe»).
## - infiel: acepta a escondidas («lio»); y si tiene pareja (Ren incluido) se
##   puede liar con otra persona que le guste.
## Un lío queda en GameState.affairs: {who, with, partner, day}. Cada noche la
## pareja engañada se puede enterar: si es del grupo, deja a quien le engaña
## (`Romance.break_up` «cuernos») y se enfada con los dos; si es Ren, alguien se
## lo cuenta por el móvil y queda `flag cuernos_<id>` (= con quién) para que lo
## hablen (`<id>_hablar_cuernos`); Ren decide si lo deja. Según su carácter
## (Heartbreak), la pareja engañada puede perdonar el lío y seguir.

const PROTAGONIST := "ren"
const FLAG := "cuernos_"

static var _rng := RandomNumberGenerator.new()


## "fiel" | "normal" | "infiel".
static func kind(who: String) -> String:
	return CharacterDB.profile(who).get("identity", {}).get("fidelity", LifeDB.FIDELITY_DEFAULT)


static func is_faithful(who: String) -> bool:
	return kind(who) == "fiel"


static func is_unfaithful(who: String) -> bool:
	return kind(who) == "infiel"


## ¿Tiene `who` un lío con `other` (en cualquier sentido)?
static func affair_between(who: String, other: String) -> bool:
	for a: Dictionary in GameState.affairs:
		if (a.who == who and a.with == other) or (a.who == other and a.with == who):
			return true
	return false


## Empieza un lío de `who` (con pareja) con `other`, a espaldas de su pareja.
static func start(who: String, other: String) -> void:
	var partner := Romance.partner_of(who)
	if partner == "" or partner == other or affair_between(who, other):
		return
	GameState.affairs.append({"who": who, "with": other, "partner": partner, "day": GameState.day_number()})
	GameState.record("lio", who, other, {"partner": partner})


## Cada noche (desde Bonds.morning): se descubren líos y empiezan otros.
## Devuelve [{kind: affair|affair_found, a, b, partner}].
static func morning() -> Array[Dictionary]:
	_rng.randomize()
	var out: Array[Dictionary] = []
	for a: Dictionary in GameState.affairs.duplicate():
		# Ya no están juntos: el lío ya no engaña a nadie.
		if Romance.partner_of(a.who) != a.partner:
			GameState.affairs.erase(a)
			continue
		if int(a.day) < GameState.day_number() and _rng.randf() < LifeDB.AFFAIR_DISCOVER_CHANCE:
			GameState.affairs.erase(a)
			_discovered(a)
			out.append({"kind": "affair_found", "a": a.who, "b": a.with, "partner": a.partner})
	for who: String in NpcLife.cast():
		var partner := Romance.partner_of(who)
		if partner == "" or not is_unfaithful(who):
			continue
		var other := _crush(who, partner)
		if other != "" and _rng.randf() < LifeDB.AFFAIR_CHANCE:
			start(who, other)
			out.append({"kind": "affair", "a": who, "b": other, "partner": partner})
	return out


## Alguien (no su pareja) que le gusta a `who` y a quien `who` también le gusta,
## y que no tiene una pareja a la que sea fiel. "" si nadie.
static func _crush(who: String, partner: String) -> String:
	for other: String in NpcLife.acquaintances(who):
		if other == partner or affair_between(who, other):
			continue
		if Romance.partner_of(other) != "" and not is_unfaithful(other):
			continue
		if Social.value(who, other, "afecto") >= LifeDB.AFFAIR_AFFECTION \
				and Social.value(who, other, "atraccion") >= LifeDB.AFFAIR_ATTRACTION \
				and Social.value(other, who, "afecto") >= LifeDB.AFFAIR_AFFECTION * 0.75 \
				and Social.value(other, who, "atraccion") >= LifeDB.AFFAIR_ATTRACTION * 0.75:
			return other
	return ""


## La pareja de `a.who` se entera.
static func _discovered(a: Dictionary) -> void:
	var who: String = a.who
	var other: String = a.with
	var partner: String = a.partner
	GameState.record("lio_descubierto", partner, who, {"with": other})
	if partner == PROTAGONIST:
		# A Ren se lo cuenta alguien que lo sabe; Ren decide qué hace.
		Bitacora.nota("Cuernos", "%s le ha puesto los cuernos a Ren con %s. Se lo van a contar." % [Bitacora.who(who), Bitacora.who(other)])
		GameState.set_flag(FLAG + who, other)
		var teller := _teller([who, other])
		if teller != "":
			var pool: Array[String] = LifeDB.AFFAIR_NEWS_REN
			GameState.add_message(teller, teller, Idioma.f(pool[_rng.randi_range(0, pool.size() - 1)],
					[CharacterDB.display_name(who), CharacterDB.display_name(other)]))
		return
	var forgives := Heartbreak.forgives_affair(partner)   # según su carácter, igual le perdona
	Social.change(partner, who, LifeDB.AFFAIR_COST, 1.0, "cuernos")
	Social.change(partner, other, LifeDB.AFFAIR_THIRD_COST, 1.0, "cuernos")
	Social.set_mood(partner, "irritado" if _rng.randf() < 0.5 else "triste", 80.0)
	if forgives:
		Bitacora.nota("Cuernos", "%s pilla a %s con %s y le perdona (%s)." % [Bitacora.who(partner), Bitacora.who(who),
				Bitacora.who(other), Bitacora.kind(Heartbreak.style(partner))])
		if other == PROTAGONIST:
			GameState.set_flag("pillado_lio_" + partner, who)
		elif not Acquaintance.is_stranger(who) and not Acquaintance.is_stranger(partner):
			var t := _teller([who, other, partner])
			if t != "":
				var news: Array[String] = HeartbreakDB.FORGIVEN_NEWS
				GameState.add_message(t, t, Idioma.f(news[_rng.randi_range(0, news.size() - 1)],
						[CharacterDB.display_name(who), CharacterDB.display_name(partner)]))
		return
	Romance.break_up(partner, who, "cuernos")
	GameState.set_flag(Bonds.NEW_BREAKUP + partner, who)
	GameState.set_flag(Bonds.NEW_BREAKUP + who, partner)
	if other == PROTAGONIST:
		GameState.set_flag("pillado_lio_" + partner, who)   # se ha enterado de lo de Ren con su pareja
		return
	if Acquaintance.is_stranger(who) or Acquaintance.is_stranger(other):
		return
	var teller := _teller([who, other, partner])
	if teller != "":
		var pool: Array[String] = LifeDB.AFFAIR_NEWS
		GameState.add_message(teller, teller, Idioma.f(pool[_rng.randi_range(0, pool.size() - 1)],
				[CharacterDB.display_name(who), CharacterDB.display_name(other)]))


## Un amigo de Ren (con su número) que no está implicado.
static func _teller(involved: Array) -> String:
	for id: String in LifeDB.PLANNERS:
		if not id in involved and Acquaintance.is_friend(id):
			return id
	return ""
