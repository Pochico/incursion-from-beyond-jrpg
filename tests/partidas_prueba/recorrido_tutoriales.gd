extends Node
## Crea la partida de prueba «Recorrido de tutoriales» (src/data/contenido/partidas_prueba/):
## la primera lección de TutorialTour (partida nueva, el día 1 con guion) con el
## recorrido activado, sin ninguna ficha vista. En el mundo, «Siguiente lección» [N]
## salta a la siguiente. Se abre con F6 (o
## `godot --headless --path . res://tests/partidas_prueba/recorrido_tutoriales.tscn`).
## Si cambia el estado de la partida (GameState) o TutorialTour, vuelve a generarla.

func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	Tutorial.reset()
	TutorialTour.setup(0)
	GameState.save_slot = 99   # ranura aparte: las del jugador no se tocan
	GameState.save_game()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path()))
	GameState.delete_slot(99)
	data["titulo"] = "Recorrido de tutoriales"
	var out := FileAccess.open("res://src/data/contenido/partidas_prueba/recorrido_tutoriales.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(data, "\t"))
	out.close()
	print("día ", GameState.day_number(), " paso ", GameState.story_step, " lección ", TutorialTour.stage())
	get_tree().quit()
