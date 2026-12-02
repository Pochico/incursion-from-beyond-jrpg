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
