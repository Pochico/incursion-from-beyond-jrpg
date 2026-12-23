class_name Heartbreak
extends RefCounted
## Desamor y despecho: cómo se lo toma cada uno cuando Ren le deja, cuando le pone
## los cuernos o cuando su pareja (otra) se los pone a él. Sin interfaz: Romance,
## Fidelity y Social preguntan; los diálogos leen `Story.heartbreak(id)`.
## Datos y caracteres en HeartbreakDB; diseño en «Desamor y despecho» de
## personajes_y_relaciones.md.
##
## - Carácter: `citas.desamor` de la ficha, según el ánimo del momento (Rika es
##   orgullosa, pero triste es dependiente y enfadada, agresiva).
## - Ren le deja (Romance.break_up con Ren de por medio): queda en despecho unos
##   días (`despecho_<id>` = carácter de ese momento, `despecho_dia_<id>` = día).
##   Mientras dure, según el carácter: no quiere hablar (Social), escribe por su
##   cuenta (`despecho_movil`), pide volver (`vuelve_<id>`, escena
##   `<id>_hablar_volver`) o se lía con otra persona (`rebote_<id>` = con quién).
##   La primera charla es `<id>_hablar_despecho` (marca `despecho_visto_<id>`).
## - Cuernos: cuántos aguanta antes de dejarle (Romance.morning) y si perdona el lío
##   de su pareja (Fidelity).

const PROTAGONIST := "ren"
const FLAG := "despecho_"
const DAY_FLAG := "despecho_dia_"
const SEEN_FLAG := "despecho_visto_"
const BACK_FLAG := "vuelve_"
const REBOUND_FLAG := "rebote_"
const FORGIVEN_FLAG := "lios_perdonados_"
## Momento del selector para los mensajes que manda por su cuenta.
const TEXT_MOMENT := "despecho_movil"

static var _rng := RandomNumberGenerator.new()


## Carácter de `who` en el desamor ahora (según su ánimo); "" si su ficha no dice.
static func style(who: String) -> String:
	var entry: Variant = CharacterDB.profile(who).get("citas", {}).get("desamor", "")
	if entry is Dictionary:
		return String(entry.get(Social.mood(who).id, entry.get("default", "")))
	return String(entry)


## El que vale: el del despecho si está en ello; si no, el de ahora.
static func current(who: String) -> String:
	return String(GameState.get_flag(FLAG + who, "")) if active(who) else style(who)


static func data(who: String) -> Dictionary:
	return HeartbreakDB.style(current(who))


## ¿Está en despecho con Ren (le dejó hace poco)?
static func active(who: String) -> bool:
	return String(GameState.get_flag(FLAG + who, "")) != ""


## Días desde que Ren le dejó (0 = hoy).
static func days_since(who: String) -> int:
	return GameState.day_number() - int(GameState.get_flag(DAY_FLAG + who, GameState.day_number()))


## Ren le acaba de dejar: guarda el carácter de este momento (antes de que la
## ruptura le cambie el ánimo).
static func dumped(who: String, kind: String = "") -> void:
	if kind == "":
		kind = style(who)
	if kind == "":
		return
	GameState.set_flag(FLAG + who, kind)
	GameState.set_flag(DAY_FLAG + who, GameState.day_number())
	var d := HeartbreakDB.style(kind)
	var plan: Array[String] = []
	plan.append(("no le habla en %d " % int(d.silence) + ("día" if int(d.silence) == 1 else "días")) if int(d.silence) > 0 else "le sigue hablando")
	plan.append(("le escribe %d " % int(d.texts) + ("día" if int(d.texts) == 1 else "días")) if int(d.texts) > 0 else "no le escribe")
	plan.append("le pide volver al día %d" % int(d.back_day) if int(d.back_day) > 0 else "no le pide volver")
	if float(d.rebound) > 0.0:
		plan.append("puede liarse con otra persona (%d %% cada día)" % roundi(float(d.rebound) * 100.0))
	Bitacora.nota("Despecho", "%s se lo toma en plan %s: %s." % [Bitacora.who(who), Bitacora.kind(kind), ", ".join(plan)])
	for f: String in [SEEN_FLAG, BACK_FLAG, REBOUND_FLAG]:
		GameState.flags.erase(f + who)


