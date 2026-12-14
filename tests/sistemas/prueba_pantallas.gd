extends Prueba
## Prueba de humo de las pantallas: se cargan, se dejan correr un rato y se cierran.
## No comprueba nada por dentro: si algo se rompe, Godot escribe un «SCRIPT ERROR»
## y tests/ejecutar.sh falla. Usa la partida de prueba «antes del capturador».

const PARTIDA := "res://src/data/contenido/partidas_prueba/antes_del_capturador.json"
const TITULO := "res://src/screens/titulo/title_screen.tscn"
const MUNDO := "res://src/screens/mundo/world_screen.tscn"
const MAZMORRA := "res://src/screens/mazmorra/dungeon_screen.tscn"


func preparar() -> void:
	var datos := FileAccess.get_file_as_string(PARTIDA)
	var f := FileAccess.open(GameState.save_path(), FileAccess.WRITE)
	f.store_string(datos)
	f.close()
	GameState.load_game()


func _arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Monta la escena, la deja correr `frames` fotogramas y la quita.
func _correr(ruta: String, frames := 90) -> Node:
	var escena: Node = (load(ruta) as PackedScene).instantiate()
	_arbol().root.add_child(escena)
	for i in frames:
		await _arbol().process_frame
	return escena


func _quitar(escena: Node) -> void:
	escena.queue_free()
	await _arbol().process_frame


func prueba_titulo() -> void:
	var t: Node = await _correr(TITULO, 30)
	ok(is_instance_valid(t), "el título se monta")
	await _quitar(t)


func prueba_mundo() -> void:
	var w: Node = await _correr(MUNDO, 120)
	ok(is_instance_valid(w), "el mundo se monta con la partida de prueba")
	await _quitar(w)


func prueba_mazmorra_de_la_grieta() -> void:
	GameState.expedition = ["kenji", "yuna"]
	var d: Node = await _correr(MAZMORRA, 120)
	ok(is_instance_valid(d), "la grieta se monta con el grupo")
	await _quitar(d)
	GameState.expedition = []


func prueba_combate() -> void:
	var c := CombatView.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arbol().root.add_child(c)
	c.setup(["turbina", "torreta"], ["kenji", "yuna"], [], {}, 2)
	for i in 120:
		await _arbol().process_frame
	ok(is_instance_valid(c), "un combate contra dos se monta y empieza")
	await _quitar(c)


## Móvil: arrastrar desplaza la lista sin elegir nada; tocar sin mover, sí elige.
func prueba_movil_se_desplaza_arrastrando() -> void:
	for id: String in CharacterDB.RELATIONS:
		Acquaintance.introduce(id)
	var m := PhoneOverlay.new()
	_arbol().root.add_child(m)
	m.open()
	m._go("relations")
	await _arbol().process_frame
	ok(m._rows().size() > m._visible_rows(), "hay más relaciones de las que caben")
	var x := PhoneOverlay.LIST_X + 100.0
	var y := PhoneOverlay.LIST_Y + 200.0
	var raton := func(kind: String, pos: Vector2, rel := Vector2.ZERO) -> void:
		var e: InputEventMouse
		if kind == "mover":
			e = InputEventMouseMotion.new()
			(e as InputEventMouseMotion).relative = rel
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
		else:
			e = InputEventMouseButton.new()
			(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
			(e as InputEventMouseButton).pressed = kind == "pulsar"
		e.position = pos * m._k + m._phone.position   # el móvil va escalado (PhoneOverlay._k)
		if e is InputEventMouseMotion:
			(e as InputEventMouseMotion).relative = rel * m._k
		m._gui_input(e)
	raton.call("pulsar", Vector2(x, y))
	for k in 10:
		raton.call("mover", Vector2(x, y - 40.0 * (k + 1)), Vector2(0, -40))
	raton.call("soltar", Vector2(x, y - 400.0))
	ok(m._scroll > 0, "arrastrar hacia arriba baja la lista")
	igual(m._screen, "relations", "y no abre ninguna ficha")
	var antes: int = m._scroll
	raton.call("pulsar", Vector2(x, y))
	raton.call("mover", Vector2(x, y + 300.0), Vector2(0, 300))
	raton.call("soltar", Vector2(x, y + 300.0))
	ok(m._scroll < antes, "arrastrar hacia abajo la sube")
	m.queue_free()
	await _arbol().process_frame


## Móvil: las apps nuevas abren su pantalla y Ajustes lista las opciones.
func prueba_movil_apps_y_ajustes() -> void:
	var m := PhoneOverlay.new()
	_arbol().root.add_child(m)
	m.open()
	ok(m._k >= 1.0, "el móvil sale algo más grande que su dibujo (escala %.2f)" % m._k)
	var ids: Array = PhoneOverlay.APPS.map(func(a: Dictionary) -> String: return a.id)
	for app: String in ["agenda", "map", "music", "settings"]:
		ok(app in ids, "está la app " + app)
	var pedido := [false]
	m.map_requested.connect(func() -> void: pedido[0] = true)
	m._open_app(ids.find("map"))
	ok(pedido[0], "la app Mapa pide abrir el mapa")
	m._go("settings")
	var filas := m._rows()
	ok("volumen_musica" in filas and "visualizacion" in filas and "salir" in filas, "Ajustes tiene las opciones y Salir")
	m._go("agenda")
	ok(String(m._rows()[0]).begins_with("h|"), "la agenda empieza con la cabecera de hoy")
	m._go("music")
	igual(m._rows()[0], "", "la primera de Música es «la de cada momento»")
	m.queue_free()
	await _arbol().process_frame


## Subida de nivel: sin nadie que suba no se abre; con alguien, sí, y se cierra al tocar.
func prueba_pantalla_de_subida_de_nivel() -> void:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arbol().root.add_child(c)
	await LevelUpPanel.show_in(c, [{"id": "ren", "from": 2, "to": 2}])
	igual(c.get_child_count(), 0, "si nadie sube, no sale nada")
	var r := GameState.level_up(CharacterDB.PROTAGONIST)
	LevelUpPanel.show_in(c, [r])
	await _arbol().process_frame
	igual(c.get_child_count(), 1, "si alguien sube, sale la pantalla")
	var panel := c.get_child(0) as LevelUpPanel
	panel._ready_at = 0
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	panel._gui_input(e)
	await _arbol().process_frame
	igual(c.get_child_count(), 0, "un toque la cierra")
	c.queue_free()
	await _arbol().process_frame
