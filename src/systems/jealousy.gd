class_name Jealousy
extends RefCounted
## Celos al ver ligar: alguien (Ren o cualquiera, ver Flirting) liga con una
## persona y lo ve la pareja de esa persona, o la de quien liga. Sin interfaz: WorldScreen pregunta qué escenas poner y los
## diálogos leen lo que ha pasado con `Story.jealousy_*`. Datos en JealousyDB;
## diseño en «Ligar delante de su pareja» de personajes_y_relaciones.md.
##
## - Quien recibe la caña, con su pareja delante, dice `<id>_ligar_delante` (le sigue
##   el rollo o corta: `follows`).
## - Cada pareja que lo ve (la de quien recibe la caña y la de Ren) reacciona con
##   `<id>_ve_ligar` según su carácter (`citas.celos`) y el nivel: la primera vez del
##   día, aviso; desde la segunda, descarado. Baja lo que siente por quien liga, por
##   su pareja si le sigue el rollo y por la otra persona; si es descarado y le
##   siguen el rollo, puede dejar a su pareja. Si la pareja que liga es Ren, cuenta
##   como cuernos a medias (y, descarado, como unos enteros: `infiel_<id>`).
## - Si no estaba delante, alguien que lo vio se lo puede contar a la mañana
##   siguiente (`le_contaron_ligar_<id>` = con quién; `le_contaron_quien_<id>` = quién
##   se lo dijo) y lo saca en `<id>_hablar_le_contaron`.

const PROTAGONIST := "ren"
const SEEN_KIND := "ve_ligar"
const PENDING_FLAG := "ligar_a_espaldas:"
const TOLD_FLAG := "le_contaron_ligar_"
const TELLER_FLAG := "le_contaron_quien_"
## Ánimo de antes del mosqueo (`celos_animo:<id>` = {id, intensity}): se le pasa al
## día siguiente (ver `morning`), si nada más le ha cambiado el ánimo.
const MOOD_FLAG := "celos_animo:"

## Lo último que vio cada uno: {watcher: {target, level, follows, partner_is_ren, broke_up}}.
static var seen: Dictionary = {}
## Quién reacciona ahora (para las escenas genéricas; lo pone WorldScreen).
static var current := ""
static var _rng := RandomNumberGenerator.new()


## Cómo lleva los celos `who` ahora (según su ánimo).
static func kind(who: String) -> String:
	var entry: Variant = CharacterDB.profile(who).get("citas", {}).get("celos", "")
	if entry is Dictionary:
		entry = entry.get(Social.mood(who).id, entry.get("default", ""))
	return String(entry) if String(entry) in JealousyDB.KINDS else JealousyDB.DEFAULT


## ¿`target` le sigue el rollo a `from`? (le atrae, le aprecia; si es fiel y tiene
## otra pareja, mucho más). Con su propia pareja, siempre.
static func follows(target: String, from: String = PROTAGONIST) -> bool:
	if Romance.partner_of(target) == from:
		return true
	var need := JealousyDB.FOLLOW_ATTRACTION_FAITHFUL if Fidelity.is_faithful(target) else JealousyDB.FOLLOW_ATTRACTION
	return Social.value(target, from, "atraccion") >= need \
			and Social.value(target, from, "afecto") >= JealousyDB.FOLLOW_AFFECTION


## Quienes tienen motivo para ponerse celosos si `from` liga con `target`: la pareja
## de `target` (si no es `from`) y la de `from` (si no es `target`).
static func watchers(target: String, from: String = PROTAGONIST) -> Array[String]:
	var out: Array[String] = []
	var theirs := Romance.partner_of(target)
	if theirs != "" and theirs != from:
		out.append(theirs)
	var mine := Romance.partner_of(from)
	if mine != "" and mine != target and not mine in out:
		out.append(mine)
	return out


## ¿Está delante la pareja de `target`? (entonces su escena es `<id>_ligar_delante`)
static func partner_watching(target: String) -> bool:
	var theirs := Romance.partner_of(target)
	return theirs != "" and theirs != PROTAGONIST and theirs in Social.present()


