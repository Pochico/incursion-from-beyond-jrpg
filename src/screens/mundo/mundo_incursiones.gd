class_name WorldIncursions
extends RefCounted
## Combates e incursiones en la calle: los sucesos de guion de ChapterDB.BEATS (StoryBeats) y el combate con fundidos.
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## Fundido → combate → fundido. Devuelve si ha ganado el grupo.
## En el primer combate contra una criatura lucha también un compañero
## (`ally_hint` o uno al azar) con habilidades al azar de todo el catálogo.
## `enemies`: un id o una lista (hasta tres). Con `ally_hint` contra criaturas,
## ese compañero lucha con Ren (con 2 habilidades al azar, provisional hasta que
## cada uno tenga las suyas).
func run_combat(enemies: Variant, ally_hint: String = "", rules: Dictionary = {}) -> bool:
	world.mode = WorldScreen.Mode.COMBAT
	var enemy_id: String = enemies[0] if enemies is Array else enemies
	var ally := ""
	var ally_skills: Array = []
	if rules.get("basic_only", false):
		ally = ally_hint   # la primera incursión: quien estaba con Ren, sin habilidades
		GameState.first_creature_fight_done = true
	elif CharacterDB.is_enemy(enemy_id) and (ally_hint != "" or not GameState.first_creature_fight_done):
		GameState.first_creature_fight_done = true
		ally = ally_hint if ally_hint != "" else CharacterDB.COMPANIONS.pick_random()
	await SceneRouter.fade_out(0.25)
	# Criaturas en la calle: al nivel de Ren (ver ProgressionDB). Las personas, al suyo.
	var level := ProgressionDB.street_creature_level(GameState.level_of(CharacterDB.PROTAGONIST)) \
			if CharacterDB.is_enemy(enemy_id) else 0
	world._combat.setup(enemies, ally, ally_skills, {}, level, false, rules)
	await SceneRouter.fade_in(0.25)
	world._combat.begin()
	var won: bool = await world._combat.finished
	GameState.record("combat", CharacterDB.PROTAGONIST, enemy_id, {"won": won, "ally": ally},
			[ally] if ally != "" else [])
	await SceneRouter.fade_out(0.25)
	world._combat.visible = false
	await SceneRouter.fade_in(0.25)
	world.mode = WorldScreen.Mode.TALK
	return won


## Reproduce el suceso de guion `beat` (ChapterDB.BEATS) con `npc_id`.
## `action`: lo que Ren iba a hacer con él ("" si salta al acabar un plan).
func run_beat(beat: String, npc_id: String, action: String) -> void:
	StoryBeats.mark_done(beat)
	match beat:
		"incursion_1":
			await run_incursion(npc_id, action)
		"incursion_2", "incursion_3":
			await run_street_incursion(beat, npc_id)


## Primera incursión: la conversación con `npc_id` (si la hay) se corta de golpe,
## tiembla todo, aparece la criatura de esta partida y hay que combatirla los dos
## solos, sin habilidades ni objetos. Si ganan, los dos suben un nivel.
func run_incursion(npc_id: String, action: String) -> void:
	var enemy_id := GameState.incursion_enemy
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	if action != "":
		await world._conversation.play(Story.pick(npc_id, Story.moment_for(action)), npc_id, true, true, world.INCURSION_CUT_AFTER)
	await world._conversation.play(Story.cue("temblor"), npc_id, true, true)   # tiembla: Story.efecto en el diálogo
	await world._conversation.play(Story.pick(npc_id, "alarma"), npc_id, true, true)
	await world._conversation.play(Story.cue("aparece_" + enemy_id), enemy_id, true)
	var pair := [CharacterDB.PROTAGONIST, npc_id]
	var before := pair.map(func(w: String) -> int: return GameState.level_of(w))
	var won := await run_combat(enemy_id, npc_id, {"basic_only": true})
	if won:
		# Suben un nivel (si la EXP del combate no les ha subido ya).
		var up: Array[String] = []
		for i in pair.size():
			if GameState.level_of(pair[i]) == before[i]:
				GameState.level_up(pair[i])
			up.append(CharacterDB.display_name(pair[i]))
		Toast.show_in(world, Idioma.f("%s suben al nivel %d", [" y ".join(up), GameState.level_of(npc_id)]), UIStyle.LIME, 4.0, 170.0)
	GameState.incursion_done = true
	GameState.set_flag("con_incursion_1", npc_id)
	# Todos los presentes lo han visto: a partir de aquí saben que existen las criaturas.
	GameState.record("incursion", enemy_id, npc_id, {"won": won}, Social.present(), "incursion_1")
	GameState.set_flag("conoce_criaturas")
	GameState.set_flag("lugar_incursion", LocationDB.display_name(GameState.location_id))
	GameState.set_phase("incursion_1")
	var result := {"resultado": "gana" if won else "pierde"}
	await world._conversation.play(Story.cue("derrota_%s_%s" % [enemy_id, result.resultado]), npc_id, true, true)
	await world._conversation.play(Story.pick(npc_id, "tras_incursion", result), npc_id)
	if action != "":
		world.tiempo.announce_plans()   # el grupo convoca la reunión (tras un plan, ya avisa world._play_plan)


## Incursiones 2 y 3 (ChapterDB.BEATS): al llegar a un sitio, tiembla todo y
## aparecen criaturas; Ren lucha con `ally_id` (alguien del grupo que estaba
## allí). Escenas `<cue>_aparece` y `<cue>_despues` (capitulo1_incursiones.dialogue); la
## segunda sabe si ganaron por el flag `incursion_ganada`.
func run_street_incursion(beat: String, ally_id: String) -> void:
	var b: Dictionary = ChapterDB.BEATS[beat]
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	world._empty_hint.visible = false
	await world.get_tree().create_timer(1.4).timeout   # deja ver el cartel de la ubicación
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	await world._conversation.play(Story.cue(b.cue + "_aparece"), ally_id, true, true)   # el temblor va en la escena
	var won := await run_combat(b.enemies, ally_id)
	GameState.set_flag("incursion_ganada", won)
	GameState.set_flag("con_" + beat, ally_id)
	GameState.set_flag("lugar_" + beat, LocationDB.display_name(GameState.location_id))
	GameState.record("incursion", b.enemies[0], ally_id, {"won": won}, Social.present(), beat)
	GameState.set_phase(b.sets_phase)
	await world._conversation.play(Story.cue(b.cue + "_despues"), ally_id)
	GameState.save_game()
	world._fade_cast(true, 0.3)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._update_empty_hint()
	world.tiempo.announce_plans()
