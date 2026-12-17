extends Prueba
## Tirarse los tejos por su cuenta (Flirting): a Ren y entre ellos, según atracción,
## carácter y situación, con celos de las parejas que lo ven.

const GENTE: Array[String] = ["kenji", "yuna", "rika", "shiori", "akane", "kaito", "emi"]


func _gusta(a: String, b: String, cuanto: float = 60.0) -> void:
	if b != "ren" and not NpcLife.knows(a, b):
		NpcLife.meet(a, b)
	Social.change(a, b, {"atraccion": cuanto, "afecto": 40.0})


func prueba_cualquiera_puede_gustarle_a_cualquiera() -> void:
	for id in GENTE + ["daichi", "takumi", "hana"]:
		ok(not CharacterDB.profile(id).get("identity", {}).has("attracted_to"), "%s no tiene orientación en la ficha" % id)
	GameState.partners = {}   # Kenji y Yuna salen juntos al empezar
	_gusta("yuna", "rika")
	ok(Flirting.can("yuna", "rika", ["yuna", "rika"]), "Yuna puede tirarle los tejos a Rika")
	_gusta("kenji", "takumi")
	ok(Flirting.can("kenji", "takumi", ["kenji", "takumi"]), "y Kenji a Takumi")


func prueba_sin_atraccion_no() -> void:
	NpcLife.meet("rika", "shiori")
	Social.change("rika", "shiori", {"afecto": 50.0})
	ok(not Flirting.can("rika", "shiori", ["rika", "shiori"]), "sin atracción no se lanza")


func prueba_los_cortados_solo_con_poca_gente() -> void:
	ok(Flirting.boldness("shiori") < FlirtDB.SHY_BOLDNESS, "Shiori es de las cortadas")
	ok(Flirting.boldness("rika") > FlirtDB.BLATANT_BOLDNESS, "Rika, de las atrevidas")
	Acquaintance.befriend("shiori")
	_gusta("shiori", "ren", 50.0)
	ok(Flirting.can("shiori", "ren", ["ren", "shiori", "kenji"]), "con uno delante, sí")
	ok(not Flirting.can("shiori", "ren", ["ren", "shiori", "kenji", "rika"]), "con más gente, no")
	Social.change("shiori", "ren", {"atraccion": 30.0})
	ok(Flirting.can("shiori", "ren", ["ren", "shiori", "kenji", "rika"]), "salvo que le guste muchísimo")


func prueba_con_pareja_segun_su_fidelidad() -> void:
	GameState.partners = {"kenji": "yuna", "yuna": "kenji", "rika": "akane", "akane": "rika"}
	_gusta("kenji", "emi")
	ok(not Flirting.can("kenji", "emi", ["kenji", "emi"]), "Kenji es fiel: ni aunque Yuna no esté")
	_gusta("rika", "emi")
	ok(Flirting.can("rika", "emi", ["rika", "emi", "akane"]), "Rika es infiel y atrevida: hasta delante de Akane")
	_gusta("akane", "kaito")
	ok(not Flirting.can("akane", "kaito", ["akane", "kaito", "rika"]), "Akane es normal: delante de su pareja, no")
	ok(Flirting.can("akane", "kaito", ["akane", "kaito"]), "sin Rika delante, si le gusta mucho, sí")


func prueba_con_la_pareja_del_otro_delante_solo_los_muy_atrevidos() -> void:
	GameState.partners = {"kenji": "yuna", "yuna": "kenji"}
	_gusta("emi", "yuna")
	_gusta("kaito", "yuna")
	ok(Flirting.can("emi", "yuna", ["emi", "yuna", "kenji"]), "Emi se atreve aunque esté Kenji")
	ok(not Flirting.can("kaito", "yuna", ["kaito", "yuna", "kenji"]), "Kaito no")


