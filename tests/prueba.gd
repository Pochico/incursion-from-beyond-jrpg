class_name Prueba
extends RefCounted
## Base de las pruebas de tests/sistemas/ (las lanza tests/ejecutar.tscn).
## Cada método `prueba_*` es una prueba; antes de cada una se empieza partida nueva.
## Comprobaciones: `ok(condición, mensaje)` y `igual(a, b, mensaje)`.

var fallos: Array[String] = []


func ok(condicion: bool, mensaje: String) -> void:
	if not condicion:
		fallos.append(mensaje)


func igual(a: Variant, b: Variant, mensaje: String) -> void:
	if a != b:
		fallos.append("%s (sale %s, se esperaba %s)" % [mensaje, str(a), str(b)])


## Se prepara cada prueba con una partida nueva, sin intro ni guion.
func preparar() -> void:
	GameState.new_game()
	GameState.intro_done = true
	GameState.story_step = ""


# --- Ayudas para pruebas con pantallas ------------------------------------------------

var _pulsando := false


func arbol() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Carga una partida guardada (JSON) como si la hubiera guardado el jugador.
func cargar_partida(ruta: String) -> void:
	var f := FileAccess.open(GameState.save_path(), FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(ruta))
	f.close()
	GameState.load_game()


## Un «dedo» que pulsa aceptar cada pocos fotogramas hasta `soltar()`: pasa las
## conversaciones y elige la primera opción.
func pulsar() -> void:
	_pulsando = true
	var n := 0
	while _pulsando:
		n += 1
		if n % 6 == 0:
			for pressed in [true, false]:
				var e := InputEventAction.new()
				e.action = "ui_accept"
				e.pressed = pressed
				Input.parse_input_event(e)
		await arbol().process_frame


func soltar() -> void:
	_pulsando = false


## Espera a que `estado.hecho` sea true o a que pasen `frames` fotogramas.
func esperar(estado: Dictionary, frames := 3000) -> bool:
	for i in frames:
		if estado.hecho:
			return true
		await arbol().process_frame
	return false
