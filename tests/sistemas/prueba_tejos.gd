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


func prueba_una_vez_por_franja() -> void:
	GameState.scene_cast = ["rika", "akane"]
	_gusta("rika", "akane", 90.0)
	Social.set_mood("rika", "alegre", 80.0)
	var primera := {}
	for i in 30:
		GameState.flags.erase(Flirting.SLOT_FLAG)
		primera = Flirting.now()
		if not primera.is_empty():
			break
	ok(not primera.is_empty(), "alguna vez se lanza")
	igual(Flirting.now(), {}, "pero no dos veces en la misma franja")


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
	for who in GENTE + ["daichi"]:
		var cue: String = who + "_tejos_ren" if Story.has_cue(who + "_tejos_ren") else "generico_tejos_ren"
		ok(who == "daichi" or Story.has_cue(who + "_tejos_ren"), "%s tiene sus tejos a Ren" % who)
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
	for k in JealousyDB.KINDS:
		for level in ["aviso", "descarado"]:
			for by_partner in [true, false]:
				Jealousy.current = "akane"
				Jealousy.seen["akane"] = {"target": "emi", "level": level, "follows": true, "partner_is_ren": false,
					"broke_up": level == "descarado", "kind": k, "from": "rika", "partner_is_flirter": by_partner}
				ok(await _recorrer("generico_ve_tejos", 0) > 0, "generico_ve_tejos (%s, %s) se dice" % [k, level])
	for sees in [["rika", "yuna"], ["yuna", "kaito"]]:
		GameState.partners = {"ren": "yuna", "yuna": "ren"}
		Flirting.last = {"from": sees[0], "to": sees[1], "tone": "sutil", "couple": false, "follows": true}
		for pick in 3:
			ok(await _recorrer("ren_ve_tejos", pick) > 0, "ren_ve_tejos (%s) se dice" % Flirting.ren_sees())
			ok(_preguntas > 0, "y Ren elige")
	Flirting.last = {}
