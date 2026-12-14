class_name WorldTraining
extends RefCounted
## Entrenar en el sitio (Training), solo o con alguien: su escena y lo que sube.
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## Hace la actividad del sitio, solo o con `partner`: su escena (la primera vez,
## la de descubrirla) y lo que sube.
func run_training(activity_id: String, partner: String = "") -> void:
	var a := TrainingDB.activity(activity_id)
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	world._empty_hint.visible = false
	world._show_hud(false)
	var first := not Training.discovered(activity_id)
	var cue: String = a.cue + ("_descubre" if first else "")
	Story.companion = partner
	GameState.scene_cast = [partner] if partner != "" else []
	world._fade_cast(false, 0.25)   # quien entrena con Ren sale en el retrato de la conversación
	await world._conversation.play(Story.cue(cue), partner)
	GameState.scene_cast = []
	Story.companion = ""
	var result := Training.perform(activity_id, partner)
	var stat: String = TrainingDB.STAT_NAMES[a.stat]
	if result.first:
		Toast.show_in(world, Idioma.f("Lo tendrás en cuenta: %s puede subir tu %s (una vez por semana)", [a.name, stat]), UIStyle.VIOLET, 5.0, 250.0)
	elif result.repeated:
		Toast.show_in(world, Idioma.f("Esta semana ya has entrenado %s", stat), UIStyle.VIOLET, 4.0, 250.0)
	else:
		var names: Array = result.gained.keys().map(func(w: String) -> String: return CharacterDB.display_name(w))
		Toast.show_in(world, "%s +%d · %s" % [stat, TrainingDB.STAT_GAIN, ", ".join(names)], UIStyle.LIME, 5.0, 250.0)
	if GameState.slot_id() != "noche":
		world.tiempo.pass_time()
	world._spawn_cast()
	world._fade_cast(true, 0.25)
	GameState.save_game()
	world._show_hud(true)
	world._refresh_hints()
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._update_empty_hint()
