extends Prueba
## Flujo real del mundo, sin nadie delante: un «dedo» pulsa aceptar cada pocos
## fotogramas para pasar las conversaciones y elegir la primera opción. Recorre
## las partes de WorldScreen (tiempo, tiendas, mazmorras, incursiones). Si algo
## se rompe, Godot escribe un «SCRIPT ERROR» y tests/ejecutar.sh falla.

const PARTIDA := "res://src/data/contenido/partidas_prueba/antes_del_capturador.json"
const MUNDO := "res://src/screens/mundo/world_screen.tscn"


func preparar() -> void:
	cargar_partida(PARTIDA)


func prueba_un_dia_y_un_combate() -> void:
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 60:
		await arbol().process_frame
	pulsar()
	# Consultas de las partes.
	ok(w.grieta.has_rift(), "en Colinas con la grieta, «La grieta» está disponible")
	ok(not w.tiendas.can_repair_here(), "fuera de casa no se repara el capturador")
	igual(w.tiendas.shop_here(), "", "en Colinas no hay tienda")
	w._refresh_hints()
	# Pasar la franja y dormir hasta mañana (con la intro del día siguiente).
	var dia := GameState.day_number()
	w.tiempo.pass_time()
	igual(GameState.slot_id(), "tarde", "una actividad pasa del día a la tarde")
	var estado := {"hecho": false}
	var dormir := func() -> void:
		await w.tiempo.go_to_next_morning("dormir")
		estado.hecho = true
	dormir.call()
	ok(await esperar(estado), "dormir termina (pasando las escenas)")
	igual(GameState.day_number(), dia + 1, "es el día siguiente")
	# Un combate en la calle.
	var pelea := {"hecho": false, "gana": false}
	var luchar := func() -> void:
		pelea.gana = await w.incursiones.run_combat("turbina", "kenji")
		pelea.hecho = true
	luchar.call()
	ok(await esperar(pelea), "el combate termina pulsando aceptar")
	soltar()
	w.queue_free()
	await arbol().process_frame


func prueba_encuentro_con_un_plan() -> void:
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 60:
		await arbol().process_frame
	pulsar()
	var aqui := GameState.location_id
	GameState.outings = [{"day": GameState.day_number(), "slot": GameState.slot_id(), "activity": "voley",
		"place": aqui, "who": ["kenji", "takumi"]}]
	GameState.set_flag(NpcLife.PLANNED_FLAG, GameState.day_number())
	var estado := {"hecho": false, "hubo": false}
	var encontrar := func() -> void:
		estado.hubo = await w.quedadas.meet_outing(aqui)
		estado.hecho = true
	encontrar.call()
	ok(await esperar(estado), "el encuentro termina pasando las escenas")
	ok(estado.hubo, "hay escena: Kenji saluda y presenta a Takumi")
	ok(Acquaintance.is_known("takumi"), "Ren ya conoce a Takumi")
	ok(not Acquaintance.is_friend("takumi"), "pero no tiene su número")
	ok(not await w.quedadas.meet_outing(aqui), "no se repite con el mismo plan")
	igual(w.mode, WorldScreen.Mode.EXPLORE, "vuelve a explorar")
	soltar()
	w.queue_free()
	await arbol().process_frame


func prueba_clase_del_dia_2() -> void:
	GameState.new_game()
	GameState.intro_done = true
	GameState.story_step = ""
	GameState.advance_days(1)   # martes, día 2
	GameState.time_slot = 0
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 60:
		await arbol().process_frame
	pulsar()
	var estado := {"hecho": false}
	var ir := func() -> void:
		await w._travel("instituto")
		estado.hecho = true
	ir.call()
	ok(await esperar(estado), "la clase termina pasando las escenas")
	igual(GameState.slot_id(), "dia", "la clase pasa de la mañana al mediodía")
	ok(not School.pending(), "ya ha ido a clase")
	igual(w.mode, WorldScreen.Mode.EXPLORE, "vuelve a explorar")
	soltar()
	w.queue_free()
	await arbol().process_frame


## La grieta (plan investigacion_colinas): sus efectos «negro»/«vuelve» oscurecen
## solo el escenario. Antes usaban la cortina de SceneRouter, que tapaba el cuadro
## de diálogo y bloqueaba los clics: la escena se quedaba en negro.
func prueba_descubrir_la_grieta() -> void:
	GameState.set_phase("incursion_3")
	GameState.advance_days(1)
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 60:
		await arbol().process_frame
	pulsar()
	var estado := {"hecho": false}
	var jugar := func() -> void:
		await w._play_plan("investigacion_colinas")
		estado.hecho = true
	jugar.call()
	ok(await esperar(estado), "el plan de la grieta termina pasando las escenas")
	igual(GameState.phase, "grieta", "después, la fase es «grieta»")
	ok(SceneRouter._curtain.modulate.a < 0.01, "la cortina no se queda puesta")
	igual(w.mode, WorldScreen.Mode.EXPLORE, "vuelve a explorar")
	soltar()
	w.queue_free()
	await arbol().process_frame


