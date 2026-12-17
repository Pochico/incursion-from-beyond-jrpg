extends Prueba
## La vida de los demás sin Ren (NpcLife), la semana de la vuelta a clase y las
## partidas de antes de ella.


func prueba_quien_conoce_a_quien() -> void:
	ok(NpcLife.knows("kenji", "yuna"), "Kenji conoce a Yuna")
	ok(not NpcLife.knows("rika", "yuna"), "Rika aún no conoce a Yuna (es nueva)")
	ok(NpcLife.knows("akane", "daichi"), "Akane conoce a su batería")
	ok(not NpcLife.knows("kenji", "daichi"), "Kenji no conoce a Daichi")
	ok(NpcLife.meet("rika", "yuna"), "se conocen")
	ok(NpcLife.knows("yuna", "rika"), "y ya se conocen en los dos sentidos")
	ok(not NpcLife.meet("rika", "yuna"), "la segunda vez no cuenta")


func prueba_primera_impresion_segun_caracter() -> void:
	# A Rika le gusta la gente con humor y extrovertida (Takumi lo es); a Shiori, la curiosa y no impulsiva.
	ok(NpcLife.affinity("rika", "takumi") > 0.0, "a Rika le cae bien cómo es Takumi")
	ok(NpcLife.affinity("shiori", "takumi") < NpcLife.affinity("shiori", "sora"), "a Shiori le encaja más Sora que Takumi")
	var antes := Social.value("rika", "takumi", "afecto")
	NpcLife.meet("rika", "takumi")
	ok(Social.value("rika", "takumi", "afecto") > antes, "y al conocerle le sube el afecto")


func prueba_lo_que_dicen_los_demas_cuenta() -> void:
	var antes := Social.value("rika", "shiori", "afecto")
	var antes_kenji := Social.value("kenji", "shiori", "afecto")
	Social.on_line("shiori", ["cortante"], ["rika", "kenji", "ren"], ["rika"])
	ok(Social.value("rika", "shiori", "afecto") < antes, "a Rika le sienta mal que Shiori le corte")
	var rika := antes - Social.value("rika", "shiori", "afecto")
	var kenji := antes_kenji - Social.value("kenji", "shiori", "afecto")
	ok(kenji < rika, "a Kenji, que solo está delante, le afecta menos")
	ok(Social.relation("ren", "shiori").is_empty() or Social.value("ren", "shiori", "afecto") == 0.0, "Ren no reacciona (no tiene ficha)")


func prueba_planes_sin_ren() -> void:
	GameState.advance_days(1)   # martes: no hay clase por la tarde
	# Es al azar: un día suelto puede quedarse sin planes (actividad sin franja libre
	# o sin gente). En unos cuantos días entre semana, alguno tiene que haber.
	var hoy := NpcLife.today()
	for i in 3:
		if not hoy.is_empty():
			break
		GameState.advance_days(1)
		hoy = NpcLife.today()
	ok(not hoy.is_empty(), "hacen algún plan")
	var ocupados := {}
	for o: Dictionary in hoy:
		ok(o.slot != "manana" or o.get("fixed", false), "entre semana por la mañana hay clase (salvo los fijos del guion)")
		ok(o.who.size() >= 2, "un plan es de dos o más")
		for w: String in o.who:
			var k := "%s|%s" % [w, o.slot]
			ok(not ocupados.has(k), "nadie está en dos planes a la vez")
			ocupados[k] = true
	igual(NpcLife.today(), hoy, "los planes de hoy no cambian si se piden otra vez")


func prueba_se_ven_en_el_mapa() -> void:
	GameState.advance_days(1)
	GameState.time_slot = 2   # tarde
	GameState.outings = [{"day": GameState.day_number(), "slot": "tarde", "activity": "voley", "place": "plaza",
		"who": ["shiori", "akane"]}]
	GameState.set_flag(NpcLife.PLANNED_FLAG, GameState.day_number())
	var plaza := LocationDB.cast("plaza")
	ok("shiori" in plaza and "akane" in plaza, "los del plan están en Colinas")
	ok(not "shiori" in LocationDB.cast("campus"), "y no en su sitio de siempre")


