class_name WorldTime
extends RefCounted
## El paso del tiempo en el mundo: actividades, siesta, dormir y la mañana (con DayCycle), y el aviso de mensajes y planes.
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## Invitaciones y mensajes que tocan a esta hora (Invites) y plantones de planes
## aceptados. No hay avisos a la derecha: el botón del móvil lleva el numerito de
## quién ha escrito (GameState.unread_contacts).
func announce_plans(_extra: Array = []) -> void:
	DayCycle.messages()


## Una actividad hecha: pasa a la franja siguiente del día y lo avisa con la
## franja de la hora (SlotBanner). (De noche no se llama: para eso está dormir.)
func pass_time() -> void:
	var step := DayCycle.pass_slot()
	if step.new_day:
		return
	world._backdrop.set_location(GameState.location_id)   # fondo de la nueva franja, si lo hay
	world._spawn_cast()   # quién está aquí depende de la franja (p. ej. Mamá en casa)
	show_slot()
	# Quien vio unos tejos y es de los cortados lo pregunta ahora por el móvil.
	# Y lo que pasó ayer en las quedadas sin Ren y toca contar a esta hora.
	await world.tejos.deliver_texts()
	await deliver_anecdotes()


## La franja con la hora nueva cruzando la pantalla de derecha a izquierda.
func show_slot() -> void:
	var d := date_info()
	var banner := SlotBanner.new()
	world.add_child(banner)
	await banner.play(GameState.slot_name(), Idioma.f("%s %d %s", [d.weekday, d.day, d.month]))
	banner.queue_free()


## Botón «Esperar» de la exploración: fundido corto y pasa la franja (con su
## plan, si empieza aquí). De noche, Ren vuelve a casa y duerme hasta mañana.
## Durante el guion no se puede (hay un objetivo pendiente).
func wait() -> void:
	var step := ChapterDB.step(GameState.story_step)
	if not step.is_empty():
		Toast.show_in(world, Idioma.f("Ahora no. Objetivo: %s", step.objective), UIStyle.LIME, 3.0, 170.0)
		return
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	world.get_viewport().gui_release_focus()
	if GameState.slot_id() == "noche":
		world._show_hud(false)
		if GameState.location_id != LocationDB.HOME:
			GameState.set_location(LocationDB.HOME)
			world._refresh_hints()
		await go_to_next_morning("dormir")
		return
	await SceneRouter.fade_out(0.35)
	world._fade_cast(false)
	pass_time()
	await world.get_tree().process_frame
	world._fade_cast(true, 0.4)
	await SceneRouter.fade_in(0.35)
	var plan_id := ChapterDB.plan_at(GameState.location_id)
	if plan_id != "":
		await world.get_tree().create_timer(SlotBanner.IN_TIME + SlotBanner.HOLD_TIME + SlotBanner.OUT_TIME).timeout
		await world._play_plan(plan_id)
	GameState.save_game()
	if world.mode == WorldScreen.Mode.TALK:
		world.mode = WorldScreen.Mode.EXPLORE
		world._set_cast_interactive(true)
		world._update_empty_hint()


## Ren duerme hasta la mañana siguiente (desde cualquier franja): fundido,
## `narration` opcional sobre negro, reloj y calendario, y la intro de rutina.
func go_to_next_morning(narration: String = "") -> void:
	var before := date_info()
	var from_hour := GameState.slot_hour()
	await SceneRouter.fade_out(0.8)
	world._fade_room(false)
	world._hud.modulate.a = 0.0
	if narration != "":
		await SceneRouter.fade_in(0.2)
		await world._conversation.play(Story.cue(narration), "", false)
		await SceneRouter.fade_out(0.5)
	var woke := DayCycle.wake_up()
	var repaired_by: String = woke.repaired_by
	world._backdrop.set_location(GameState.location_id)
	world._spawn_cast()
	var transition := DayTransition.new()
	world.add_child(transition)
	await SceneRouter.fade_in(0.3)
	await transition.play(before, date_info(), from_hour)
	await SceneRouter.fade_out(0.4)
	transition.queue_free()
	await SceneRouter.fade_in(0.2)
	await world.get_tree().create_timer(0.6).timeout
	# Los días con guion (ChapterDB.GUIDED_DAYS) empiezan con su propio despertar.
	await world._conversation.play(Story.cue(woke.guided if woke.guided != "" else "intro"), "", false)
	var morning: Dictionary = woke.morning
	if not morning.is_empty():
		await SceneRouter.fade_out(0.3)
		world._fade_room(true)
		await SceneRouter.fade_in(0.4)
		GameState.scene_cast = [morning.npc]
		await world._conversation.play(Story.cue(morning.cue), morning.npc)
		GameState.scene_cast = []
	# El día límite tras la grieta: el grupo se planta en casa y entráis.
	if woke.forced_rift:
		await SceneRouter.fade_out(0.3)
		world._fade_room(true)
		await SceneRouter.fade_in(0.4)
		GameState.scene_cast = Pressure.TEMPERS.keys().filter(func(w: String) -> bool: return Acquaintance.is_friend(w))
		await world._conversation.play(Story.cue("grieta_ultimatum"), "kenji")
		GameState.scene_cast = []
		await world.grieta.enter_rift(true)
		return
	GameState.save_game()
	world._enter_explore()
	if repaired_by != "":
		Toast.show_in(world, Idioma.f("%s te devuelve el capturador arreglado", CharacterDB.display_name(repaired_by)), UIStyle.LIME, 5.0, 250.0)
	await morning_news()
	world._show_objective(true)
	announce_plans(await deliver_anecdotes())


