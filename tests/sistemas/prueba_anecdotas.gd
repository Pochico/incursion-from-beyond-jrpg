extends Prueba
## Anécdotas de las quedadas sin Ren (Anecdotes): qué pasa, quién lo cuenta,
## cuándo, que no siempre, y lo que contesta Ren.

const GENTE: Array[String] = ["kenji", "yuna", "rika", "shiori", "akane", "kaito", "emi"]


func _amigos(ids: Array) -> void:
	for id: String in ids:
		Acquaintance.befriend(id)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if not NpcLife.knows(ids[i], ids[j]):
				NpcLife.meet(ids[i], ids[j])


func _plan(who: Array) -> Dictionary:
	return {"day": GameState.day_number(), "slot": "tarde", "activity": "recreativas", "place": "galeria", "who": who}


func _tipos(incidents: Array) -> Array:
	return incidents.map(func(n: Dictionary) -> String: return n.type)


func prueba_lo_que_pasa_en_una_quedada() -> void:
	var o := _plan(["shiori", "yuna"])
	var roce := {"speaker": "shiori", "style": "dominante", "target": "yuna", "reactions": {"yuna": {"respeto": -1.0, "resentimiento": 0.5}}}
	ok("roce" in _tipos(Anecdotes.from_outing(o, [roce], [], {})), "una frase que sienta mal es un roce")
	var dos := Anecdotes.from_outing(o, [roce, roce], [], {})
	ok("discusion" in _tipos(dos), "dos seguidas, una discusión")
	var risa := {"speaker": "yuna", "style": "bromista", "target": "shiori", "reactions": {"shiori": {"afecto": 2.0}}}
	ok("risas" in _tipos(Anecdotes.from_outing(o, [risa], [], {})), "una broma que gusta mucho, risas")
	var pelea := Anecdotes.from_outing(o, [roce], [{"kind": "feud", "a": "shiori", "b": "yuna"}], {})
	ok("pelea" in _tipos(pelea), "si se pelean, pelea")
	for n: Dictionary in pelea:
		if n.type == "pelea":
			igual(n.style, "dominante", "y se sabe cómo empezó")
			igual(n.sev, 3, "y es de lo más gordo")
	var tejos := [{"kind": "flirt", "a": "rika", "b": "kenji", "follows": true, "couple": false, "seen": ["yuna"], "broke_up": "", "by_partner": false}]
	ok("celos" in _tipos(Anecdotes.from_outing(o, [], tejos, {})), "unos tejos delante de la pareja, celos")
	tejos[0].broke_up = "yuna"
	ok("ruptura" in _tipos(Anecdotes.from_outing(o, [], tejos, {})), "y si le deja, ruptura")
	ok("aburrido" in _tipos(Anecdotes.from_outing(o, [], [], {"yuna": -1, "shiori": 1})), "si alguien no se lo pasa bien, se aburre")
	ok("bien" in _tipos(Anecdotes.from_outing(o, [], [], {"yuna": 1, "shiori": 0})), "si sí, bien")


func prueba_lo_gordo_se_cuenta_y_la_otra_parte_da_su_version() -> void:
	_amigos(["shiori", "yuna", "kenji"])
	var n := Anecdotes.from_outing(_plan(["shiori", "yuna", "kenji"]), [], [{"kind": "feud", "a": "shiori", "b": "yuna"}], {})
	Anecdotes.plan(n)
	var cola: Array = GameState.get_flag(Anecdotes.QUEUE_FLAG, [])
	var pelea := cola.filter(func(i: Dictionary) -> bool: return i.type == "pelea")
	ok(pelea.size() >= 1, "una pelea casi siempre se cuenta")
	if pelea.size() >= 2:
		ok(pelea[1].second == pelea[0].teller, "y la otra versión sabe quién lo contó antes")
		ok(int(pelea[1].slot) > int(pelea[0].slot), "más tarde")
		ok(pelea[0].teller != pelea[1].teller, "otra persona")
	igual(int(pelea[0].slot) if not pelea.is_empty() else -1, 0, "lo gordo, nada más levantarse")


func prueba_no_siempre_cuentan_algo() -> void:
	_amigos(["kenji", "rika"])
	var contadas := 0
	for i in 200:
		GameState.flags.erase(Anecdotes.QUEUE_FLAG)
		var n := Anecdotes.from_outing(_plan(["kenji", "rika"]), [], [], {"kenji": 1, "rika": 0})
		n = n.filter(func(x: Dictionary) -> bool: return x.type == "bien")
		Anecdotes.plan(n)
		contadas += (GameState.get_flag(Anecdotes.QUEUE_FLAG, []) as Array).size()
	ok(contadas > 5 and contadas < 120, "un buen plan sin más se cuenta solo a veces (%d de 200)" % contadas)


