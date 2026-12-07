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
