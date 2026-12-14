class_name WorldOutings
extends RefCounted
## Lo que Ren propone desde el menú de un personaje: quedar para un plan (Invites) y pedir una cita (Romance).
## También los encuentros con los planes de los demás sin Ren (NpcLife).
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## «Quedar»: el menú pasa a las actividades que Ren puede proponer (ChapterDB.REN_ACTIVITIES).
func open_plan_activities(id: String) -> void:
	if GameState.story_step != "":
		Toast.show_in(world, Idioma.f("Ahora no. Objetivo: %s", ChapterDB.step(GameState.story_step).get("objective", "")), UIStyle.LIME, 3.0, 170.0)
		world.mode = WorldScreen.Mode.EXPLORE
		world._set_cast_interactive(true)
		world._focus_character(id)
		return
	var actions: Array = []
	for act: String in ChapterDB.REN_ACTIVITIES:
		var a: Dictionary = ChapterDB.REN_ACTIVITIES[act]
		if Invites.proposal_slots(act).is_empty():
			continue
		actions.append({"id": InteractionMenu.PLAN_PREFIX + act, "label": a.title,
				"icon": "calendar", "desc": LocationDB.display_name(a.target)})
	reopen_menu(id, "¿Qué plan?", actions)


## «Quedar» → actividad: ahora, cuándo (lo que queda de hoy o mañana).
func open_plan_slots(id: String, activity: String) -> void:
	var actions: Array = []
	for s: Dictionary in Invites.proposal_slots(activity):
		actions.append({"id": "%s%s|%d|%s" % [InteractionMenu.PLAN_WHEN_PREFIX, activity, s.day, s.slot],
				"label": s.label, "icon": "clock", "desc": ChapterDB.REN_ACTIVITIES[activity].title})
	reopen_menu(id, "¿Cuándo?", actions)


func reopen_menu(id: String, title: String, actions: Array) -> void:
	var sprite: CharacterSprite = world._sprites[id]
	var img := sprite.image_rect()
	world._interaction.open(id, Rect2(sprite.position + img.position, img.size), title, CharacterDB.color(id), actions)


## Ren propone el plan en persona: contesta (su `<id>_quedar`) y queda apuntado.
func run_ren_invite(id: String, activity: String, day: int, slot: String) -> void:
	world.mode = WorldScreen.Mode.TALK
	world.get_viewport().gui_release_focus()
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	GameState.record("talk", CharacterDB.PROTAGONIST, id)
	await world._conversation.play(Invites.ren_invite(id, activity, day, slot), id)
	GameState.save_game()
	world._fade_cast(true, 0.3)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._focus_character(id)


## «Cita»: el menú pasa a los sitios donde se le puede invitar.
func open_date_places(id: String) -> void:
	var why := ""
	if GameState.story_step != "":
		why = Idioma.f("Ahora no. Objetivo: %s", ChapterDB.step(GameState.story_step).get("objective", ""))
	elif GameState.slot_id() == "noche":
		why = "Es muy tarde para una cita."
	elif Romance.dated_today():
		why = "Hoy ya has tenido una cita."
	if why != "":
		Toast.show_in(world, why, UIStyle.LIME, 3.0, 170.0)
		world.mode = WorldScreen.Mode.EXPLORE
		world._set_cast_interactive(true)
		world._focus_character(id)
		return
	var actions: Array = []
	for place in Romance.DATE_PLACES:
		actions.append({"id": InteractionMenu.DATE_PREFIX + place, "label": LocationDB.display_name(place),
				"icon": "heart", "desc": Idioma.f("Invitarle a %s.", LocationDB.display_name(place))})
	var sprite: CharacterSprite = world._sprites[id]
	var img := sprite.image_rect()
	world._interaction.open(id, Rect2(sprite.position + img.position, img.size), "¿Adónde?", CharacterDB.color(id), actions)


## Pide la cita: responde según Romance.answer; si acepta, fundido al sitio, la
## escena de la cita (momento «cita») y pasa la franja.
func run_date(id: String, place: String) -> void:
	world.mode = WorldScreen.Mode.TALK
	world.get_viewport().gui_release_focus()
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	var answer := Romance.answer(id, place)
	var accepted := answer in ["acepta", "rompe", "lio"]
	if accepted:
		Romance.start_date(id, place, answer)
	else:
		Romance.refused(id, place, answer)
	await world._conversation.play(Story.pick(id, "cita_pide", {"resultado": answer}), id)
	if accepted:
		await SceneRouter.fade_out(0.5)
		GameState.set_location(place)
		world._backdrop.set_location(place)
		world._refresh_hints()
		world._spawn_cast()
		GameState.scene_cast = [id]
		await SceneRouter.fade_in(0.5)
		world._banner.play(LocationDB.display_name(place), Idioma.f("Cita con %s", CharacterDB.display_name(id)))
		await world._conversation.play(Story.pick(id, "cita"), id)
		GameState.scene_cast = []
		Romance.finish_date(id)
		world.tiempo.pass_time()
		world._spawn_cast()
	GameState.save_game()
	world._fade_cast(true, 0.3)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	if world._sprites.has(id):
		world._focus_character(id)
	world._update_empty_hint()


## Ren llega a un sitio donde han quedado otros sin él (NpcLife): le saluda alguien
## que le conoce (momento «encuentro», `generico_encuentro` de respaldo) y le
## presentan a los extras (`<id>_encuentro`; si ya los conoce, `<id>_encuentro_otra`).
## Una vez por plan. Devuelve si ha habido escena.
func meet_outing(location_id: String) -> bool:
	var o := NpcLife.encounter(location_id)
	if o.is_empty():
		return false
	var greeter := NpcLife.greeter(o)
	Story.outing = o.activity
	var scenes: Array[Dictionary] = []
	var greeting := Story.pick(greeter, "encuentro")
	if not greeting.is_empty():
		scenes.append({"entry": greeting, "npc": greeter})
	for extra: String in NpcLife.extras_in(o):
		var cue := extra + ("_encuentro" if Acquaintance.is_stranger(extra) else "_encuentro_otra")
		if Story.has_cue(cue):
			scenes.append({"entry": Story.cue(cue), "npc": NpcLife.introducer(o, extra), "extra": extra})
	NpcLife.mark_encountered(o)
	if scenes.is_empty():
		return false
	world.mode = WorldScreen.Mode.TALK
	world.get_viewport().gui_release_focus()
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	GameState.scene_cast = o.who.duplicate()
	for i in scenes.size():
		var s: Dictionary = scenes[i]
		Story.introducer = s.npc
		await world._conversation.play(s.entry, s.npc, true, i < scenes.size() - 1)
		if s.has("extra"):
			Acquaintance.introduce(s.extra)
	GameState.scene_cast = []
	GameState.save_game()
	world._fade_cast(true, 0.3)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._update_empty_hint()
	return true
