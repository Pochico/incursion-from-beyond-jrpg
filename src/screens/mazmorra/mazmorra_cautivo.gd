class_name DungeonCaptive
extends RefCounted
## La criatura capturada en la grieta: su escena al acabar el combate, dejarla en la sala segura, ponerla al entrar y hablar con ella; y las conversaciones dentro de la mazmorra.
## Parte de DungeonScreen (src/screens/mazmorra/dungeon_screen.gd), que la crea y le da acceso a su escena (`world`).

var world: DungeonScreen


func _init(screen: DungeonScreen) -> void:
	world = screen


## Primera captura, aún dentro: la criatura habla desde el capturador y pide
## clemencia (`primera_captura`). El grupo la deja en la sala de la terminal
## (punto de guardado) hasta la siguiente incursión y aparece allí con ella.
func first_capture_here() -> void:
	var creature := Capture.pending_scene()
	await play_talk(Story.cue("primera_captura"), creature)
	Capture.scene_done()
	var spot := safe_room_spot()
	if spot.is_empty():
		return
	Capture.leave_captive(creature, world._map_id, spot.level, spot.cell)
	world._map.floors[spot.level].things[spot.cell] = {"type": DungeonMap.CAPTIVE, "enemy": creature}
	await SceneRouter.fade_out(0.4)
	world._explorer.relocate(spot.level, spot.stand, spot.facing)
	await SceneRouter.fade_in(0.4)
	world._log("Dejáis a %s en la sala de la terminal, dentro del capturador. Volveréis a por respuestas." % CharacterDB.display_name(creature))


## Conversación dentro de la mazmorra, con el grupo como presentes y la vista detrás oscurecida.
func play_talk(entry: Dictionary, npc: String) -> void:
	GameState.scene_cast = world._party.duplicate()
	world._talk_shade.visible = true
	await world._talk.play(entry, npc)
	world._talk_shade.visible = false
	GameState.scene_cast = []


## Sitio en la sala segura (la del punto de guardado; si no hay, la entrada):
## {level, cell (la criatura), stand (donde se queda el grupo), facing}.
func safe_room_spot() -> Dictionary:
	var anchor := {}
	for i in world._map.floors.size():
		for c: Vector2i in world._map.floors[i].things:
			if world._map.floors[i].things[c].type == DungeonMap.SAVE and (anchor.is_empty() or i == world._map.level):
				anchor = {"level": i, "cell": c}
	if anchor.is_empty():
		anchor = {"level": world._map.start_level, "cell": world._map.start}
	var keep := world._map.level
	world._map.set_level(anchor.level)
	var found := {}
	var seen := {anchor.cell: true}
	var queue: Array = [anchor.cell]
	while not queue.is_empty() and found.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in 4:
			var n: Vector2i = c + DungeonMap.DIRS[d]
			if seen.has(n) or not world._map.can_cross(c, d):
				continue
			seen[n] = true
			queue.append(n)
			# La criatura en `n` y el grupo en `c`, mirándola (los dos sitios libres).
			if not world._map.things.has(n) and not world._map.is_extraction(n) and not world._map.things.has(c) and c != anchor.cell:
				found = {"level": anchor.level, "cell": n, "stand": c, "facing": d}
				break
	world._map.set_level(keep)
	return found


## Al entrar: si dejaron aquí a la criatura capturada, sale en su sitio.
func place_captive() -> void:
	var c := Capture.captive_in(world._map_id)
	if c.is_empty() or int(c.level) >= world._map.floors.size():
		return
	var cell := Vector2i(int(c.cell[0]), int(c.cell[1]))
	world._map.floors[int(c.level)].things[cell] = {"type": DungeonMap.CAPTIVE, "enemy": c.id}


## Hablar con la criatura cautiva: el mismo día, espera; en otra incursión, el
## interrogatorio (`cautivo_interrogar`).
func talk_to_captive(creature: String, _cell: Vector2i) -> void:
	if world._busy:
		return
	world._busy = true
	var c := Capture.captive_in(world._map_id)
	var later := not c.is_empty() and GameState.day_number() > int(c.get("day", 0))
	await play_talk(Story.cue("cautivo_interrogar" if later else "cautivo_espera"), creature)
	world._busy = false
	world._on_moved()