func prueba_como_mucho_unas_pocas_al_dia_y_sin_desconocidos() -> void:
	_amigos(GENTE)
	var news: Array = []
	for pair: Array in [["kenji", "rika"], ["akane", "emi"], ["shiori", "kaito"], ["yuna", "kenji"], ["rika", "akane"]]:
		news.append_array(Anecdotes.from_outing(_plan(pair), [], [{"kind": "feud", "a": pair[0], "b": pair[1]}], {}))
	Anecdotes.plan(news)
	var historias := (GameState.get_flag(Anecdotes.QUEUE_FLAG, []) as Array).filter(func(i: Dictionary) -> bool: return i.second == "")
	ok(historias.size() <= AnecdoteDB.MAX_PER_DAY, "no le escriben todos a la vez")
	# Alguien que Ren no conoce no sale con nombre.
	GameState.flags.erase(Anecdotes.QUEUE_FLAG)
	var raro := Anecdotes.from_outing(_plan(["kenji", "akane"]), [], [{"kind": "feud", "a": "kenji", "b": "akane"}], {})
	GameState.acquaintance.erase("akane")   # Ren no sabe quién es
	Anecdotes.plan(raro)
	# Puede contar una tontería suya (un suceso de solo él), pero sin nombrar a Akane
	# ni decir «fui con…» (bien/aburrido).
	for item: Dictionary in GameState.get_flag(Anecdotes.QUEUE_FLAG, []):
		ok(not "akane" in [item.a, item.b, item.c], "de quien Ren no conoce no se cuenta nada")
		ok(not item.type in ["bien", "aburrido"], "ni que fueron juntos")


func prueba_llegan_en_su_franja() -> void:
	GameState.time_slot = 0
	GameState.set_flag(Anecdotes.QUEUE_FLAG, [
		{"teller": "kenji", "type": "bien", "slot": 0, "day": GameState.day_number(), "sev": 0},
		{"teller": "rika", "type": "bien", "slot": 2, "day": GameState.day_number(), "sev": 0},
	])
	igual(Anecdotes.due().size(), 1, "por la mañana, la de la mañana")
	igual(Anecdotes.due().size(), 0, "y no se repite")
	GameState.time_slot = 2
	igual(Anecdotes.due().size(), 1, "por la tarde, la de la tarde")


func _pregunta(teller: String, type: String, a: String, b: String, ask: String, sev := 2) -> Dictionary:
	var q := {"teller": teller, "type": type, "a": a, "b": b, "c": "", "role": Anecdotes._role({"a": a, "b": b, "c": ""}, teller),
		"ask": ask, "sev": sev, "who": [a, b], "activity": "recreativas", "heard": false, "second": "", "insult": "", "day": GameState.day_number()}
	GameState.set_flag(Anecdotes.QUESTION_FLAG + teller, q)
	return q


func prueba_ren_contesta() -> void:
	_amigos(["yuna", "shiori", "kenji"])
	_pregunta("yuna", "discusion", "shiori", "yuna", "bando")
	var r := Anecdotes.replies("yuna")
	igual(r.size(), 3, "con quién va Ren: los dos y no meterse")
	var antes := Social.value("yuna", "ren", "afecto")
	var mia: Dictionary = r.filter(func(o: Dictionary) -> bool: return o.get("side", "") == "yuna")[0]
	ok(not Anecdotes.answer("yuna", mia).is_empty(), "responde")
	ok(Social.value("yuna", "ren", "afecto") > antes, "darle la razón le sienta bien")
	ok(Anecdotes.replies("yuna").is_empty(), "y ya no pregunta")
	_pregunta("yuna", "discusion", "shiori", "yuna", "bando")
	antes = Social.value("yuna", "ren", "afecto")
	Anecdotes.answer("yuna", Anecdotes.replies("yuna").filter(func(o: Dictionary) -> bool: return o.get("side", "") == "shiori")[0])
	ok(Social.value("yuna", "ren", "afecto") < antes, "quitársela, mal")
	# Si los ve juntos, se lo cuela.
	_pregunta("kenji", "chispa", "shiori", "yuna", "pareja", 1)
	antes = Social.value("shiori", "yuna", "atraccion")
	Anecdotes.answer("kenji", Anecdotes.replies("kenji")[0])
	ok(Social.value("shiori", "yuna", "atraccion") > antes, "«hacen buena pareja» anima un poco")
	# Sin contestar, caduca; si era gordo, escuece.
	_pregunta("kenji", "pelea", "shiori", "yuna", "bando", 3)
	antes = Social.value("kenji", "ren", "afecto")
	Anecdotes.plan([])
	ok(Anecdotes.question("kenji").is_empty(), "la pregunta caduca al día siguiente")
	ok(Social.value("kenji", "ren", "afecto") < antes, "dejarle en visto escuece")


# --- Que todo se diga -----------------------------------------------------------------------

var _textos: Array[String] = []