## Lo que pasó en las quedadas sin Ren y toca contarle ahora (Anecdotes.due): cada
## línea de la historia llega como un mensaje de quien lo cuenta. Devuelve quién ha escrito.
func deliver_anecdotes() -> Array[String]:
	var out: Array[String] = []
	for item: Dictionary in Anecdotes.due():
		var who: String = item.teller
		if not Acquaintance.is_friend(who):
			continue
		Anecdotes.current = item
		Story.speaker = CharacterDB.display_name(who)
		for cue_name: String in Anecdotes.cues(item):
			if not Story.has_cue(cue_name):
				continue
			var entry := Story.cue(cue_name)
			var line: DialogueLine = await DialogueManager.get_next_dialogue_line(entry.resource, entry.cue)
			while line != null:
				if line.text != "":
					GameState.add_message(who, who, line.text)
				line = await DialogueManager.get_next_dialogue_line(entry.resource, line.next_id)
		Anecdotes.told(item)
		Anecdotes.current = {}
		if not out.has(who):
			out.append(who)
	return out


## Siesta: pasa una franja. De noche equivale a dormir hasta la mañana.
func nap() -> void:
	if GameState.slot_id() == "noche":
		await go_to_next_morning("siesta")
		return
	await world._black_scene(Story.cue("siesta"))
	pass_time()
	# Si con la siesta empieza un plan aquí (la cena en casa), se juega ya.
	var plan_id := ChapterDB.plan_at(GameState.location_id)
	if plan_id != "":
		await world._play_plan(plan_id)


func date_info() -> Dictionary:
	return {"weekday": GameState.weekday_long(), "day": int(GameState.date.day), "month": GameState.month_short()}


## Cada mañana, lo que ha pasado de noche (DayCycle.morning_news). Los ex en
## despecho escriben (Heartbreak) y, si la pareja de Ren le deja, se lo dice.
func morning_news() -> void:
	var news := DayCycle.morning_news()
	for n: Dictionary in news.bonds:
		if n.kind == "ex_text":
			await _text_from(n.a)
	var partner: String = news.dumped_by
	var why: String = news.why
	if why == "":
		return
	world.mode = WorldScreen.Mode.TALK
	world._show_hud(false)
	world._fade_cast(false)
	await world._conversation.play(Story.pick(partner, "deja_a_ren", {"resultado": why}), partner)
	world._fade_cast(true, 0.3)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	GameState.save_game()


## Un mensaje que `who` manda por su cuenta (`despecho_movil` de su .dialogue, con
## resultado = su carácter): cada línea suya llega al móvil; la narración no.
func _text_from(who: String) -> void:
	var entry := Story.pick(who, Heartbreak.TEXT_MOMENT, {"resultado": Heartbreak.current(who)})
	if entry.is_empty():
		return
	Story.speaker = CharacterDB.display_name(who)
	var line: DialogueLine = await DialogueManager.get_next_dialogue_line(entry.resource, entry.cue)
	while line != null:
		if line.character != "":
			var from := CharacterDB.id_from_name(line.character)
			GameState.add_message(who, from if from != "" else who, line.text)
		line = await DialogueManager.get_next_dialogue_line(entry.resource, line.next_id)


## Siesta o dormir. Durante el guion no se puede (hay un objetivo pendiente).
func use_bed(id: String, action: String) -> void:
	var step := ChapterDB.step(GameState.story_step)
	if not step.is_empty():
		Toast.show_in(world, Idioma.f("Ahora no. Objetivo: %s", step.objective), UIStyle.LIME, 3.0, 170.0)
		world.mode = WorldScreen.Mode.EXPLORE
		world._set_cast_interactive(true)
		world._focus_character(id)
		return
	world.mode = WorldScreen.Mode.TALK
	world.get_viewport().gui_release_focus()
	world._show_hud(false)
	if action == "sleep":
		await go_to_next_morning("dormir")
		return
	await nap()
	GameState.save_game()
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._focus_character(id)
