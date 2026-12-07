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


func prueba_a_quien_le_atrae_quien() -> void:
	ok(NpcLife.attracted("rika", "yuna") and NpcLife.attracted("yuna", "rika"), "Rika y Yuna pueden gustarse")
	ok(not NpcLife.attracted("shiori", "yuna"), "a Shiori no le atraen las chicas")
	ok(not NpcLife.attracted("kenji", "takumi"), "a Kenji no le atraen los chicos")


func prueba_planes_sin_ren() -> void:
	GameState.advance_days(1)   # martes: no hay clase por la tarde
	var hoy := NpcLife.today()
	ok(not hoy.is_empty(), "hacen algún plan")
	var ocupados := {}
	for o: Dictionary in hoy:
		ok(o.slot != "manana", "entre semana por la mañana hay clase")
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
	NpcLife.meet("yuna", "akane")
	Social.change("yuna", "akane", {"afecto": 70.0, "atraccion": 85.0})
	Social.change("akane", "yuna", {"afecto": 70.0, "atraccion": 80.0})
	Social.change("yuna", "kenji", {"atraccion": -10.0})
	igual(Bonds.prefers_other("yuna", "kenji"), "akane", "Yuna se ha colgado de Akane")
	for i in 10:
		GameState.advance_days(1)
		Bonds.morning()
		if Romance.partner_of("yuna") == "akane":
			break
	ok(Romance.partner_of("yuna") != "kenji", "Yuna deja a Kenji")
	igual(Romance.partner_of("yuna"), "akane", "y sale con Akane")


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
	igual(woke.guided, "dia1_despertar", "el día 8 empieza con su despertar")
	igual(GameState.story_step, "dia1_instituto", "y con su paso")
	ok(ChapterDB.plan_available("bowls") == false, "los planes no salen con un paso en curso")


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
