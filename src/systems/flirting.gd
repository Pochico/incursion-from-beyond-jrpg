class_name Flirting
extends RefCounted
## Tirarse los tejos por su cuenta: los demás se lanzan, a Ren o entre ellos,
## delante del resto, si les atrae lo bastante y su carácter y la situación lo
## permiten. Sin interfaz: WorldFlirts (mundo_tejos.gd) pone las escenas y NpcLife
## lo usa en los planes sin Ren. Datos en FlirtDB; diseño en «Tirarse los tejos»
## de personajes_y_relaciones.md.
##
## - Quién puede: los del grupo, Kaito, Emi y los extras (Ren solo recibe: lo
##   suyo lo elige el jugador con «Ligar»). Cualquiera con cualquiera: no hay
##   orientación en las fichas.
## - Cuándo (`can`): le atrae (`ATTRACTION`, o menos si es su pareja) y le aprecia;
##   no están peleados; si tiene pareja, según su fidelidad; los cortados
##   (atrevimiento bajo) solo con poca gente delante; tirarle los tejos a alguien
##   con su pareja delante, solo los muy atrevidos. El ánimo pesa en la probabilidad,
##   y el despecho también (el ex que quiere volver va a por Ren; el orgulloso liga
##   con otra persona delante de Ren).
## - Qué pasa (`resolve`): quien recibe le sigue el rollo o corta (Jealousy.follows);
##   si sigue, sube la atracción de los dos (lo que luego puede acabar en pareja en
##   Bonds); si corta, a quien se lanzó le escuece. Las parejas que lo ven
##   reaccionan con sus celos (Jealousy.on_flirt con quien se lanza).

const PROTAGONIST := "ren"
const SEEN_KIND := "tejos"
const SLOT_FLAG := "tejos_franja"
## Pendiente de preguntar por el móvil: `tejos_movil:<testigo>` = {from, to, tone, follows, couple}.
const TEXT_FLAG := "tejos_movil:"

## El último: {from, to, tone, follows, couple}. Para las escenas (Story.tejos_*).
static var last: Dictionary = {}
static var _rng := RandomNumberGenerator.new()


## Quién puede tirar los tejos (con ficha y de la edad de Ren).
static func flirters() -> Array[String]:
	var out: Array[String] = []
	out.append_array(LifeDB.PLANNERS)
	out.append_array(LifeDB.EXTRAS)
	return out


## Atrevimiento de `who`, de 0 a 1 (FlirtDB.BOLDNESS_TRAITS o `citas.atrevimiento`).
static func boldness(who: String) -> float:
	var p := CharacterDB.profile(who)
	var own: Variant = p.get("citas", {}).get("atrevimiento", null)
	if own != null:
		return clampf(float(own), 0.0, 1.0)
	var traits: Dictionary = p.get("traits", {})
	var out := 0.0
	for t: String in FlirtDB.BOLDNESS_TRAITS:
		out += float(FlirtDB.BOLDNESS_TRAITS[t]) * float(traits.get(t, 50)) / 100.0
	return out


## ¿Se conocen lo bastante para esto?
static func _know(a: String, b: String) -> bool:
	if b == PROTAGONIST:
		return Acquaintance.is_known(a)
	return NpcLife.knows(a, b)


## ¿Puede `from` tirarle los tejos a `to` delante de `present`? (sin el azar)
static func can(from: String, to: String, present: Array) -> bool:
	if from == to or from == PROTAGONIST or not from in flirters() or not (to in flirters() or to == PROTAGONIST):
		return false
	if not _know(from, to) or NpcLife.feuding(from, to):
		return false
	if to == PROTAGONIST and Heartbreak.silent(from):
		return false
	var att := Social.value(from, to, "atraccion")
	var mine := Romance.partner_of(from)
	var bold := boldness(from)
	var witnesses := present.filter(func(p: String) -> bool: return p != from and p != to).size()
	if mine == to:
		if att < FlirtDB.PARTNER_ATTRACTION:
			return false
	else:
		var need := FlirtDB.ATTRACTION
		if _shows_off(from, to, present):
			need *= 0.6   # despecho: liga para que lo vea Ren
		if att < need or Social.value(from, to, "afecto") < FlirtDB.AFFECTION:
			return false
		if mine != "":
			if Fidelity.is_faithful(from):
				return false
			if mine in present:
				if not Fidelity.is_unfaithful(from) or bold < FlirtDB.CHEAT_IN_FRONT_BOLDNESS:
					return false
			elif not Fidelity.is_unfaithful(from) and att < FlirtDB.NORMAL_AWAY_ATTRACTION:
				return false
		var theirs := Romance.partner_of(to)
		if theirs != "" and theirs != from and theirs in present and bold < FlirtDB.TARGET_PARTNER_BOLDNESS:
			return false
	if bold < FlirtDB.SHY_BOLDNESS and witnesses > FlirtDB.SHY_AUDIENCE and att < FlirtDB.SHY_OVERRIDE:
		return false
	return true