func _recorrer(cue: String) -> int:
	var res: DialogueResource = Story.cue(cue).resource
	var line: DialogueLine = await DialogueManager.get_next_dialogue_line(res, cue)
	var n := 0
	while line != null and n < 40:
		n += 1
		_textos.append(line.text)
		line = await DialogueManager.get_next_dialogue_line(res, line.next_id)
	return n


func prueba_las_historias_se_dicen() -> void:
	_amigos(GENTE)
	Acquaintance.introduce("hana")
	# Lo que usan los textos existe en Story.
	var texto := FileAccess.get_file_as_string("res://src/dialogue/anecdotas.dialogue")
	var re := RegEx.create_from_string("Story\\.(\\w+)\\(")
	for m in re.search_all(texto):
		ok(Story.has_method(m.get_string(1)), "Story.%s existe" % m.get_string(1))
	var roles := {"a": "kenji", "b": "rika", "c": "yuna"}
	for type: String in AnecdoteDB.KINDS:
		for role in ["a", "b", "c", "testigo"]:
			for activity in AnecdoteDB.ACTIVITY_PHRASE:
				for style in AnecdoteDB.CLASH_STYLES:
					for flags in [[true, true], [false, false], [true, false]]:
						var teller: String = roles.get(role, "akane")
						var item := {"type": type, "a": "kenji", "b": "rika", "c": "yuna" if type in ["celos", "ruptura"] else "",
							"who": ["kenji", "rika", "yuna", "akane", "hana"], "activity": activity, "style": style, "good": flags[0],
							"follows": flags[1], "by_partner": flags[0], "sev": AnecdoteDB.sev(type), "teller": teller, "role": role,
							"heard": role == "testigo", "second": "emi" if flags[1] else "", "insult": "kenji" if teller != "kenji" else "rika",
							"ask": String(AnecdoteDB.kind(type).ask) if flags[0] else "", "day": GameState.day_number()}
						if activity != "recreativas" and type != "suceso":
							continue   # el sitio solo cambia los sucesos
						if style != "cortante" and not type in ["roce", "discusion", "pelea"]:
							continue
						Anecdotes.current = item
						Story.speaker = CharacterDB.display_name(teller)
						for c: String in Anecdotes.cues(item):
							if Story.has_cue(c):
								_textos.clear()
								ok(await _recorrer(c) > 0, "%s (%s, %s, %s) se dice" % [c, role, activity, style])
								for t: String in _textos:
									ok(t.strip_edges() != "" and not "{{" in t, "%s: «%s» sale bien" % [c, t])
							elif not c.ends_with("_anecdota_entrada"):
								ok(false, "falta %s" % c)
	# Lo que dice Ren al contestar y cómo le sienta a cada uno.
	for ask in ["bando", "pareja", "invita"]:
		for answer in ["bando", "neutral", "pareja_si", "pareja_no", "invita_si"]:
			for verdict in ["a_favor", "en_contra", "neutral"]:
				for who in GENTE:
					Anecdotes.current = {"ask": ask, "answer": answer, "verdict": verdict, "side": who, "teller": who, "a": "kenji", "b": "rika"}
					Story.speaker = CharacterDB.display_name(who)
					ok(await _recorrer("anecdota_ren") > 0, "anecdota_ren (%s, %s) se dice" % [ask, answer])
					ok(Story.has_cue(who + "_anecdota_respuesta"), "%s contesta con su voz" % who)
					ok(await _recorrer(who + "_anecdota_respuesta") > 0, "%s_anecdota_respuesta (%s) se dice" % [who, verdict])
					ok(await _recorrer("anecdota_respuesta") > 0, "la genérica también")
	for who in GENTE:
		ok(Story.has_cue(who + "_anecdota_entrada"), "%s empieza a contar con su voz" % who)
	Anecdotes.current = {}


func prueba_llegan_al_movil() -> void:
	var w: WorldScreen = (load("res://src/screens/mundo/world_screen.tscn") as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 30:
		await arbol().process_frame
	_amigos(["kenji", "rika", "yuna"])
	GameState.time_slot = 0
	GameState.set_flag(Anecdotes.QUEUE_FLAG, [{"teller": "kenji", "type": "pelea", "a": "rika", "b": "yuna", "c": "",
		"who": ["kenji", "rika", "yuna"], "activity": "westlake", "style": "cortante", "sev": 3, "role": "testigo",
		"heard": false, "second": "", "insult": "rika", "ask": "bando", "slot": 0, "day": GameState.day_number()}])
	var antes: int = GameState.messages.get("kenji", []).size()
	var estado := {"hecho": false, "quien": []}
	var repartir := func() -> void:
		estado.quien = await w.tiempo.deliver_anecdotes()
		estado.hecho = true
	repartir.call()
	ok(await esperar(estado), "se reparten")
	igual(estado.quien, ["kenji"], "escribe Kenji")
	ok(GameState.messages.get("kenji", []).size() >= antes + 4, "con varios mensajes, que es gordo")
	ok(not Anecdotes.replies("kenji").is_empty(), "y le pregunta a Ren")
	w.queue_free()