func prueba_los_extras_salen_en_los_planes() -> void:
	GameState.advance_days(1)
	GameState.time_slot = 2   # tarde
	GameState.outings = [{"day": GameState.day_number(), "slot": "tarde", "activity": "musica", "place": "estacion",
		"who": ["akane", "daichi"]}]
	GameState.set_flag(NpcLife.PLANNED_FLAG, GameState.day_number())
	ok("daichi" in NpcLife.here_now("estacion"), "Daichi está en el sitio del plan")
	ok(not Acquaintance.is_known("daichi"), "Ren aún no conoce a Daichi")
	ok(not Acquaintance.is_friend("daichi"), "ni tiene su número")
	ok(not "daichi" in Social.person_candidates([]), "y no sale como persona a la que nombrar")


func prueba_encontrarse_con_un_plan() -> void:
	GameState.advance_days(1)
	GameState.time_slot = 2
	GameState.outings = [{"day": GameState.day_number(), "slot": "tarde", "activity": "voley", "place": "plaza",
		"who": ["yuna", "hana"]}]
	GameState.set_flag(NpcLife.PLANNED_FLAG, GameState.day_number())
	igual(NpcLife.encounter("plaza"), {}, "si Ren no conoce a nadie del plan, nadie le saluda")
	GameState.outings[0].who = ["kenji", "takumi"]
	var o := NpcLife.encounter("plaza")
	ok(not o.is_empty(), "con Kenji en el plan, se lo encuentra")
	igual(NpcLife.greeter(o), "kenji", "saluda Kenji")
	igual(NpcLife.introducer(o, "takumi"), "kenji", "y le presenta a Takumi")
	igual(NpcLife.extras_in(o), ["takumi"] as Array[String], "Takumi es el extra")
	ok(Story.has_cue("takumi_encuentro") and Story.has_cue("takumi_encuentro_otra"), "Takumi tiene sus escenas")
	ok(not Story.pick("kenji", "encuentro").is_empty(), "hay saludo para el encuentro")
	NpcLife.mark_encountered(o)
	igual(NpcLife.encounter("plaza"), {}, "la escena es una vez por plan")
	ok(NpcLife.encounter("campus").is_empty(), "en otro sitio no hay nadie")


func prueba_cada_extra_tiene_sus_escenas() -> void:
	for id: String in LifeDB.EXTRAS:
		ok(CharacterDB.is_extra(id), "%s es un extra" % id)
		for sufijo in ["_encuentro", "_encuentro_otra"]:
			ok(Story.has_cue(id + sufijo), "existe «%s%s»" % [id, sufijo])


func prueba_peleas() -> void:
	Social.change("rika", "shiori", {"resentimiento": 40.0})
	var o := {"day": 1, "slot": "tarde", "activity": "tiendas", "place": "galeria", "who": ["rika", "shiori"]}
	var pasa := NpcLife.resolve(o)
	ok(NpcLife.feuding("rika", "shiori"), "Rika y Shiori se pelean")
	ok(pasa.any(func(n: Dictionary) -> bool: return n.kind == "feud"), "y se cuenta")
	igual(GameState.get_flag("pelea_rika"), "shiori", "indicador para los diálogos")
	# No coinciden en el mismo sitio.
	GameState.set_flag(NpcLife.PLANNED_FLAG, GameState.day_number())
	GameState.outings = [{"day": GameState.day_number(), "slot": GameState.slot_id(), "activity": "voley", "place": "plaza",
		"who": ["rika", "shiori"]}]
	var plaza := LocationDB.cast("plaza")
	ok(not ("rika" in plaza and "shiori" in plaza), "dos peleadas no están en el mismo sitio")
	# Ni van juntas a un plan de Ren.
	var dia := GameState.day_number() + 1
	Invites.ren_invite("shiori", "cine", dia, "tarde")
	if Invites.current_reply == "si":
		Invites.ren_invite("rika", "cine", dia, "tarde")
		igual(Invites.current_reply, "pelea", "Rika no va si va Shiori")
	# Con los días se les pasa.
	Social.change("rika", "shiori", {"resentimiento": -40.0, "afecto": 20.0})
	Social.change("shiori", "rika", {"resentimiento": -40.0, "afecto": 20.0})
	GameState.advance_days(1)
	NpcLife.morning()
	ok(not NpcLife.feuding("rika", "shiori"), "hacen las paces")


