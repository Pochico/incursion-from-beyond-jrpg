class_name WorldDungeons
extends RefCounted
## La grieta de Colinas desde el mundo: mirarla y entrar con los avisados o el día límite.
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## Colinas desde la fase `grieta` (LocationDB `from_phase` → `rift`).
func has_rift() -> bool:
	return LocationDB.get_location(GameState.location_id).get("rift", false)


## «La grieta»: mirarla (cue `grieta_mirar`). Si Ren ha avisado por el móvil a
## alguien (RiftCall) y decide entrar (flag Pressure.DECIDED en la escena), entra
## con los avisados: enter_rift.
func look_at_rift() -> void:
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	GameState.set_flag(Pressure.DECIDED, false)
	await world._conversation.play(Story.cue("grieta_mirar"), "")
	if GameState.get_flag(Pressure.DECIDED) and await enter_rift():
		return
	world._fade_cast(true, 0.25)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)


## Entrar en la grieta desde Colinas. Normalmente con los que Ren ha avisado por
## el móvil (RiftCall). `forced` = el día límite: el grupo se planta en casa y se
## elige equipo allí mismo (TeamPicker, ChapterDB.EXPEDITION), sin «Ahora no».
## Si no es el día límite, alguno puede echarse atrás (Team.wants_to_enter); si
## se echan atrás todos, no se entra. Después, las criaturas (pick_creatures).
func enter_rift(forced: bool = false) -> bool:
	var team: Variant = RiftCall.called()
	if forced:
		var who: Array = ChapterDB.EXPEDITION.filter(func(w: String) -> bool: return Acquaintance.is_friend(w))
		team = await TeamPicker.ask(world, who, ChapterDB.EXPEDITION_SIZE, false)
	if team == null or (team as Array).is_empty():
		GameState.set_flag(Pressure.DECIDED, false)
		return false
	Team.entry_notes.clear()
	if not forced:
		var roll := Team.roll_enter(team)
		if roll.ok.is_empty():
			RiftCall.clear()
			GameState.set_flag(Pressure.DECIDED, false)
			Toast.show_in(world, Idioma.f("Al final %s no se animan a entrar hoy." if roll.no.size() > 1 else "Al final %s no se anima a entrar hoy.", Team.names(roll.no)),
					UIStyle.VIOLET, 3.0)
			return false
		if not roll.no.is_empty():
			Team.entry_notes.append(Idioma.f("%s al final no han querido entrar." if roll.no.size() > 1 else "%s al final no ha querido entrar.", Team.names(roll.no)))
		team = roll.ok
	await pick_creatures()
	RiftCall.clear()
	GameState.set_flag(Pressure.DECIDED)
	GameState.expedition = team
	GameState.location_id = "plaza"
	GameState.save_game()
	SceneRouter.go_to(world.DUNGEON_SCREEN)
	return true


## Criaturas capturadas que van con el grupo (hasta TeamDB.MAX_CREATURES; sin
## capturadas no pregunta). Las que no quieren entrar se quedan (Team.wants_to_enter).
func pick_creatures() -> void:
	GameState.expedition_creatures = []
	var who := Team.creature_candidates()
	if who.is_empty():
		return
	var picked: Variant = await TeamPicker.ask(world, who, TeamDB.MAX_CREATURES, true,
			{"title": "Criaturas", "note": "Hasta %d criaturas capturadas. Elegidas: %d/%d.", "cancel": "Sin criaturas", "ren": false})
	if picked == null or (picked as Array).is_empty():
		return
	var roll := Team.roll_enter(picked)
	if not roll.no.is_empty():
		Team.entry_notes.append(Idioma.f("%s no han querido entrar." if roll.no.size() > 1 else "%s no ha querido entrar.", Team.names(roll.no)))
	GameState.expedition_creatures = roll.ok