## `from` (Ren, si no se dice) acaba de ligar con `target`. Aplica lo que toca a cada
## pareja que lo ve y, si liga Ren, deja pendiente a las que no. Devuelve quién lo ha
## visto (para su escena; Ren también puede estar, si es una de las parejas).
## `does_follow`: si `target` le sigue el rollo (sin dato, `follows`).
static func on_flirt(target: String, from: String = PROTAGONIST, does_follow: Variant = null,
		present: Array = []) -> Array[String]:
	_rng.randomize()
	if present.is_empty():
		present = Social.present()
	var out: Array[String] = []
	var f: bool = follows(target, from) if does_follow == null else bool(does_follow)
	for w: String in watchers(target, from):
		if w == PROTAGONIST:
			if w in present:
				Bitacora.nota("Celos", "Ren ve cómo %s." % ("%s le tira los tejos a su pareja, %s" % [Bitacora.who(from), Bitacora.who(target)]
						if Romance.partner_of(target) == PROTAGONIST else "su pareja, %s, le tira los tejos a %s" % [Bitacora.who(from), Bitacora.who(target)]))
				out.append(w)
		elif w in present:
			_react(w, target, f, from, present)
			out.append(w)
		elif from == PROTAGONIST:
			_pending(w, target, present)
		else:
			Bitacora.nota("Celos", "%s no ve a %s ligar con %s." % [Bitacora.who(w), Bitacora.who(from), Bitacora.who(target)])
	return out


## La reacción de `w` (ya calculada en on_flirt) para su escena.
static func reaction(w: String = "") -> Dictionary:
	return seen.get(w if w != "" else current, {})


static func _react(w: String, target: String, does_follow: bool, from: String, present: Array) -> void:
	var times := GameState.events.count({"kind": SEEN_KIND, "actor": w, "date": GameState.date}) + 1
	var level := "descarado" if times >= JealousyDB.BLATANT_FROM else "aviso"
	var k := kind(w)
	var st := JealousyDB.style(k)
	var costs: Dictionary = JealousyDB.COSTS[level]
	# ¿Su pareja es quien liga? (si liga Ren: «partner_is_ren», como antes)
	var partner_is_flirter := Romance.partner_of(w) == from
	var partner_is_ren := partner_is_flirter and from == PROTAGONIST
	GameState.record(SEEN_KIND, w, target, {"level": level, "follows": does_follow, "from": from}, present)
	var line := "%s ve a %s ligar con %s%s. %s. Carácter: %s." % [Bitacora.who(w), Bitacora.who(from), Bitacora.who(target),
			" (y es su pareja)" if partner_is_flirter else ", que es su pareja",
			"Primera vez hoy: aviso" if level == "aviso" else "Ya van %d hoy: descarado" % times, Bitacora.kind(k)]
	line += " %s le sigue el rollo." % Bitacora.who(target) if does_follow else " %s corta." % Bitacora.who(target)
	Bitacora.nota("Celos", line)
	var broke_up := false
	if partner_is_flirter:
		# Su pareja es quien liga.
		_cost(w, from, costs.pareja, float(st.pareja) * 1.5, "liga_delante")
		if does_follow:
			_cost(w, target, costs.rival, float(st.rival), "le_tira_la_caña")
		if level == "descarado":
			if from == PROTAGONIST:
				GameState.set_flag("infiel_" + w, int(GameState.get_flag("infiel_" + w, 0)) + 1)
				Bitacora.nota("Celos", "Le cuenta como unos cuernos a Ren (%d)." % int(GameState.get_flag("infiel_" + w, 0)))
			elif _rng.randf() < float(st.breakup):
				broke_up = _break(w, from, present)
	else:
		# `from` liga con la pareja de `w`.
		_cost(w, from, costs.ren, float(st.ren), "liga_con_su_pareja")
		if does_follow:
			_cost(w, target, costs.pareja, float(st.pareja), "sigue_el_rollo")
			if level == "descarado" and _rng.randf() < float(st.breakup):
				broke_up = _break(w, target, present)
	_upset(w, String(st.mood), 70.0 if level == "descarado" else 50.0)
	seen[w] = {"target": target, "level": level, "follows": does_follow, "partner_is_ren": partner_is_ren,
		"broke_up": broke_up, "kind": k, "from": from, "partner_is_flirter": partner_is_flirter}


## `w` deja a `other` por celos (si es Ren, Ren queda en `ruptura` como cualquiera).
static func _break(w: String, other: String, present: Array) -> bool:
	Romance.break_up(w, other, "celos", present)
	if other != PROTAGONIST:
		GameState.set_flag(Bonds.NEW_BREAKUP + other, w)
	return true


