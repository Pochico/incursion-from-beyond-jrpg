extends Prueba
## Ayudas (Tutorial, TutorialDB, TutorialCard) y el recorrido de tutoriales (TutorialTour).


func _con_ayudas(on: bool) -> void:
	Tutorial.on = on


func prueba_fichas_bien_definidas() -> void:
	for id: String in TutorialDB.ORDER:
		var c := TutorialDB.card(id)
		ok(not c.is_empty(), "Ficha en ORDER sin datos: %s" % id)
		ok(TutorialDB.AREAS.has(c.get("area", "")), "Ficha %s con zona desconocida" % id)
		ok(String(c.get("title", "")) != "" and not (c.get("lines", []) as Array).is_empty(), "Ficha %s sin título o líneas" % id)
	for id: String in TutorialDB.CARDS:
		ok(id in TutorialDB.ORDER, "Ficha %s fuera de ORDER (no saldría en la Guía)" % id)


func prueba_pendientes_y_vistas() -> void:
	_con_ayudas(true)
	ok(Tutorial.pending("mundo"), "Partida nueva: la ficha del mundo está pendiente")
	Tutorial.mark_seen("mundo")
	ok(not Tutorial.pending("mundo") and Tutorial.seen("mundo"), "Vista: ya no está pendiente")
	igual(Tutorial.seen_list(), ["mundo"] as Array[String], "La Guía lista las vistas")
	Tutorial.reset()
	ok(Tutorial.pending("mundo"), "reset: vuelven a salir")
	_con_ayudas(false)
	ok(not Tutorial.pending("mundo"), "Con las ayudas apagadas no sale ninguna")


func prueba_que_ficha_toca() -> void:
	_con_ayudas(true)
	GameState.story_step = ChapterDB.FIRST_STEP
	igual(Tutorial.world_next(), "mundo", "Primero, la del mundo")
	Tutorial.mark_seen("mundo")
	igual(Tutorial.world_next(), "", "El día 1 antes de clase no toca más (ni hablar ni el tiempo)")
	GameState.story_step = ""
	GameState.time_slot = 1
	igual(Tutorial.world_next(), "conversacion", "Después de la clase: hablar y elegir")
	igual(Tutorial.world_next({"strangers": true}).is_empty(), false, "Siempre hay alguna pendiente")
	igual(Tutorial.combat_next({}), "combate", "Primer combate: la del combate")
	Tutorial.mark_seen("combate")
	igual(Tutorial.combat_next({"skills": true, "ambush": true}), "emboscada", "La emboscada va antes que las habilidades")
	igual(Tutorial.combat_next({}), "", "Sin nada nuevo, ninguna")
	igual(Tutorial.dungeon_next({}), "mazmorra", "En la mazmorra, primero moverse")
	Tutorial.mark_seen("mazmorra")
	igual(Tutorial.dungeon_next({"front": "enemy"}), "criaturas", "Con una criatura delante")
	igual(Tutorial.dungeon_next({"front": "door"}), "usar", "Con una puerta delante")
	_con_ayudas(false)


func prueba_ficha_se_cierra_con_aceptar() -> void:
	_con_ayudas(true)
	pulsar()
	var shown: bool = await Tutorial.show(arbol().root, "planes")
	soltar()
	ok(shown, "La ficha sale")
	ok(Tutorial.seen("planes") and not Tutorial.showing, "Al cerrarla queda vista")
	ok(not await Tutorial.show(arbol().root, "planes"), "Una vista no vuelve a salir")
	_con_ayudas(false)


func prueba_lecciones_del_recorrido() -> void:
	Tutorial.mark_seen("mundo")
	TutorialTour.setup(0)
	igual(TutorialTour.stage(), 1, "Primera lección")
	igual(GameState.story_step, ChapterDB.FIRST_STEP, "Lección 1: el día 1 con guion")
	ok(not GameState.intro_done, "Lección 1: empieza con la intro")
	ok(Tutorial.seen("mundo"), "Las fichas vistas se conservan entre lecciones")
	TutorialTour.setup(1)
	igual(GameState.day_number(), 2, "Lección 2: el martes 8")
	ok(School.pending(), "Lección 2: toca clase por la mañana")
	TutorialTour.setup(2)
	igual(GameState.day_number(), 15, "Lección 3: el día 15")
	igual(GameState.phase, "rutina", "Lección 3: antes de la primera incursión")
	igual(TutorialTour.take_start(), "beat:incursion_1:kenji", "Lección 3: arranca la primera incursión")
	igual(TutorialTour.take_start(), "", "El arranque se usa una vez")
	TutorialTour.setup(3)
	igual(GameState.phase, "reunion", "Lección 4: después de la reunión")
	ok(StoryBeats.check("arrive", "", ["rika"]) == "incursion_2", "Lección 4: la segunda incursión puede saltar")
	TutorialTour.setup(4)
	igual(GameState.phase, "escaner", "Lección 5: con el escáner")
	ok(Capture.charged() and GameState.item_count(ItemDB.SCANNER) > 0, "Lección 5: escáner y capturador cargado")
	igual(GameState.expedition, ["rika", "kenji", "shiori"], "Lección 5: entra con el grupo")
	ok(not TutorialTour.has_next(), "La última no tiene siguiente")


func prueba_partida_de_prueba() -> void:
	var path := "res://src/data/contenido/partidas_prueba/recorrido_tutoriales.json"
	ok(FileAccess.file_exists(path), "Está la partida del recorrido")
	cargar_partida(path)
	igual(TutorialTour.stage(), 1, "Empieza en la primera lección")
	ok(TutorialTour.has_next(), "Tiene siguiente lección")
	igual(Tutorial.seen_list().size(), 0, "Sin fichas vistas")