func prueba_el_tono() -> void:
	GameState.partners = {"kenji": "yuna", "yuna": "kenji"}
	_gusta("kenji", "yuna", 30.0)
	igual(Flirting.tone("kenji", "yuna"), "pareja", "a su pareja, cariñitos")
	_gusta("rika", "akane", 70.0)
	igual(Flirting.tone("rika", "akane"), "descarado", "Rika, si le gusta mucho, a saco")
	_gusta("shiori", "kaito", 70.0)
	igual(Flirting.tone("shiori", "kaito"), "sutil", "Shiori, siempre sutil")


func prueba_si_le_sigue_el_rollo_se_gustan_mas() -> void:
	_gusta("rika", "akane")
	_gusta("akane", "rika")
	var antes := Social.value("akane", "rika", "atraccion")
	Flirting.start("rika", "akane")
	ok(Story.tejos_follows(), "Akane le sigue el rollo")
	Flirting.resolve(["rika", "akane"])
	ok(Social.value("akane", "rika", "atraccion") > antes, "y le gusta más")
	Flirting.start("rika", "shiori")
	ok(not Story.tejos_follows(), "a Shiori no le gusta Rika: corta")
	var rencor := Social.value("rika", "shiori", "resentimiento")
	Flirting.resolve(["rika", "shiori"])
	ok(Social.value("rika", "shiori", "resentimiento") > rencor, "y a Rika le escuece")


func prueba_celos_entre_ellos() -> void:
	GameState.partners = {"akane": "emi", "emi": "akane"}
	_gusta("rika", "emi")
	_gusta("emi", "rika")
	Flirting.start("rika", "emi")
	var vistos := Flirting.resolve(["rika", "emi", "akane"])
	igual(vistos, ["akane"] as Array[String], "Akane lo ve")
	igual(Story.flirt_from_name("akane"), "Rika", "y sabe que es Rika")
	igual(Story.jealousy_kind("akane"), "territorial", "y marca territorio")
	ok(Social.value("akane", "rika", "resentimiento") > 0.0, "le coge rencor a Rika")


func prueba_el_mosqueo_se_pasa_al_dia_siguiente() -> void:
	GameState.partners = {"kenji": "yuna", "yuna": "kenji"}
	Social.set_mood("yuna", "tranquilo", 40.0)
	_gusta("rika", "kenji")
	Flirting.start("rika", "kenji")
	Flirting.resolve(["rika", "kenji", "yuna"])
	igual(Social.mood("yuna").id, "ansioso", "a Yuna le sienta mal")
	Jealousy.morning()
	igual(Social.mood("yuna").id, "tranquilo", "y al día siguiente se le ha pasado")
	Flirting.start("rika", "kenji")
	Flirting.resolve(["rika", "kenji", "yuna"])
	Social.set_mood("yuna", "triste", 80.0)   # luego le pasa otra cosa
	Jealousy.morning()
	igual(Social.mood("yuna").id, "triste", "lo que pase después manda")


func prueba_su_pareja_liga_delante() -> void:
	GameState.partners = {"rika": "kenji", "kenji": "rika"}
	_gusta("rika", "akane")
	Flirting.start("rika", "akane")
	igual(Flirting.resolve(["rika", "akane", "kenji"]), ["kenji"] as Array[String], "Kenji ve a Rika ligar")
	ok(Story.flirt_by_partner("kenji"), "y es su pareja quien liga")


func prueba_a_ren_y_ren_contesta() -> void:
	Acquaintance.befriend("emi")
	GameState.partners = {"ren": "yuna", "yuna": "ren"}
	GameState.scene_cast = ["emi", "yuna"]
	_gusta("emi", "ren")
	ok(Flirting.can("emi", "ren", Social.present()), "Emi se lanza con Ren aunque esté Yuna")
	Flirting.start("emi", "ren")
	ok(Story.tejos_ren_partner_here(), "con Yuna delante")
	Story.flirt_back(true)
	var vistos := Flirting.resolve()
	igual(vistos, ["yuna"] as Array[String], "Yuna lo ve")
	ok(Story.flirt_follows("yuna"), "y ve que Ren le sigue el rollo")
	ok(Social.value("yuna", "emi", "resentimiento") > 0.0, "y se la tiene jurada a Emi")