func prueba_dejar_a_la_pareja_por_otra() -> void:
	NpcLife.meet("yuna", "takumi")
	GameState.gates = {"yuna": {"numero": 0.0, "pareja": 0.0}, "takumi": {"numero": 0.0, "pareja": 0.0}}
	Social.change("yuna", "takumi", {"afecto": 70.0, "atraccion": 85.0})
	Social.change("takumi", "yuna", {"afecto": 70.0, "atraccion": 80.0})
	Social.change("yuna", "kenji", {"atraccion": -10.0})
	igual(Bonds.prefers_other("yuna", "kenji"), "takumi", "Yuna (normal) se ha colgado de Takumi")
	for i in 10:
		GameState.advance_days(1)
		Bonds.morning()
		if Romance.partner_of("yuna") == "takumi":
			break
	ok(Romance.partner_of("yuna") != "kenji", "Yuna deja a Kenji antes")
	igual(Romance.partner_of("yuna"), "takumi", "y sale con Takumi")


func prueba_el_numero_se_pide() -> void:
	Acquaintance.introduce("yuna")
	ok(not Acquaintance.is_friend("yuna"), "presentada no es tener su número")
	ok(Acquaintance.is_known("yuna"), "pero ya sale en Relaciones")
	GameState.gates["yuna"] = {"numero": 5.0, "pareja": 0.0}
	igual(Acquaintance.ask_number("yuna"), "si", "Yuna aprecia a Ren: se lo da")
	GameState.gates["kaito"] = {"numero": 15.0, "pareja": 0.0}
	Acquaintance.introduce("kaito")
	igual(Acquaintance.ask_number("kaito"), "no", "a Kaito le cuesta más")
	igual(Acquaintance.ask_number("kaito"), "ya", "y hasta mañana no se le puede volver a pedir")
	Social.change("kaito", "ren", {"afecto": 20.0, "confianza": 10.0})
	GameState.advance_days(1)
	igual(Acquaintance.ask_number("kaito"), "si", "cuando le cae mejor, sí")
	Acquaintance.befriend("kaito")
	GameState.gates["emi"] = {"numero": -10.0, "pareja": 0.0}
	Social.change("emi", "ren", {"resentimiento": 40.0})
	Acquaintance.introduce("emi")
	igual(Acquaintance.ask_number("emi"), "no", "si le caes mal, ni la más accesible")
	var a := Acquaintance.gate("hana", "numero")
	igual(Acquaintance.gate("hana", "numero"), a, "el umbral sorteado se queda en la partida")
	ok(absf(a - 8.0) <= LifeDB.GATE_JITTER, "y se mueve poco respecto a la ficha")


func prueba_fiel_infiel() -> void:
	igual(Fidelity.kind("shiori"), "fiel", "Shiori es fiel")
	igual(Fidelity.kind("rika"), "infiel", "Rika no tanto")
	GameState.gates = {}
	for w in ["shiori", "rika", "kaito", "emi"]:
		GameState.gates[w] = {"numero": 0.0, "pareja": 0.0}
	# Con pareja: la fiel dice que no aunque Ren le encante; la infiel, sí, a escondidas.
	GameState.partners.merge({"shiori": "kaito", "kaito": "shiori", "rika": "emi", "emi": "rika"})
	for w in ["shiori", "rika"]:
		Social.change(w, "ren", {"afecto": 45.0, "atraccion": 45.0})
	Social.change("rika", "emi", {"atraccion": 80.0})   # no la dejaría por Ren
	igual(Romance.answer("shiori", "campus"), "pareja", "la fiel no queda con pareja")
	igual(Romance.answer("rika", "galeria"), "lio", "la infiel queda sin dejarla")
	Romance.start_date("rika", "galeria", "lio")
	ok(Fidelity.affair_between("rika", "ren"), "queda el lío")
	igual(Romance.partner_of("rika"), "emi", "y sigue con su pareja")
	# Cada noche se puede enterar su pareja: al final se entera y la deja.
	for i in 60:
		GameState.advance_days(1)
		Fidelity.morning()
		if Romance.partner_of("rika") != "emi":
			break
	ok(Romance.partner_of("rika") != "emi", "Emi se entera y lo dejan")
	igual(GameState.get_flag("pillado_lio_emi"), "rika", "y se lo echa en cara a Ren")