## Despecho: `from` es ex de Ren, orgulloso o tóxico, y Ren lo ve.
static func _shows_off(from: String, to: String, present: Array) -> bool:
	return to != PROTAGONIST and PROTAGONIST in present and Heartbreak.active(from) \
			and Heartbreak.current(from) in FlirtDB.EX_SHOWS_OFF


## Peso de que `from` se lance a `to` ahora (para el sorteo).
static func weight(from: String, to: String, present: Array) -> float:
	var w := FlirtDB.CHANCE * float(FlirtDB.MOOD.get(Social.mood(from).id, 1.0))
	w *= 0.5 + boldness(from)
	w *= 1.0 + maxf(0.0, Social.value(from, to, "atraccion") - FlirtDB.ATTRACTION) / 50.0
	if to == PROTAGONIST and Heartbreak.active(from) and Heartbreak.current(from) in FlirtDB.EX_WANTS_BACK:
		w *= FlirtDB.EX_BONUS
	if _shows_off(from, to, present):
		w *= FlirtDB.EX_BONUS
	return w


## Tono: «pareja» (a su pareja), «descarado» o «sutil».
static func tone(from: String, to: String) -> String:
	if Romance.partner_of(from) == to:
		return "pareja"
	if boldness(from) >= FlirtDB.BLATANT_BOLDNESS and Social.value(from, to, "atraccion") >= FlirtDB.BLATANT_ATTRACTION:
		return "descarado"
	return "sutil"


## Sortea si alguien de `present` se lanza ahora. {} si nadie; si no, {from, to, tone}.
static func pick(present: Array) -> Dictionary:
	_rng.randomize()
	var options: Array = []
	var total := 0.0
	for from: String in present:
		if flirts_today(from) >= FlirtDB.PER_FLIRTER_DAY:
			continue
		for to: String in present:
			if can(from, to, present):
				var w := weight(from, to, present)
				options.append([from, to, w])
				total += w
	if options.is_empty() or _rng.randf() >= minf(total, 0.9):
		return {}
	var r := _rng.randf() * total
	for o: Array in options:
		r -= float(o[2])
		if r <= 0.0:
			return {"from": o[0], "to": o[1], "tone": tone(o[0], o[1])}
	var o: Array = options.back()
	return {"from": o[0], "to": o[1], "tone": tone(o[0], o[1])}


## Cuántas veces se ha lanzado `who` hoy.
static func flirts_today(who: String) -> int:
	return GameState.events.count({"kind": SEEN_KIND, "actor": who, "date": GameState.date})


## Delante de Ren (WorldFlirts): como mucho FlirtDB.PER_SLOT por franja y sitio.
static func now() -> Dictionary:
	var key := "%d:%d:%s" % [GameState.day_number(), GameState.time_slot, GameState.location_id]
	var flag: Variant = GameState.get_flag(SLOT_FLAG, "")
	var used := 0
	if flag is String and String(flag).begins_with(key + "|"):
		used = int(String(flag).get_slice("|", 1))
	if used >= FlirtDB.PER_SLOT:
		return {}
	var f := pick(Social.present())
	if f.is_empty():
		return {}
	GameState.set_flag(SLOT_FLAG, "%s|%d" % [key, used + 1])
	start(f.from, f.to, f.tone)
	return f


## Empieza uno (las escenas leen `last`). Si va a Ren, Ren contesta en la escena
## (`Story.flirt_back`); si no, se decide ya si le sigue el rollo.
static func start(from: String, to: String, t: String = "") -> void:
	last = {"from": from, "to": to, "tone": t if t != "" else tone(from, to), "couple": Romance.partner_of(from) == to,
		"follows": false if to == PROTAGONIST else Jealousy.follows(to, from)}


## Ren contesta a los tejos (desde `<id>_tejos_ren`).
static func answer(follows: bool) -> void:
	last.follows = follows


