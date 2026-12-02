class_name WorldDungeons
extends RefCounted
## Entradas a las mazmorras desde el mundo: la grieta de Colinas (mirarla, entrar con los avisados o el día límite) y la entrada de La Torre.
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
func enter_rift(forced: bool = false) -> bool:
	var team: Variant = RiftCall.called()
	if forced:
		var who: Array = ChapterDB.EXPEDITION.filter(func(w: String) -> bool: return Acquaintance.is_friend(w))
		team = await TeamPicker.ask(world, who, ChapterDB.EXPEDITION_SIZE, false)
	if team == null or (team as Array).is_empty():
		GameState.set_flag(Pressure.DECIDED, false)
		return false
	RiftCall.clear()
	GameState.set_flag(Pressure.DECIDED)
	GameState.expedition = team
	GameState.location_id = "plaza"
	GameState.save_game()
	SceneRouter.go_to(world.DUNGEON_SCREEN)
	return true


## Escena a la entrada de una mazmorra: Ren decide si entra («Entrar en la torre»)
## o se lo piensa. Al entrar empieza el modo mazmorra (DungeonScreen).
func dungeon_entrance(delay: float = 0.0) -> void:
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	world._empty_hint.visible = false
	if delay > 0.0:
		await world.get_tree().create_timer(delay).timeout   # deja ver el cartel de la ubicación
	world._show_hud(false)
	GameState.set_flag("entrar_mazmorra", false)
	await world._conversation.play(Story.cue("torre_llegada"), "")
	if GameState.get_flag("entrar_mazmorra"):
		GameState.set_flag("entrar_mazmorra", false)
		GameState.save_game()
		SceneRouter.go_to(world.DUNGEON_SCREEN)
		return
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._update_empty_hint()