## No estaba: queda pendiente por si alguien de los presentes se lo cuenta.
static func _pending(w: String, target: String, present: Array) -> void:
	var witnesses := present.filter(func(p: String) -> bool: return p != PROTAGONIST and p != target and p != w)
	if witnesses.is_empty():
		Bitacora.nota("Celos", "Ren liga con %s sin que lo vea %s. Nadie más lo ha visto." % [Bitacora.who(target), Bitacora.who(w)])
		return
	GameState.set_flag(PENDING_FLAG + w, {"target": target, "witnesses": witnesses})
	Bitacora.nota("Celos", "Ren liga con %s sin que lo vea %s. Lo han visto: %s." % [Bitacora.who(target), Bitacora.who(w),
			", ".join(witnesses.map(func(p: String) -> String: return Bitacora.who(p)))])


## Cada mañana (desde Bonds.morning): los testigos que aprecian más a la pareja que
## a Ren se lo cuentan. Devuelve [{kind: told_flirt, a: pareja, b: con quién}].
static func morning() -> Array[Dictionary]:
	_calm_down()
	var out: Array[Dictionary] = []
	for key: String in GameState.flags.keys():
		if not key.begins_with(PENDING_FLAG):
			continue
		var w := key.substr(PENDING_FLAG.length())
		var p: Variant = GameState.flags[key]
		GameState.flags.erase(key)
		if not p is Dictionary:
			continue
		var teller := ""
		for x: String in p.get("witnesses", []):
			if Lies.affinity(x, w) >= Lies.affinity(x, PROTAGONIST) + JealousyDB.TELL_MARGIN:
				if teller == "" or Lies.affinity(x, w) > Lies.affinity(teller, w):
					teller = x
		var target: String = p.get("target", "")
		if teller == "":
			Bitacora.nota("Celos", "Nadie le cuenta a %s lo de Ren con %s." % [Bitacora.who(w), Bitacora.who(target)])
			continue
		GameState.set_flag(TOLD_FLAG + w, target)
		GameState.set_flag(TELLER_FLAG + w, teller)
		var st := JealousyDB.style(kind(w))
		var costs: Dictionary = JealousyDB.COSTS.aviso
		if Romance.partner_of(w) == PROTAGONIST:
			_cost(w, PROTAGONIST, costs.pareja, float(st.pareja), "le_contaron_ligar")
		else:
			_cost(w, PROTAGONIST, costs.ren, float(st.ren), "le_contaron_ligar")
		Bitacora.nota("Celos", "%s le cuenta a %s que Ren ligó con %s." % [Bitacora.who(teller), Bitacora.who(w), Bitacora.who(target)])
		out.append({"kind": "told_flirt", "a": w, "b": target})
	return out


## Se mosquea: guarda el ánimo de antes (el primero del día) para devolvérselo mañana.
static func _upset(w: String, mood_id: String, intensity: float) -> void:
	if not GameState.flags.has(MOOD_FLAG + w):
		GameState.set_flag(MOOD_FLAG + w, Social.mood(w).duplicate())
	Social.set_mood(w, mood_id, intensity)
	GameState.set_flag(MOOD_FLAG + w + ":ahora", {"id": mood_id, "intensity": intensity})


## A la mañana siguiente se le pasa el mosqueo (si sigue con el ánimo que le dejaron
## los celos; si otra cosa se lo ha cambiado, manda esa).
static func _calm_down() -> void:
	for key: String in GameState.flags.keys():
		if not key.begins_with(MOOD_FLAG) or key.ends_with(":ahora"):
			continue
		var w := key.substr(MOOD_FLAG.length())
		var before: Variant = GameState.flags[key]
		var after: Variant = GameState.flags.get(key + ":ahora", {})
		GameState.flags.erase(key)
		GameState.flags.erase(key + ":ahora")
		var m := Social.mood(w)
		if before is Dictionary and after is Dictionary and m.id == after.get("id", "") \
				and is_equal_approx(float(m.intensity), float(after.get("intensity", -1.0))):
			Social.set_mood(w, String(before.get("id", "tranquilo")), float(before.get("intensity", 30.0)))
			Bitacora.nota("Celos", "A %s se le pasa el mosqueo." % Bitacora.who(w))


static func _cost(who: String, to: String, base: Dictionary, mult: float, cause: String) -> void:
	var d := {}
	for dim: String in base:
		d[dim] = float(base[dim]) * mult
	Social.change(who, to, d, 1.0, cause)
	Bitacora.nota("Celos", "%s → %s: %s." % [Bitacora.who(who), Bitacora.who(to), Bitacora.dims(d)])