## Aplica lo que ha pasado con `last` y devuelve qué parejas presentes lo han visto
## (sin Ren: Ren reacciona en su escena, `ren_ve_tejos`).
static func resolve(present: Array = []) -> Array[String]:
	if last.is_empty():
		return []
	if present.is_empty():
		present = Social.present()
	var from: String = last.from
	var to: String = last.to
	var follows: bool = last.follows
	GameState.record(SEEN_KIND, from, to, {"tone": last.tone, "follows": follows}, present)
	Bitacora.nota("Tejos", "%s le tira los tejos a %s (%s, %s). %s" % [Bitacora.who(from), Bitacora.who(to), last.tone,
			"atrevimiento %d %%" % roundi(boldness(from) * 100.0),
			"Le sigue el rollo." if follows else "Corta."])
	if follows:
		Social.change(from, to, FlirtDB.FOLLOWED, 1.0, "tejos")
		Social.change(to, from, FlirtDB.FOLLOWED, 1.0, "tejos")
		Bitacora.nota("Tejos", "%s y %s se gustan un poco más (los dos: %s)." % [Bitacora.who(from), Bitacora.who(to), Bitacora.dims(FlirtDB.FOLLOWED)])
	elif not last.couple:
		var cut := FlirtDB.CUT.duplicate()
		cut.resentimiento = float(cut.resentimiento) + FlirtDB.CUT_PRIDE * float(CharacterDB.profile(from).get("traits", {}).get("orgullo", 50)) / 100.0
		Social.change(from, to, cut, 1.0, "le_corta")
		Bitacora.nota("Tejos", "A %s le escuece que le corten: %s → %s: %s." % [Bitacora.who(from), Bitacora.who(from), Bitacora.who(to), Bitacora.dims(cut)])
	if last.couple:
		return []
	return Jealousy.on_flirt(to, from, follows, present).filter(func(w: String) -> bool: return w != PROTAGONIST)


## ¿Ve Ren cómo le tiran los tejos a su pareja, o a su pareja tirándoselos a otra persona?
## "a_tu_pareja", "tu_pareja" o "".
static func ren_sees() -> String:
	if last.is_empty() or last.couple:
		return ""
	var mine := Romance.ren_partner()
	if mine == "":
		return ""
	if last.to == mine:
		return "a_tu_pareja"
	if last.from == mine:
		return "tu_pareja"
	return ""


## Alguien de los presentes que aprecia a uno de los dos (aunque sea de amistad) lo
## comenta. {} si nadie; si no, {who, how}: how = "comenta" (ahora, en su escena) o
## "movil" (cortado: lo pregunta después; queda en `tejos_movil:<id>`).
static func witness(present: Array, skip: Array = []) -> Dictionary:
	if last.is_empty() or last.couple:
		return {}
	var best := ""
	var best_aff := FlirtDB.WITNESS_AFFECTION
	for w: String in present:
		if w == PROTAGONIST or w in [last.from, last.to] or w in skip or not w in flirters():
			continue
		for x: String in [last.from, last.to]:
			var aff := Social.value(w, x, "afecto")
			if aff >= best_aff:
				best_aff = aff
				best = w
	if best == "" or _rng.randf() >= FlirtDB.WITNESS_CHANCE:
		return {}
	if boldness(best) >= FlirtDB.WITNESS_BOLDNESS:
		Bitacora.nota("Tejos", "%s lo ha visto y lo comenta en el momento." % Bitacora.who(best))
		return {"who": best, "how": "comenta"}
	if not Acquaintance.is_friend(best):
		return {}
	GameState.set_flag(TEXT_FLAG + best, last.duplicate())
	Bitacora.nota("Tejos", "%s lo ha visto; es de los cortados: se lo preguntará a Ren por el móvil." % Bitacora.who(best))
	return {"who": best, "how": "movil"}


## Preguntas por el móvil pendientes: [{who, flirt}] (y las quita).
static func take_texts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in GameState.flags.keys():
		if key.begins_with(TEXT_FLAG):
			var f: Variant = GameState.flags[key]
			GameState.flags.erase(key)
			if f is Dictionary:
				out.append({"who": key.substr(TEXT_FLAG.length()), "flirt": f})
	return out


## En un plan sin Ren (NpcLife.resolve): alguno se lanza, sin escenas.
static func offscreen(who: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in FlirtDB.PER_OUTING:
		var f := pick(who)
		if f.is_empty():
			break
		start(f.from, f.to, f.tone)
		var couple: bool = last.couple
		var follows: bool = last.follows
		var seen := resolve(who)
		# Para las anécdotas (Anecdotes): quién lo vio y si alguno lo dejó por celos.
		var broke := ""
		for w: String in seen:
			if Jealousy.reaction(w).get("broke_up", false):
				broke = w
		var watcher: String = broke if broke != "" else (seen[0] if not seen.is_empty() else "")
		out.append({"kind": "flirt", "a": f.from, "b": f.to, "follows": follows, "couple": couple,
			"seen": seen, "broke_up": broke,
			"by_partner": watcher != "" and bool(Jealousy.reaction(watcher).get("partner_is_flirter", false))})
	last = {}
	return out
