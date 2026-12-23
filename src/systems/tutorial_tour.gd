class_name TutorialTour
extends RefCounted
## Recorrido de tutoriales: una partida de prueba (src/data/contenido/partidas_prueba/
## recorrido_tutoriales.json) que va de lección en lección sin lo que no enseña
## nada. Cada lección monta el estado de la partida con las funciones del juego,
## como los generadores de tests/partidas_prueba/, y salta al sitio donde se ve lo
## que explica. En el mundo, el botón «Siguiente lección» [N] salta a la siguiente.
## Las fichas ya vistas (Tutorial) se conservan entre lecciones.
##
## Lecciones:
##   1. Primer día: partida nueva, el día 1 con guion (moverse, mapa, hablar, móvil).
##   2. Planes y relaciones: martes 8 por la mañana en casa (clase, el plan de Rika).
##   3. Primer combate: la primera incursión con Kenji (combate guiado).
##   4. Combate con habilidades: la segunda incursión, con Rika (habilidades, objetos).
##   5. La grieta: dentro, con el grupo, el escáner y el capturador (mazmorra,
##      criaturas, terminales, analizar, capturar).

## Lección en curso (1..STAGES.size()); 0 o sin flag = no es el recorrido.
const FLAG := "recorrido_tutoriales"
## Lo que arranca la lección al cargar el mundo (`beat:<suceso>:<compañero>`).
const START_FLAG := "recorrido_inicio"

const STAGES := [
	{"id": "primer_dia", "name": "Primer día"},
	{"id": "planes", "name": "Planes y relaciones"},
	{"id": "primer_combate", "name": "Primer combate"},
	{"id": "habilidades", "name": "Combate con habilidades"},
	{"id": "grieta", "name": "La grieta"},
]
const WORLD_SCREEN := "res://src/screens/mundo/world_screen.tscn"
const DUNGEON_SCREEN := "res://src/screens/mazmorra/dungeon_screen.tscn"


static func stage() -> int:
	return int(GameState.get_flag(FLAG, 0))


static func active() -> bool:
	return stage() > 0


static func has_next() -> bool:
	return active() and stage() < STAGES.size()


static func next_name() -> String:
	return STAGES[stage()].name if has_next() else ""


## Lo que tiene que arrancar el mundo al cargar (y se borra).
static func take_start() -> String:
	var s := str(GameState.get_flag(START_FLAG, ""))
	GameState.flags.erase(START_FLAG)
	return s


## Salta a la siguiente lección: monta su estado, guarda y cambia de pantalla.
static func go_next() -> void:
	if not has_next():
		return
	var i := stage()
	setup(i)
	GameState.save_game()
	SceneRouter.go_to(DUNGEON_SCREEN if STAGES[i].id == "grieta" else WORLD_SCREEN)


## Monta la lección `i` (0 = la primera). Conserva las fichas ya vistas.
static func setup(i: int) -> void:
	var kept := {}
	for k: String in GameState.flags:
		if k.begins_with(Tutorial.SEEN):
			kept[k] = GameState.flags[k]
	GameState.new_game()
	GameState.flags.merge(kept)
	match STAGES[i].id:
		"planes":
			_after_day_one()
			GameState.advance_days(1)   # martes 8: clase por la mañana, plan de Rika por la tarde
			GameState.set_location(LocationDB.HOME)
			GameState.time_slot = 0
		"primer_combate":
			_after_day_one()
			_meet_yuna()
			GameState.advance_days(15 - GameState.day_number())   # lunes 21: ya puede pasar
			GameState.set_location("parque")
			GameState.time_slot = 2
			GameState.set_flag(START_FLAG, "beat:incursion_1:kenji")
		"habilidades":
			_after_day_one()
			_meet_yuna()
			_timeline([[15, "incursion_1"], [16, "reunion"]])
			GameState.advance_days(1)
			GameState.set_flag("suceso:incursion_1")
			GameState.set_flag("plan_hecho:reunion_cloacas")
			GameState.set_flag("conoce_criaturas")
			GameState.incursion_done = true
			GameState.first_creature_fight_done = true
			GameState.grant_xp([CharacterDB.PROTAGONIST] + Array(ChapterDB.EXPEDITION), ProgressionDB.xp_total(2))
			GameState.inventory = {"pochicola": 3, "batido": 2}
			GameState.set_location("parque")
			GameState.time_slot = 2
			GameState.set_flag(START_FLAG, "beat:incursion_2:rika")
		"grieta":
			_after_day_one()
			_meet_yuna()
			_timeline([[15, "incursion_1"], [16, "reunion"], [17, "incursion_2"], [18, "incursion_3"],
					[19, "grieta"], [21, "exploracion_1"], [22, "escaner"]])
			GameState.advance_days(1)
			for f in ["suceso:incursion_1", "suceso:incursion_2", "suceso:incursion_3", "conoce_criaturas",
					"plan_hecho:reunion_cloacas", "plan_hecho:investigacion_colinas", "grieta_entrar"]:
				GameState.set_flag(f)
			GameState.incursion_done = true
			GameState.first_creature_fight_done = true
			GameState.grant_xp([CharacterDB.PROTAGONIST] + Array(ChapterDB.EXPEDITION), ProgressionDB.xp_total(4))
			GameState.inventory = {ItemDB.SCANNER: 1, Capture.ITEM: 1, "pochicola": 3, "batido": 2, "bateria": 1}
			GameState.capturer = {"charged": true, "ready_day": 0, "by": ""}
			GameState.money = 6000
			# El escáner y el capturador de la grieta ya están cogidos.
			GameState.dungeons[ChapterDB.RIFT_MAP] = {"taken": {"0|19,8": true, "0|3,4": true}}
			GameState.expedition = ["rika", "kenji", "shiori"]
			GameState.set_location("plaza")
			GameState.time_slot = 1
	GameState.set_flag(FLAG, i + 1)


## Sin el día 1 con guion: como si ya se hubiera jugado.
static func _after_day_one() -> void:
	GameState.story_step = ""
	GameState.intro_done = true


static func _meet_yuna() -> void:
	GameState.acquaintance["yuna"] = Acquaintance.FRIEND
	GameState.set_flag(Tagalong.GROUP_FLAG + "yuna")
	NpcLife.meet("yuna", "rika")
	NpcLife.meet("yuna", "shiori")


## Fases en su día ([día, fase]), para que los sucesos «N días después» cuadren.
static func _timeline(steps: Array) -> void:
	for step: Array in steps:
		GameState.advance_days(int(step[0]) - GameState.day_number())
		GameState.set_phase(step[1])