func prueba_kenji_trae_a_yuna() -> void:
	# Como al empezar: Ren conoce a Yuna, pero no es del grupo ni tiene su número.
	GameState.flags.erase(Tagalong.GROUP_FLAG + "yuna")
	GameState.acquaintance["yuna"] = Acquaintance.INTRODUCED
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 60:
		await arbol().process_frame
	pulsar()   # elige la primera opción: «Claro, que venga»
	for n in 3:
		var estado := {"hecho": false}
		var jugar := func() -> void:
			await w._play_plan("voley_colinas")
			estado.hecho = true
		jugar.call()
		ok(await esperar(estado), "el plan %d termina" % (n + 1))
	ok(Tagalong.in_group("yuna"), "a la tercera, Yuna es del grupo")
	ok(Acquaintance.is_friend("yuna"), "y le ha pedido el número a Ren")
	# Si alguien no la traga, no viene y sus líneas no se dicen.
	GameState.flags.erase(Tagalong.GROUP_FLAG + "yuna")
	Social.change("rika", "yuna", {"afecto": -60.0, "resentimiento": 30.0})
	var otra := {"hecho": false}
	var sin_ella := func() -> void:
		await w._play_plan("voley_colinas")
		otra.hecho = true
	sin_ella.call()
	ok(await esperar(otra), "el plan sin Yuna termina")
	igual(int(GameState.get_flag(Tagalong.COUNT_FLAG + "yuna", 0)), 0, "Rika dice que no: la cuenta vuelve a cero")
	soltar()
	w.queue_free()
	await arbol().process_frame


## Ren deja a Emi: a la mañana siguiente le llega su mensaje (Heartbreak, `despecho_movil`).
func prueba_el_ex_escribe_por_la_manana() -> void:
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 30:
		await arbol().process_frame
	Acquaintance.befriend("emi")
	Romance.become_partner("emi")
	Social.set_mood("emi", "tranquilo", 30.0)
	Story.break_up_with("emi")
	var antes: int = GameState.messages.get("emi", []).size()
	var estado := {"hecho": false}
	var escribir := func() -> void:
		await w.tiempo._text_from("emi")
		estado.hecho = true
	escribir.call()
	ok(await esperar(estado), "el mensaje se escribe")
	ok(GameState.messages.get("emi", []).size() > antes, "y le llega a Ren al móvil")
	w.queue_free()


## Botón «Esperar»: de día pasa la franja y vuelve a explorar; de noche, Ren se
## va a casa a dormir y amanece al día siguiente.
func prueba_esperar() -> void:
	var w: WorldScreen = (load(MUNDO) as PackedScene).instantiate()
	arbol().root.add_child(w)
	for i in 60:
		await arbol().process_frame
	pulsar()
	var dia := GameState.day_number()
	var estado := {"hecho": false}
	var esperar_una := func() -> void:
		await w.tiempo.wait()
		estado.hecho = true
	esperar_una.call()
	ok(await esperar(estado), "esperar termina")
	igual(GameState.slot_id(), "tarde", "esperar pasa del día a la tarde")
	igual(w.mode, WorldScreen.Mode.EXPLORE, "y se vuelve a explorar")
	GameState.time_slot = GameState.TIME_SLOTS.size() - 1   # de noche
	estado.hecho = false
	esperar_una.call()
	ok(await esperar(estado), "esperar de noche termina")
	igual(GameState.day_number(), dia + 1, "de noche, esperar es dormir hasta mañana")
	igual(GameState.location_id, LocationDB.HOME, "y Ren amanece en casa")
	soltar()
	w.queue_free()
	await arbol().process_frame


## Mensajes sin leer: cuentan por persona, los de Ren no cuentan y abrir el chat
## los lee (el numerito del botón del móvil).
func prueba_mensajes_sin_leer() -> void:
	var antes := GameState.unread_contacts()
	var amigos := CharacterDB.RELATIONS.filter(func(id: String) -> bool: return Acquaintance.is_friend(id))
	ok(amigos.size() >= 1, "la partida de prueba tiene algún amigo")
	var quien: String = amigos[0]
	GameState.mark_read(quien)
	antes = GameState.unread_contacts()
	GameState.add_message(quien, quien, "Ey")
	GameState.add_message(quien, quien, "¿Qué haces?")
	GameState.add_message(quien, CharacterDB.PROTAGONIST, "Nada")
	igual(GameState.unread(quien), 2, "los dos suyos sin leer, el de Ren no")
	igual(GameState.unread_contacts(), antes + 1, "cuenta una persona, no dos mensajes")
	GameState.mark_read(quien)
	igual(GameState.unread(quien), 0, "abrir el chat los lee")
	igual(GameState.unread_contacts(), antes, "y baja el numerito")