func prueba_cuernos_a_ren() -> void:
	GameState.gates = {}
	Acquaintance.befriend("kenji")
	GameState.partners.merge({"ren": "rika", "rika": "ren"})
	GameState.affairs = [{"who": "rika", "with": "akane", "partner": "ren", "day": GameState.day_number() - 1}]
	for i in 60:
		GameState.advance_days(1)
		Fidelity.morning()
		if GameState.get_flag("cuernos_rika"):
			break
	igual(GameState.get_flag("cuernos_rika"), "akane", "Ren se entera de lo de Rika con Akane")
	igual(Romance.ren_partner(), "rika", "pero lo decide Ren (siguen juntos)")
	ok(Story.has_cue("rika_hablar_cuernos"), "y tienen su conversación")


func prueba_semana_de_la_vuelta_a_clase() -> void:
	GameState.new_game()
	igual(GameState.date, {"year": 2026, "month": 9, "day": 7}, "empieza el lunes 7 de septiembre")
	igual(GameState.story_step, ChapterDB.GUIDED_DAYS[1].step, "con el paso de la vuelta a clase")
	GameState.story_step = ""
	ok(Acquaintance.is_stranger("yuna"), "Ren no conoce a Yuna")
	GameState.time_slot = 0
	ok(not "yuna" in LocationDB.cast("plaza"), "y no sale por el mapa antes del día 8")
	GameState.advance_days(6)
	var woke := DayCycle.wake_up()   # día 8
	igual(woke.guided, "dia8_despertar", "el día 8 empieza con su despertar")
	igual(GameState.story_step, "dia8_instituto", "y con su paso")
	ok(ChapterDB.plan_available("dia9_bowls") == false, "los planes no salen con un paso en curso")


func prueba_partida_de_antes_de_la_vuelta_a_clase() -> void:
	# Una partida vieja (versión 1): empezaba el 16 de noviembre; esta va por el día 3.
	var vieja := {"version": 1, "date": {"year": 2026, "month": 11, "day": 18}, "time_slot": 1, "phase": "rutina",
		"flags": {"fase_dia:rutina": 1, "entreno_semana:FUE": 0, "vinculos_dia": 3},
		"ren_plans": {"ren:1": {"activity": "cine", "day": 4, "slot": "tarde", "guests": {}}},
		"capturer": {"charged": false, "ready_day": 5, "by": ""}, "intro_done": true}
	var f := FileAccess.open(GameState.save_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(vieja))
	f.close()
	ok(GameState.load_game(), "se carga")
	igual(GameState.day_number(), 10, "su día 3 es ahora el 10")
	igual(int(GameState.flags["fase_dia:rutina"]), 8, "los días guardados se corren 7")
	igual(int(GameState.flags["entreno_semana:FUE"]), 1, "y las semanas, 1")
	igual(int(GameState.ren_plans["ren:1"].day), 11, "los planes de Ren también")
	igual(int(GameState.capturer.ready_day), 12, "y el capturador")
	ok(Acquaintance.is_friend("yuna"), "Yuna ya era amiga")
	ok(NpcLife.knows("rika", "yuna"), "y todos se conocían")
	GameState.delete_slot(GameState.save_slot)