## Se le pasa (o vuelven): fuera el despecho.
static func end(who: String) -> void:
	for f: String in [FLAG, DAY_FLAG, SEEN_FLAG, BACK_FLAG]:
		GameState.flags.erase(f + who)


## ¿No quiere ni hablar con Ren (los primeros días)?
static func silent(who: String) -> bool:
	return active(who) and days_since(who) < int(data(who).silence)


## Cuernos de Ren que aguanta antes de dejarle.
static func cheats_to_dump(who: String) -> int:
	return int(data(who).cheats)


## Confianza en Ren por debajo de la cual le deja.
static func trust_floor(who: String) -> float:
	return float(data(who).trust_floor)


## La pareja de `who` (que no es Ren) le ha puesto los cuernos y se ha enterado:
## ¿le perdona? Cuenta los perdonados; perdona hasta `cheats` − 1.
static func forgives_affair(who: String) -> bool:
	var n := int(GameState.get_flag(FORGIVEN_FLAG + who, 0))
	if n + 1 >= cheats_to_dump(who):
		GameState.flags.erase(FORGIVEN_FLAG + who)
		return false
	GameState.set_flag(FORGIVEN_FLAG + who, n + 1)
	return true


## Cada mañana (desde Bonds.morning, antes del cotilleo): lo que hacen los que
## están en despecho. Devuelve [{kind: ex_text|ex_back|couple|ex_over, a, b?}]:
## ex_text = hoy le escribe (la pantalla pone su `despecho_movil`), couple = rebote.
static func morning() -> Array[Dictionary]:
	_rng.randomize()
	var out: Array[Dictionary] = []
	for key: String in GameState.flags.keys():
		if not key.begins_with(FLAG) or key.begins_with(DAY_FLAG) or key.begins_with(SEEN_FLAG):
			continue
		var who := key.substr(FLAG.length())
		if not active(who):
			continue
		var d := data(who)
		var days := days_since(who)
		if days > HeartbreakDB.DAYS or Romance.partner_of(who) == PROTAGONIST:
			end(who)
			Bitacora.nota("Despecho", "A %s se le pasa el despecho." % Bitacora.who(who))
			out.append({"kind": "ex_over", "a": who})
			continue
		if days >= 1 and days <= int(d.texts) and _rng.randf() < float(d.text_chance):
			Bitacora.nota("Despecho", "%s le escribe a Ren (día %d)." % [Bitacora.who(who), days])
			out.append({"kind": "ex_text", "a": who})
		if int(d.back_day) > 0 and days >= int(d.back_day) and not GameState.flags.has(BACK_FLAG + who) \
				and Romance.partner_of(who) == "":
			GameState.set_flag(BACK_FLAG + who)
			Bitacora.nota("Despecho", "%s quiere volver con Ren. Se lo dirá al hablar." % Bitacora.who(who))
			out.append({"kind": "ex_back", "a": who})
		if Romance.partner_of(who) == "" and _rng.randf() < float(d.rebound):
			var other := _rebound_with(who)
			if other != "":
				_rebound(who, other)
				Bitacora.nota("Despecho", "%s se lía con %s por despecho." % [Bitacora.who(who), Bitacora.who(other)])
				out.append({"kind": "couple", "a": who, "b": other})
	return out


## Alguien con quien liarse por despecho: le conoce, se atraen, está libre y se
## tienen algo de afecto. El que más.
static func _rebound_with(who: String) -> String:
	var best := ""
	for other: String in NpcLife.acquaintances(who):
		if other == PROTAGONIST or Romance.partner_of(other) != "":
			continue
		if Social.value(who, other, "afecto") < HeartbreakDB.REBOUND_AFFECTION \
				or Social.value(other, who, "afecto") < HeartbreakDB.REBOUND_AFFECTION * 0.75:
			continue
		if best == "" or Social.value(who, other, "atraccion") > Social.value(who, best, "atraccion"):
			best = other
	return best


static func _rebound(who: String, other: String) -> void:
	GameState.partners[who] = other
	GameState.partners[other] = who
	RelationEvents.record_couple(who, other)
	GameState.set_flag(REBOUND_FLAG + who, other)
	GameState.set_flag(Bonds.NEW_COUPLE + other, who)   # el otro lo cuenta contento
	GameState.flags.erase(BACK_FLAG + who)
