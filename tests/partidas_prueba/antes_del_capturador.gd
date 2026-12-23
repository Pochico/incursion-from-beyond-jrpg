extends Node
## Crea la partida de prueba «antes del capturador» (src/data/contenido/partidas_prueba/):
## fase `escaner`, con el escáner y sin el capturador, en Colinas junto a la
## grieta a mediodía, con el grupo a nivel 4. Se abre con F6 (o
## `godot --headless --path . res://tests/partidas_prueba/antes_del_capturador.tscn`).
## Si cambia el estado de la partida (GameState), vuelve a generarla.

func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	GameState.story_step = ""
	GameState.intro_done = true
	# Fases en su día (los sucesos «N días después» leen fase_dia:<fase>).
	# (Días desde la vuelta a clase: el 8 Ren conoce a Yuna; Rika y Shiori, el 4.)
	GameState.acquaintance["yuna"] = Acquaintance.FRIEND
	GameState.set_flag(Tagalong.GROUP_FLAG + "yuna")   # Kenji ya la ha traído tres veces
	NpcLife.meet("yuna", "rika")
	NpcLife.meet("yuna", "shiori")
	var timeline := [[15, "incursion_1"], [16, "reunion"], [17, "incursion_2"], [18, "incursion_3"],
			[19, "grieta"], [21, "exploracion_1"], [22, "escaner"]]
	for step in timeline:
		GameState.advance_days(int(step[0]) - GameState.day_number())
		GameState.set_phase(step[1])
	GameState.advance_days(1)   # día 23: el siguiente a tener el escáner
	for f in ["suceso:incursion_1", "suceso:incursion_2", "suceso:incursion_3",
			"plan_hecho:reunion_cloacas", "plan_hecho:investigacion_colinas", "grieta_entrar"]:
		GameState.set_flag(f)
	GameState.incursion_done = true
	GameState.first_creature_fight_done = true
	# Nivel 4 para Ren y el grupo de la grieta.
	var ids: Array = [CharacterDB.PROTAGONIST] + Array(ChapterDB.EXPEDITION)
	GameState.grant_xp(ids, ProgressionDB.xp_total(4))
	# Inventario: el escáner (sin capturador), algo de curas y dinero.
	GameState.inventory = {ItemDB.SCANNER: 1, "pochicola": 3, "batido": 2, "bateria": 1}
	GameState.money = 6000
	GameState.capturer = {}
	GameState.captured = []
	# En la grieta, el escáner ya está cogido.
	GameState.dungeons[ChapterDB.RIFT_MAP] = {"taken": {"0|19,8": true}}
	GameState.set_location("plaza")
	GameState.time_slot = 1
	GameState.add_message("shiori", "shiori", "Con el escáner podemos volver a la grieta. Avísame cuando estés allí.")
	GameState.save_slot = 99   # ranura aparte: las del jugador no se tocan
	GameState.save_game()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path()))
	GameState.delete_slot(99)
	data["titulo"] = "Antes del capturador"
	var out := FileAccess.open("res://src/data/contenido/partidas_prueba/antes_del_capturador.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(data, "\t"))
	out.close()
	print("día ", GameState.day_number(), " fase ", GameState.phase, " niveles ", GameState.levels, " capturador ", Capture.has_device())
	get_tree().quit()