func prueba_partida_con_los_nombres_antiguos() -> void:
	# Versión 2: escenas, pasos y planes con los nombres de antes (vuelta_*, dia1_* = día 8...).
	var vieja := {"version": 2, "date": {"year": 2026, "month": 9, "day": 14}, "time_slot": 0, "phase": "rutina",
		"story_step": "dia1_instituto", "intro_done": true,
		"flags": {"visto:vuelta_casa": true, "visto:dia1_despertar": true, "visto:dia6_hugo": true,
			"visto:akane_hablar_martes": true, "plan_si:cena_mama": true, "plan_otro:tiendas_rika": "cena_mama",
			"plan_hecho:bowls": true, "plan_dia:bowls": 9, "reproche:recreativas": true,
			"reproche:ren:3@kenji": true, "hugo_disfrute": 4, "dia1_cita_rika": true, "fase_dia:rutina": 1},
		"events": {"seq": 2, "events": [
			{"id": "plan_1", "seq": 1, "date": {"year": 2026, "month": 9, "day": 15}, "phase": "rutina", "location": "parque",
				"kind": "plan", "actor": "ren", "target": "bowls", "data": {}, "witnesses": ["ren", "bowls", "kenji"]},
			{"id": "plan_respuesta_2", "seq": 2, "date": {"year": 2026, "month": 9, "day": 15}, "phase": "rutina", "location": "parque",
				"kind": "plan_respuesta", "actor": "ren", "target": "rika", "data": {"plan": "tiendas_rika", "result": "si"},
				"witnesses": ["ren", "rika"]}]}}
	var f := FileAccess.open(GameState.save_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(vieja))
	f.close()
	ok(GameState.load_game(), "se carga")
	igual(GameState.story_step, "dia8_instituto", "el paso del día 8 se llama por su día")
	var fl := GameState.flags
	ok(fl.has("visto:dia1_casa") and fl.has("visto:dia8_despertar") and not fl.has("visto:dia1_despertar"),
		"las escenas vistas: la vuelta a clase es el día 1 y el viejo día 1 es el 8")
	ok(fl.has("visto:dia13_haruto") and fl.has("visto:akane_hablar_dia9"), "y las de Haruto y las de los personajes")
	ok(fl.has("plan_si:dia11_cena") and fl.has("plan_hecho:dia9_bowls") and fl.has("reproche:dia10_recreativas"),
		"los planes, con su nombre nuevo")
	igual(fl.get("plan_otro:dia11_tiendas"), "dia11_cena", "también el plan al que fue en su lugar")
	igual(int(fl.get("plan_dia:dia9_bowls", 0)), 9, "con su día")
	ok(fl.has("reproche:ren:3@kenji"), "los planes de Ren no cambian")
	igual(int(fl.get("haruto_disfrute", 0)), 4, "los contadores de Haruto")
	ok(fl.has("dia8_cita_rika") and not fl.has("dia1_cita_rika"), "y las citas del día 8")
	igual(GameState.events.events[0].target, "dia9_bowls", "el registro de planes hechos")
	igual(GameState.events.events[1].data.plan, "dia11_tiendas", "y el de respuestas")
	GameState.delete_slot(GameState.save_slot)


func prueba_kenji_trae_a_yuna() -> void:
	Acquaintance.introduce("yuna")
	ok(not Tagalong.in_group("yuna"), "al principio Yuna no es del grupo")
	igual(Tagalong.pending(["kenji", "yuna", "rika"]), ["yuna"], "en un plan, viene de la mano de Kenji")
	igual(Tagalong.objector_among("yuna", ["kenji", "rika"]), "", "de primeras a nadie le cae mal")
	ok(not Tagalong.accept("yuna") and not Tagalong.accept("yuna"), "dos veces aún no")
	Tagalong.refuse("yuna")
	ok(not Tagalong.accept("yuna"), "un «no» vuelve a empezar la cuenta")
	Tagalong.accept("yuna")
	ok(Tagalong.accept("yuna"), "a la tercera seguida ya es del grupo")
	ok(Tagalong.in_group("yuna") and Tagalong.pending(["kenji", "yuna"]).is_empty(), "y ya va como cualquiera")
	Social.change("rika", "yuna", {"afecto": -40.0, "resentimiento": 20.0})
	igual(Tagalong.objector_among("yuna", ["kenji", "rika"]), "rika", "quien no la traga dice que no")
	ok(Story.has_cue("kenji_trae_yuna") and Story.has_cue("yuna_pide_numero"), "con sus escenas")