func prueba_ren_lo_ve() -> void:
	GameState.partners = {"ren": "yuna", "yuna": "ren"}
	Flirting.start("rika", "yuna")
	igual(Flirting.ren_sees(), "a_tu_pareja", "le tiran los tejos a la pareja de Ren")
	Flirting.start("yuna", "kaito")
	igual(Flirting.ren_sees(), "tu_pareja", "o la pareja de Ren se los tira a otro")


func prueba_una_vez_por_franja_y_sitio_y_una_al_dia_cada_uno() -> void:
	GameState.partners = {}
	GameState.scene_cast = ["rika", "akane"]
	_gusta("rika", "akane", 90.0)
	_gusta("akane", "rika", 90.0)
	Social.set_mood("rika", "alegre", 80.0)
	Social.set_mood("akane", "alegre", 80.0)
	var primera := {}
	for i in 40:
		GameState.flags.erase(Flirting.SLOT_FLAG)
		primera = Flirting.now()
		if not primera.is_empty():
			break
	ok(not primera.is_empty(), "alguna vez se lanza")
	igual(Flirting.now(), {}, "pero no dos veces en la misma franja y sitio")
	Flirting.resolve()
	igual(Flirting.flirts_today(primera.from), 1, "y cuenta para quien se ha lanzado")
	for i in 40:
		GameState.flags.erase(Flirting.SLOT_FLAG)
		var otra := Flirting.now()
		if not otra.is_empty():
			ok(otra.from != primera.from, "quien ya se lanzó hoy no repite")
			Flirting.last = {}
			break


func prueba_un_testigo_lo_comenta_o_lo_pregunta_por_el_movil() -> void:
	GameState.partners = {}
	_gusta("rika", "emi")
	Social.change("kenji", "rika", {"afecto": 60.0})
	Social.change("yuna", "rika", {"afecto": 60.0})
	Acquaintance.befriend("yuna")
	var visto := {}
	for i in 40:
		Flirting.start("rika", "emi")
		visto = Flirting.witness(["ren", "rika", "emi", "kenji"])
		if not visto.is_empty():
			break
	igual(visto.get("how", ""), "comenta", "Kenji, que es lanzado, lo comenta en el momento")
	for i in 40:
		Flirting.start("rika", "emi")
		visto = Flirting.witness(["ren", "rika", "emi", "yuna"])
		if not visto.is_empty():
			break
	igual(visto.get("how", ""), "movil", "Yuna, que es cortada, lo pregunta luego por el móvil")
	var textos := Flirting.take_texts()
	igual(textos.size(), 1, "queda pendiente su mensaje")
	igual(textos[0].who, "yuna", "de Yuna")
	Flirting.last = {}


func prueba_en_los_planes_sin_ren() -> void:
	_gusta("rika", "akane", 90.0)
	Social.set_mood("rika", "alegre", 80.0)
	var hay := false
	for i in 30:
		if not Flirting.offscreen(["rika", "akane"]).is_empty():
			hay = true
			break
	ok(hay, "en sus planes también se tiran los tejos")
	ok(Flirting.last.is_empty(), "sin dejar nada para las escenas")


var _preguntas := 0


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


