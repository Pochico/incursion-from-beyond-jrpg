extends Prueba
## Flujo real de la grieta, sin nadie delante (ver Prueba.pulsar): la escena de la
## primera captura, dejar la criatura en la sala segura y que siga allí al volver.

const PARTIDA := "res://src/data/contenido/partidas_prueba/antes_del_capturador.json"
const MAZMORRA := "res://src/screens/mazmorra/dungeon_screen.tscn"


func preparar() -> void:
	cargar_partida(PARTIDA)
	GameState.expedition = ["kenji", "yuna"]


func _montar() -> DungeonScreen:
	var d: DungeonScreen = (load(MAZMORRA) as PackedScene).instantiate()
	arbol().root.add_child(d)
	for i in 60:
		await arbol().process_frame
	return d


func prueba_primera_captura_en_la_sala_segura() -> void:
	var d := await _montar()
	ok(not d.cautivo.safe_room_spot().is_empty(), "la grieta tiene sala segura (punto de guardado)")
	GameState.set_flag("primera_captura_pendiente", "turbina")
	pulsar()
	var estado := {"hecho": false}
	var escena := func() -> void:
		await d.cautivo.first_capture_here()
		estado.hecho = true
	escena.call()
	ok(await esperar(estado), "la escena de la primera captura termina")
	soltar()
	var cautiva: Dictionary = Capture.captive_in("grieta")
	igual(cautiva.get("id", ""), "turbina", "la turbina queda cautiva en la grieta")
	d.queue_free()
	await arbol().process_frame
	# Otra incursión: la criatura sigue en su sitio.
	var d2 := await _montar()
	var nivel: int = cautiva.get("level", 0)
	var celda := Vector2i(cautiva.cell[0], cautiva.cell[1])
	var cosa: Dictionary = d2._map.floors[nivel].things.get(celda, {})
	igual(cosa.get("type", ""), DungeonMap.CAPTIVE, "al volver, la criatura cautiva está en la sala segura")
	d2.queue_free()
	await arbol().process_frame
	GameState.expedition = []
