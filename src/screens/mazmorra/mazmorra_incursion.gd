class_name DungeonRun
extends RefCounted
## La incursión: experiencia por explorar, salir (con o sin extracción), punto de guardado, qué queda a salvo y perderlo todo si cae el grupo o se sale sin extraer.
## Parte de DungeonScreen (src/screens/mazmorra/dungeon_screen.gd), que la crea y le da acceso a su escena (`world`).

var world: DungeonScreen


func _init(screen: DungeonScreen) -> void:
	world = screen


## EXP por explorar para el grupo (y la parte del resto de compañeros).
func explore_xp(amount: int, what: String) -> void:
	var results := GameState.grant_xp([CharacterDB.PROTAGONIST] + world._people(), amount)
	var ups := GameState.level_up_text(results)
	world._refresh_party()
	await world.get_tree().create_timer(2.6).timeout
	if not world.is_inside_tree():
		return
	world._log(Idioma.f("%s: + %d EXP.%s", [what, amount, ("  " + ups) if ups != "" else ""]))
	if ups != "":
		var was_busy: bool = world._busy
		world._busy = true
		await LevelUpPanel.show_in(world, results)
		world._busy = was_busy


## Primera vez en una planta (en esta partida): EXP por explorar.
func first_visit_xp() -> void:
	var seen: Dictionary = world._explorer.state.get_or_add("xp_floors", {})
	var k := str(world._map.level)
	if seen.has(k) or world._map.level == world._map.start_level:
		return
	seen[k] = true
	explore_xp(ProgressionDB.new_floor_xp(world._map.creature_level()), "Planta nueva")


## Fuera de una zona de extracción: aviso antes de salir.
func ask_exit() -> void:
	world._busy = true
	var ok := await ConfirmPopup.ask(world, Idioma.f("¿Salir de %s?", world._place_name()),
			world.EXIT_WARNING, "Salir", "Continuar explorando")
	world._busy = false
	if ok:
		exit(false)
	else:
		world._log("Sigues explorando. Busca una zona de extracción (círculo cian) o vuelve a la entrada.")


## Vuelta a la calle: salir de la mazmorra cuenta como una actividad (pasa la franja).
## Sin `extracted`, se pierde lo conseguido en la incursión.
func exit(extracted: bool) -> void:
	if world._busy:
		return
	world._busy = true
	world._clear_options()
	if not extracted:
		lose_run()
	if world._rift:
		# Primera exploración hecha; con el escáner fuera, la fase siguiente (se abre el Pidl).
		if GameState.item_count(ItemDB.SCANNER) > 0 and not GameState.phase_at_least("escaner"):
			GameState.set_phase("escaner")
		elif not GameState.phase_at_least("exploracion_1"):
			GameState.set_phase("exploracion_1")
		if Capture.has_device() and GameState.phase_at_least("escaner") and not GameState.phase_at_least("captura"):
			GameState.set_phase("captura")   # sale de la grieta con el capturador
		GameState.expedition = []
	GameState.expedition_creatures = []
	if GameState.dungeon_test != "":   # mapa de prueba del móvil: sin pasar la franja
		GameState.dungeon_test = ""
		GameState.save_game()
		SceneRouter.go_to(world.WORLD_SCREEN)
		return
	# Sale una franja más tarde (los mensajes de esa franja los anuncia el mundo al volver).
	if GameState.slot_id() != "noche":
		GameState.advance_slot()
	GameState.save_game()
	SceneRouter.go_to(world.WORLD_SCREEN)


## Lo conseguido hasta ahora queda a salvo: al entrar y en cada punto de guardado.
func mark_run_start() -> void:
	world._run_start = {"inventory": GameState.inventory.duplicate(), "money": GameState.money,
		"taken": world._explorer.state.taken.duplicate(), "defeated": world._explorer.state.defeated.duplicate()}


## Punto de guardado: asegura lo conseguido (ya no se pierde al salir sin
## extraer) y guarda la partida.
func use_save_point() -> void:
	if world._busy:
		return
	mark_run_start()
	GameState.save_game()
	world._log("Conectas el móvil a la terminal. Partida guardada: lo que llevas ya está a salvo.")


## Deshace lo ganado desde que se entró (o desde el último punto de guardado): lo
## que haya de más en el inventario y el dinero vuelve a lo que había (lo gastado
## no se recupera) y los objetos cogidos vuelven a la mazmorra. Puertas, palancas,
## criaturas vencidas y mapa siguen igual, salvo las criaturas que soltaron algo:
## vuelven, para poder ganarlo otra vez.
func lose_run() -> void:
	var before: Dictionary = world._run_start.inventory
	for id: String in GameState.inventory.keys():
		GameState.inventory[id] = mini(GameState.inventory[id], before.get(id, 0))
	GameState.money = mini(GameState.money, world._run_start.money)
	world._explorer.restore_items(world._run_start.taken)
	world._explorer.restore_drops(world._run_start.defeated)


## El grupo ha caído: de vuelta a la entrada como al entrar (se pierde todo lo
## de esta incursión, también lo asegurado en puntos de guardado) y con la vida llena.
func restart_at_entry() -> void:
	await SceneRouter.fade_out(0.25)
	world._run_start = world._entry.duplicate(true)
	lose_run()
	world._vitals = {}
	world._explorer.setup(world._map, GameState.dungeon_state(world._map_id))
	DungeonLook.apply(world._view, world._explorer)
	world._charges = ItemDB.charges(ItemDB.SCANNER) if GameState.item_count(ItemDB.SCANNER) > 0 else 0
	world._refresh_party()
	world._combat.visible = false
	await SceneRouter.fade_in(0.25)
	world.queue_redraw()
	world._busy = false
	world._log("Os despertáis en la entrada. Todo lo de esta incursión se ha perdido.")
	world._on_moved()
