extends Prueba
## Desamor y despecho (Heartbreak): cada uno se lo toma a su manera y según su ánimo.

const GENTE: Array[String] = ["kenji", "yuna", "rika", "shiori", "akane", "kaito", "emi"]


func _salir_con(who: String) -> void:
	GameState.partners = {"ren": who, who: "ren"}
	GameState.set_flag("pareja_" + who)


func _mananas(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		GameState.advance_days(1)
		out.append_array(Heartbreak.morning())
	return out


func prueba_el_caracter_cambia_con_el_animo() -> void:
	igual(Heartbreak.style("rika"), "orgulloso", "Rika, de normal, orgullosa")
	Social.set_mood("rika", "triste", 80.0)
	igual(Heartbreak.style("rika"), "dependiente", "triste, dependiente")
	Social.set_mood("rika", "irritado", 80.0)
	igual(Heartbreak.style("rika"), "agresivo", "enfadada, agresiva")
	for who in GENTE:
		ok(Heartbreak.style(who) in HeartbreakDB.KINDS, "%s tiene carácter en el desamor" % who)


func prueba_cada_uno_tiene_sus_escenas() -> void:
	for who in GENTE:
		for cue in ["_hablar_despecho", "_despecho_movil", "_movil_ex", "_no_quiere_ex", "_hablar_pareja", "_hablar_pillado_lio"]:
			ok(Story.has_cue(who + cue), "existe %s%s" % [who, cue])


func prueba_ren_la_deja_y_no_lo_acepta() -> void:
	_salir_con("emi")
	Social.set_mood("emi", "tranquilo", 30.0)   # contenta sería orgullosa
	Story.break_up_with("emi")
	igual(Heartbreak.current("emi"), "dependiente", "se guarda cómo era al dejarla, no la tristeza de después")
	ok(Heartbreak.active("emi"), "queda en despecho")
	igual(Story.pick("emi", "hablar").get("cue", ""), "emi_hablar_despecho", "la primera charla es la del despecho")
	Story.set_flag("despecho_visto_emi")
	var news := _mananas(3)
	ok(news.any(func(n: Dictionary) -> bool: return n.kind == "ex_back"), "a los días pide volver")
	igual(Story.pick("emi", "hablar").get("cue", ""), "emi_hablar_volver", "y lo dice en persona")
	igual(Story.pick("emi", Heartbreak.TEXT_MOMENT).get("cue", ""), "emi_despecho_movil", "y escribe por su cuenta")
	ok(Story.can_get_back("emi"), "pueden volver")
	Story.get_back("emi")
	igual(Romance.ren_partner(), "emi", "vuelven")
	ok(not Heartbreak.active("emi"), "y se acaba el despecho")


func prueba_la_agresiva_no_te_habla_unos_dias() -> void:
	_salir_con("akane")
	Story.break_up_with("akane")
	igual(Heartbreak.current("akane"), "agresivo", "Akane estalla")
	Social.set_mood("akane", "tranquilo", 10.0)   # aunque se le pase el disgusto
	igual(Social.begin_interaction("akane", "talk"), Social.REFUSED, "no quiere ni hablar")
	igual(Story.pick("akane", "no_quiere").get("cue", ""), "akane_no_quiere_ex", "con su escena")
	_mananas(2)
	igual(Social.begin_interaction("akane", "talk"), Social.OK, "a los dos días ya habla")
	_mananas(HeartbreakDB.DAYS)
	ok(not Heartbreak.active("akane"), "y al final se le pasa")


func prueba_la_orgullosa_se_lia_con_otro() -> void:
	_salir_con("rika")
	Story.break_up_with("rika")
	igual(Heartbreak.current("rika"), "orgulloso", "Rika hace como que le da igual")
	NpcLife.meet("rika", "kaito")
	Acquaintance.introduce("kaito")
	Social.change("rika", "kaito", {"afecto": 60.0, "atraccion": 60.0})
	Social.change("kaito", "rika", {"afecto": 60.0, "atraccion": 60.0})
	for i in HeartbreakDB.DAYS:
		_mananas(1)
		if Romance.partner_of("rika") != "":
			break
	igual(Romance.partner_of("rika"), "kaito", "y se lía con Kaito por despecho")
	igual(Story.rebound_name("rika"), "Kaito", "que lo cuenta en su escena")


func prueba_cuantos_cuernos_aguanta() -> void:
	_salir_con("kenji")
	GameState.set_flag("infiel_kenji", 2)
	igual(Romance.morning(), "", "Kenji, dependiente, aguanta dos")
	GameState.flags.erase(Romance.PROPOSAL_FLAG + str(GameState.day_number()))
	_salir_con("shiori")
	Social.change("shiori", "ren", {"afecto": 60.0, "confianza": 40.0})
	GameState.set_flag("infiel_shiori", 1)
	igual(Romance.morning(), "infiel", "Shiori, fría, ni una")


func prueba_perdonar_un_lio_ajeno() -> void:
	GameState.partners = {"rika": "emi", "emi": "rika", "akane": "yuna", "yuna": "akane"}
	Social.set_mood("emi", "tranquilo", 30.0)
	Social.set_mood("yuna", "tranquilo", 30.0)
	Fidelity._discovered({"who": "rika", "with": "kenji", "partner": "emi", "day": 0})
	Fidelity._discovered({"who": "akane", "with": "kenji", "partner": "yuna", "day": 0})
	igual(Romance.partner_of("emi"), "rika", "Emi, dependiente, perdona a Rika")
	igual(Romance.partner_of("yuna"), "", "Yuna, fría, deja a Akane")


var _preguntas := 0   ## opciones que ha ofrecido el último recorrido


## Recorre una conversación eligiendo la respuesta `pick` en cada pregunta (o la
## última si hay menos). Devuelve cuántas líneas ha dicho.
func _recorrer(cue: String, pick: int) -> int:
	var res: DialogueResource = Story.cue(cue).resource
	var line: DialogueLine = await DialogueManager.get_next_dialogue_line(res, cue)
	var n := 0
	_preguntas = 0
	while line != null and n < 80:
		n += 1
		var next := line.next_id
		if not line.responses.is_empty():
			_preguntas += 1
			next = line.responses[mini(pick, line.responses.size() - 1)].next_id
		line = await DialogueManager.get_next_dialogue_line(res, next)
	return n


func prueba_las_escenas_se_dicen_con_cada_caracter() -> void:
	Acquaintance.introduce("kaito")
	for who in GENTE:
		Acquaintance.befriend(who)
		for kind in HeartbreakDB.KINDS:
			for pick in 3:
				for cue_end in ["_hablar_pareja", "_hablar_despecho", "_hablar_volver", "_despecho_movil", "_movil_ex",
						"_no_quiere_ex", "_hablar_pillado_lio", "_hablar_pillado", "_hablar_cuernos"]:
					var cue: String = who + cue_end
					if not Story.has_cue(cue):
						continue
					_salir_con(who)
					GameState.set_flag(Heartbreak.FLAG + who, kind)
					GameState.set_flag(Heartbreak.DAY_FLAG + who, GameState.day_number())
					GameState.set_flag("ex_" + who)
					for f in ["pillado_lio_", "pillado_", "cuernos_"]:
						GameState.set_flag(f + who, "akane" if who != "akane" else "rika")
					ok(await _recorrer(cue, pick) > 0, "%s (%s, respuesta %d) se dice" % [cue, kind, pick])


func prueba_las_escenas_de_celos_se_dicen() -> void:
	Acquaintance.introduce("kaito")
	for w in GENTE + ["takumi"]:
		var ve: String = w + "_ve_ligar" if Story.has_cue(w + "_ve_ligar") else "generico_ve_ligar"
		var delante: String = w + "_ligar_delante" if Story.has_cue(w + "_ligar_delante") else "generico_ligar_delante"
		for k in JealousyDB.KINDS:
			for level in ["aviso", "descarado"]:
				for follows in [true, false]:
					for ren in [true, false]:
						GameState.partners = {w: "ren" if ren else "rika", ("ren" if ren else "rika"): w}
						Jealousy.current = w
						Jealousy.seen[w] = {"target": "akane", "level": level, "follows": follows, "partner_is_ren": ren,
							"broke_up": follows and level == "descarado", "kind": k}
						ok(await _recorrer(ve, 1) > 0, "%s (%s, %s) se dice" % [ve, k, level])
						if level == "descarado" and k == {"akane": "territorial", "yuna": "yandere", "rika": "competitivo",
								"kenji": "inseguro", "kaito": "controlador", "emi": "expone"}.get(w, ""):
							ok(_preguntas > 0, "%s descarado (%s) deja contestar a Ren" % [ve, k])
		ok(await _recorrer(delante, 0) > 0, "%s se dice" % delante)


func prueba_celos_al_ligar_con_su_pareja_delante() -> void:
	GameState.scene_cast = ["kenji", "yuna"]   # Kenji y Yuna salen juntos y están los dos
	Social.change("yuna", "ren", {"afecto": 40.0, "atraccion": 40.0})
	ok(Jealousy.partner_watching("yuna"), "Kenji está delante de Yuna")
	ok(Jealousy.follows("yuna"), "a Yuna le gusta Ren: le sigue el rollo")
	var antes := Social.value("kenji", "ren", "resentimiento")
	igual(Jealousy.on_flirt("yuna"), ["kenji"] as Array[String], "lo ve Kenji")
	igual(Story.jealousy_level("kenji"), "aviso", "la primera vez, aviso")
	ok(Social.value("kenji", "ren", "resentimiento") > antes, "y le sienta mal")
	Social.begin_interaction("yuna", "flirt")
	Jealousy.on_flirt("yuna")
	igual(Story.jealousy_level("kenji"), "descarado", "la segunda, descarado")


func prueba_si_no_estaba_se_lo_cuentan() -> void:
	GameState.scene_cast = ["yuna", "shiori"]   # Kenji no está; Shiori lo ve
	Social.change("shiori", "kenji", {"afecto": 60.0})
	Social.change("shiori", "ren", {"afecto": -40.0})
	igual(Jealousy.on_flirt("yuna"), [] as Array[String], "Kenji no lo ve")
	GameState.scene_cast = []
	Jealousy.morning()
	Story.mark_seen("kenji_hablar_primera")
	igual(GameState.get_flag("le_contaron_ligar_kenji"), "yuna", "pero Shiori se lo cuenta")
	igual(Story.pick("kenji", "hablar").get("cue", ""), "kenji_hablar_le_contaron", "y lo saca al hablar")


func prueba_territorial_manda_a_la_mierda_si_es_descarado() -> void:
	GameState.partners = {"akane": "emi", "emi": "akane"}
	GameState.scene_cast = ["akane", "emi"]
	Social.change("emi", "ren", {"afecto": 40.0, "atraccion": 40.0})
	igual(Jealousy.kind("akane"), "territorial", "Akane marca territorio")
	var rompe := false
	for i in 30:
		Jealousy.on_flirt("emi")
		if Romance.partner_of("akane") == "":
			rompe = true
			break
	ok(rompe, "si sigue siendo descarado y Emi le sigue el rollo, acaba dejándola")
