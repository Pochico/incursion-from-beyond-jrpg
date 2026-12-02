class_name StoryRules
extends RefCounted
## El selector de conversaciones: lee las reglas «# cuando:» que van debajo de
## cada cue de los .dialogue y, para un personaje y un momento, puntúa cuáles se
## cumplen. Lo usa el autoload Story (Story.pick / Story.candidates), que guarda
## las constantes que también lee el editor web (TIERS, CRITERION_WEIGHTS,
## ACTION_MOMENTS, GENERAL).
##
## Si cambias cómo se elige (condiciones, pesos, desempates, sintaxis), cambia
## también el motor del editor de diálogos (docs/editor-dialogos/motor.js, rama
## herramientas/editor-dialogos) y pasa la prueba de paridad (ver CLAUDE.md).
##
## Criterios:
##   una vez | visto CUE | sabe EVENTO | flag NOMBRE | presente ID   (con «no» delante: negados)
##   fase >= X | tramo >= X | afecto >= N (cualquier dimensión)   (=, !=, <, >, <=, >=)
##   hoy >= N   (interacciones de cualquier tipo hoy con el personaje, incluida la actual)
##   veces >= N (veces que se ha hecho hoy esta misma acción, incluida la actual)
##   ánimo = a|b | ánimo != a|b
##   resultado = gana|pierde   (dato del momento)

var rules := {}       ## momento -> [{cue, file, criteria: Array[Dictionary]}]
var cue_files := {}   ## cue -> archivo (sin extensión)


## Lee todos los .dialogue de `dir` (los que empiezan por «_» no).
func load_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("Story: no existe %s" % dir_path)
		return
	for f in dir.get_files():
		if f.get_extension() == "dialogue" and not f.begins_with("_"):
			parse_file(f.get_basename(), FileAccess.get_file_as_string(dir_path + f))


func parse_file(file: String, text: String) -> void:
	var current := ""
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("~ "):
			current = line.substr(2).strip_edges()
			cue_files[current] = file
		elif line.begins_with("# cuando:") and current != "":
			var parts := line.substr(9).split(",")
			var moment := parts[0].strip_edges()
			var criteria: Array[Dictionary] = []
			for i in range(1, parts.size()):
				var crit := parse_criterion(parts[i].strip_edges())
				if crit.is_empty():
					push_error("Story: condición no válida «%s» en %s (%s)" % [parts[i], current, file])
				else:
					criteria.append(crit)
			if not rules.has(moment):
				rules[moment] = []
			rules[moment].append({"cue": current, "file": file, "criteria": criteria})


## Todas las reglas que se consideran para `who` y `moment`, con su puntuación:
## [{rule, score, best}]. `score` es -1 si la regla no se cumple; `best` marca las
## ganadoras (si hay varias, Story.pick elige una al azar). `s` es quien responde
## las consultas (seen, knows, flag, present, phase_index, tier, mood, today,
## times_today, value): Story con la partida actual, o un estado simulado.
func candidates(who: String, moment: String, context: Dictionary, s: Object) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var best_score := -1
	for rule: Dictionary in rules.get(moment, []):
		# Las reglas genéricas (general.dialogue) valen para cualquiera.
		if rule.file != who and rule.file != Story.GENERAL:
			continue
		var score := _score(rule, who, moment, context, s)
		if score >= 0:
			# A igualdad, lo del propio personaje gana a lo genérico.
			score = score * 2 + (1 if rule.file == who else 0)
			best_score = maxi(best_score, score)
		out.append({"rule": rule, "score": score, "best": false})
	for c: Dictionary in out:
		c.best = best_score >= 0 and c.score == best_score
	return out


## Peso de las condiciones que cumple la regla; -1 si falla alguna.
func _score(rule: Dictionary, who: String, moment: String, context: Dictionary, s: Object) -> int:
	var score := 0
	for c: Dictionary in rule.criteria:
		if not _check(c, rule.cue, who, moment, context, s):
			return -1
		score += Story.CRITERION_WEIGHTS.get(c.kind, 1)
	return score


func _check(c: Dictionary, cue_name: String, who: String, moment: String, context: Dictionary, s: Object) -> bool:
	var ok := true
	match c.kind:
		"once":
			ok = not s.seen(cue_name)
		"seen":
			ok = s.seen(c.arg)
		"knows":
			ok = s.knows(who, c.arg)
		"flag":
			ok = s.flag(c.arg)
		"present":
			ok = s.present(c.arg)
		"phase":
			ok = _compare(s.phase_index(), c.op, GameState.PHASES.find(c.arg))
		"tier":
			ok = _compare(Story.TIERS.find(s.tier(who)), c.op, Story.TIERS.find(c.arg))
		"mood":
			ok = s.mood(who) in c.arg.split("|") if c.op == "=" else not s.mood(who) in c.arg.split("|")
		"today":
			ok = _compare(s.today(who), c.op, int(c.arg))
		"times":
			ok = _compare(s.times_today(who, moment), c.op, int(c.arg))
		"dim":
			ok = _compare(s.value(who, c.dim), c.op, float(c.arg))
		"context":
			ok = str(context.get(c.key, "")) in c.arg.split("|")
	return ok != c.negate


static func _compare(a: float, op: String, b: float) -> bool:
	match op:
		">=": return a >= b
		"<=": return a <= b
		">": return a > b
		"<": return a < b
		"!=": return a != b
	return a == b


static func parse_criterion(text: String) -> Dictionary:
	var negate := false
	if text.begins_with("no "):
		negate = true
		text = text.substr(3).strip_edges()
	if text == "una vez":
		return {"kind": "once", "negate": negate}
	for word in ["visto", "sabe", "flag", "presente"]:
		if text.begins_with(word + " "):
			var kinds := {"visto": "seen", "sabe": "knows", "flag": "flag", "presente": "present"}
			return {"kind": kinds[word], "arg": text.substr(word.length() + 1).strip_edges(), "negate": negate}
	for op in [">=", "<=", "!=", "=", ">", "<"]:
		var i := text.find(op)
		if i < 0:
			continue
		var key := text.substr(0, i).strip_edges()
		var arg := text.substr(i + op.length()).strip_edges()
		match key:
			"fase": return {"kind": "phase", "op": op, "arg": arg, "negate": negate}
			"tramo": return {"kind": "tier", "op": op, "arg": arg, "negate": negate}
			"hoy": return {"kind": "today", "op": op, "arg": arg, "negate": negate}
			"veces": return {"kind": "times", "op": op, "arg": arg, "negate": negate}
			"ánimo", "animo": return {"kind": "mood", "op": op, "arg": arg, "negate": negate}
			"resultado": return {"kind": "context", "key": "resultado", "arg": arg, "negate": negate}
		if Social.DIMENSIONS.has(key):
			return {"kind": "dim", "dim": key, "op": op, "arg": arg, "negate": negate}
		return {}
	return {}