func prueba_las_escenas_se_dicen() -> void:
	Acquaintance.introduce("kaito")
	for who in GENTE:
		for end in ["_tejos_ren", "_tejos", "_tejos_responde"]:
			ok(Story.has_cue(who + end), "%s tiene %s con su voz" % [who, end])
		ok(Story.has_cue(who + "_comenta_tejos") or Story.has_cue(who + "_movil_tejos"), "%s lo comenta o lo pregunta" % who)
	for who in GENTE + ["daichi"]:
		var cue: String = who + "_tejos_ren" if Story.has_cue(who + "_tejos_ren") else "generico_tejos_ren"
		for setup in ["pareja", "delante", "ex", "descarado", "sutil"]:
			GameState.partners = {}
			GameState.flags.erase(Heartbreak.FLAG + who)
			GameState.scene_cast = [who]
			if setup == "pareja":
				GameState.partners = {"ren": who, who: "ren"}
			elif setup == "delante":
				GameState.partners = {"ren": "akane" if who != "akane" else "rika", ("akane" if who != "akane" else "rika"): "ren"}
				GameState.scene_cast = [who, Romance.ren_partner()]
			elif setup == "ex":
				GameState.set_flag(Heartbreak.FLAG + who, "orgulloso")
				GameState.set_flag(Heartbreak.DAY_FLAG + who, GameState.day_number())
			Flirting.last = {"from": who, "to": "ren", "tone": "pareja" if setup == "pareja" else ("descarado" if setup == "descarado" else "sutil"),
				"couple": setup == "pareja", "follows": false}
			for pick in 3:
				ok(await _recorrer(cue, pick) > 1, "%s (%s, %d) se dice" % [cue, setup, pick])
				ok(_preguntas > 0, "%s (%s) deja contestar a Ren" % [cue, setup])
	# Entre ellos, la respuesta, los celos y lo que ve Ren.
	GameState.scene_cast = []
	for tone in ["pareja", "descarado", "sutil"]:
		for follows in [true, false]:
			for partner_here in [true, false]:
				GameState.partners = {"emi": "akane", "akane": "emi"} if partner_here else {}
				GameState.scene_cast = ["rika", "emi", "akane"]
				Flirting.last = {"from": "rika", "to": "emi", "tone": tone, "couple": false, "follows": follows}
				ok(await _recorrer("generico_tejos", 0) > 0, "generico_tejos (%s) se dice" % tone)
				ok(await _recorrer("generico_tejos_responde", 0) > 0, "generico_tejos_responde (%s, %s) se dice" % [tone, follows])
				for who in GENTE:
					for end in ["_tejos", "_tejos_responde"]:
						ok(await _recorrer(who + end, 0) > 0, "%s%s (%s, %s) se dice" % [who, end, tone, follows])
				for about_ren in [true, false]:
					Flirting.last.to = "ren" if about_ren else "emi"
					for who in GENTE + ["generico"]:
						for end in ["_comenta_tejos", "_movil_tejos"]:
							if Story.has_cue(who + end):
								ok(await _recorrer(who + end, 0) > 0, "%s%s se dice" % [who, end])
					Flirting.last.to = "emi"
	for k in JealousyDB.KINDS:
		for level in ["aviso", "descarado"]:
			for by_partner in [true, false]:
				Jealousy.current = "akane"
				Jealousy.seen["akane"] = {"target": "emi", "level": level, "follows": true, "partner_is_ren": false,
					"broke_up": level == "descarado", "kind": k, "from": "rika", "partner_is_flirter": by_partner}
				ok(await _recorrer("generico_ve_tejos", 0) > 0, "generico_ve_tejos (%s, %s) se dice" % [k, level])
	# Cada uno con los suyos (todos sus caracteres de celos, nivel, quién liga y si le siguen el rollo).
	for w in GENTE:
		ok(Story.has_cue(w + "_ve_tejos"), "%s tiene sus celos cuando liga otra persona" % w)
		for k in JealousyDB.KINDS:
			for level in ["aviso", "descarado"]:
				for by_partner in [true, false]:
					for follows in [true, false]:
						Jealousy.current = w
						Jealousy.seen[w] = {"target": "emi" if w != "emi" else "akane", "level": level, "follows": follows,
							"partner_is_ren": false, "broke_up": follows and level == "descarado", "kind": k,
							"from": "rika" if w != "rika" else "kenji", "partner_is_flirter": by_partner}
						ok(await _recorrer(w + "_ve_tejos", 0) > 0, "%s_ve_tejos (%s, %s) se dice" % [w, k, level])
	for sees in [["rika", "yuna"], ["yuna", "kaito"]]:
		GameState.partners = {"ren": "yuna", "yuna": "ren"}
		Flirting.last = {"from": sees[0], "to": sees[1], "tone": "sutil", "couple": false, "follows": true}
		for pick in 3:
			ok(await _recorrer("ren_ve_tejos", pick) > 0, "ren_ve_tejos (%s) se dice" % Flirting.ren_sees())
			ok(_preguntas > 0, "y Ren elige")
	Flirting.last = {}
