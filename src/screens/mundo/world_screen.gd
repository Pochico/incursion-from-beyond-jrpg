class_name WorldScreen
extends Control
## Pantalla de juego principal.
##
## Reúne en una sola escena:
##  - El fondo de la ubicación actual (compartido por escenario y conversación).
##  - La interfaz de escenario: personajes interactuables con silueta de color.
##  - La interfaz de conversación (ConversationView).
##  - El mapa superpuesto (tecla M) y el menú de interacción.
##  - El móvil (tecla T). Solo fuera de combate.
##
## Flujo: introducción en negro → libre (casa) → mapa → ubicación → personajes.
##
## Capas del escenario: `Backdrop` (la ubicación) contiene `Props` (objetos
## examinables, parte de la habitación) y `Scenario` (personajes). Así, al
## fundir a negro la ubicación desaparece todo junto, y al conversar solo se
## ocultan los personajes (salen en grande en la conversación): los objetos
## nunca quedan sobre negro ni la habitación se queda sin ellos. Los fundidos
## pasan siempre por `_fade_room` y `_fade_cast`, que cancelan el anterior.
## Mientras hay un paso de guion activo (capítulo 1, ver ChapterDB) se avisa del
## objetivo, solo se puede ir a su destino y al llegar se reproducen sus escenas.

enum Mode { INTRO, EXPLORE, MAP, MENU, TALK, TRAVEL, COMBAT, PHONE }

const TITLE_SCREEN := "res://src/screens/titulo/title_screen.tscn"
const DUNGEON_SCREEN := "res://src/screens/mazmorra/dungeon_screen.tscn"
## Color del contorno de los objetos examinables.
const PROP_COLOR := UIStyle.LIME
## Intensidad del contorno de los objetos en reposo (en exploración).
const PROP_GLOW := 0.45
## Líneas de la conversación que se llegan a ver antes de que la incursión la corte.
const INCURSION_CUT_AFTER := 2
## Opciones extra de la cama (además de Examinar).
const BED_ACTIONS := [
	{"id": "nap", "label": "Siesta", "icon": "clock", "desc": "Descansar un rato: pasa a la siguiente franja del día."},
	{"id": "sleep", "label": "Dormir", "icon": "moon", "desc": "Dormir hasta mañana por la mañana."},
]

@onready var _backdrop: LocationBackdrop = %Backdrop
@onready var _props_layer: Control = %Props
@onready var _scenario: Control = %Scenario
@onready var _hud: Control = %Hud
@onready var _region_header: RegionHeader = %RegionHeader
@onready var _date_header: DateHeader = %DateHeader
@onready var _hint_bar: HintBar = %HintBar
@onready var _banner: LocationBanner = %Banner
@onready var _conversation: ConversationView = %Conversation
@onready var _interaction: InteractionMenu = %Interaction
@onready var _map: MapOverlay = %MapOverlay
@onready var _combat: CombatView = %Combat
@onready var _empty_hint: Label = %EmptyHint

var mode := Mode.INTRO:
	set(v):
		mode = v
		# De vuelta a explorar: puede tocar una ficha de ayuda (Tutorial).
		if v == Mode.EXPLORE and is_inside_tree():
			_queue_tutorial.call_deferred()
var _sprites: Dictionary = {}     # id -> CharacterSprite
var _tags: Dictionary = {}        # id -> NameTag
var _bubbles: Dictionary = {}     # id -> TalkIndicator (solo personajes)
var _props: Dictionary = {}       # id -> datos del objeto examinable (LocationDB.props)
var _poses: Dictionary = {}       # id -> rect (px del fondo) de los personajes con pose (LocationDB.pose)
var _last_character := ""
var _hint_toast: Toast
var _phone: PhoneOverlay
var _room_tween: Tween
var _tutorial_queued := false
var _tutorial_rest := false   ## acaba de salir una ficha: la siguiente, en otro momento
var _cast_tween: Tween
## Partes de la pantalla por tema (cada una en su archivo de src/screens/mundo/).
var tiempo: WorldTime              ## paso del tiempo, dormir, la mañana y los avisos
var tiendas: WorldShops            ## tiendas y capturador
var grieta: WorldDungeons          ## la grieta de Colinas: mirarla y entrar
var entreno: WorldTraining         ## entrenar en el sitio
var quedadas: WorldOutings         ## quedar para un plan y pedir citas
var incursiones: WorldIncursions   ## combates e incursiones en la calle
var tejos: WorldFlirts             ## tejos por su cuenta y celos al ver ligar


func _ready() -> void:
	tiempo = WorldTime.new(self)
	tiendas = WorldShops.new(self)
	grieta = WorldDungeons.new(self)
	entreno = WorldTraining.new(self)
	quedadas = WorldOutings.new(self)
	incursiones = WorldIncursions.new(self)
	tejos = WorldFlirts.new(self)
	Story.stage = self
	tree_exiting.connect(func() -> void:
		if Story.stage == self:
			Story.stage = null)
	_conversation.closed.connect(func() -> void:
		# Un `Story.fondo(...)` de la escena dura lo que la conversación.
		if _backdrop.location_id != GameState.location_id:
			_backdrop.set_location(GameState.location_id))
	_refresh_hints()
	_phone = PhoneOverlay.new()
	add_child(_phone)
	_phone.closed.connect(func() -> void:
		if mode == Mode.PHONE:
			mode = Mode.EXPLORE
			# Desde el móvil puede cambiar quién está aquí (avisados a la grieta).
			if _cast(GameState.location_id) != _sprites.keys():
				_spawn_cast()
			_set_cast_interactive(true)
			_update_empty_hint())
	_phone.app_unavailable.connect(func(_id: String) -> void:
		Toast.show_in(self, "Todavía no disponible", UIStyle.LIME, 1.6))
	_phone.notice.connect(func(text: String) -> void:
		Toast.show_in(self, text, UIStyle.LIME, 2.6))
	_phone.quit_requested.connect(_quit_to_title)
	# App Mapa: se cierra el móvil (vuelve a explorar) y se abre el mapa.
	_phone.map_requested.connect(func() -> void:
		_phone.close()
		_open_map())
	# App «Mapa nuevo» (de prueba): la mazmorra al aire libre, sin pasar la franja.
	_phone.test_dungeon_requested.connect(func() -> void:
		_phone.close()
		GameState.dungeon_test = "grieta_exterior"
		GameState.expedition = []
		GameState.save_game()
		SceneRouter.go_to(DUNGEON_SCREEN))
	_hint_bar.item_pressed.connect(_on_hint_pressed)
	# Numerito del botón del móvil: personas con mensajes sin leer.
	GameState.inbox_changed.connect(_update_phone_badge)
	_update_phone_badge()
	_interaction.action_chosen.connect(_on_action_chosen)
	_interaction.closed.connect(_on_interaction_closed)
	_map.travel_requested.connect(_travel)
	_map.closed.connect(func() -> void:
		_update_empty_hint()
		if mode == Mode.MAP:
			mode = Mode.EXPLORE
			_set_cast_interactive(true))
	_scenario.resized.connect(_layout_cast)
	_backdrop.resized.connect(_layout_cast)

	_backdrop.set_location(GameState.location_id)
	_region_header.variant = RegionHeader.Variant.SCENARIO
	_region_header.show_location = true
	_date_header.variant = DateHeader.Variant.SCENARIO
	_hud.modulate.a = 0.0
	_empty_hint.visible = false
	_empty_hint.label_settings.font = UIStyle.FONT_LIGHT_ITALIC
	# La introducción es en negro: la habitación aparece al terminar.
	_fade_room(false)
	_spawn_cast()
	if GameState.intro_done:
		# Partida cargada: directamente a la ubicación guardada.
		_enter_explore()
		_banner.play(LocationDB.display_name(GameState.location_id), Idioma.f("Región · %s", GameState.region_name))
		_show_objective(false)
		tiempo.announce_plans()
		tiendas.first_capture_scene()
		_start_tour_stage()
	else:
		_play_intro()


## Recorrido de tutoriales (TutorialTour): lo que arranca la lección al cargar
## (la primera incursión, la segunda...).
func _start_tour_stage() -> void:
	var start := TutorialTour.take_start()
	if not start.begins_with("beat:"):
		return
	var parts := start.split(":")
	mode = Mode.TALK
	_set_cast_interactive(false)
	await get_tree().create_timer(1.6).timeout   # deja ver el cartel de la ubicación
	await incursiones.run_beat(parts[1], parts[2], "")
	GameState.save_game()
	if mode != Mode.EXPLORE:   # la primera incursión no vuelve sola a explorar
		_fade_cast(true, 0.3)
		_show_hud(true)
		mode = Mode.EXPLORE
		_set_cast_interactive(true)
		_update_empty_hint()


func _play_intro() -> void:
	mode = Mode.INTRO
	await get_tree().create_timer(0.8).timeout
	# Los días con guion empiezan con su propia escena; los demás, con la de rutina.
	var guided: Dictionary = ChapterDB.GUIDED_DAYS.get(GameState.day_number(), {})
	var cue: String = guided.cue if GameState.story_step != "" and not guided.is_empty() else "intro"
	await _conversation.play(Story.cue(cue), "", false)
	GameState.intro_done = true
	GameState.save_game()
	_enter_explore()
	_show_objective(true)


## Avisa del objetivo del paso de guion en curso (y, si se pide, de la tecla del mapa).
func _show_objective(with_map_hint: bool) -> void:
	var step := ChapterDB.step(GameState.story_step)
	var y := 170.0
	if not step.is_empty():
		Toast.show_in(self, Idioma.f("Objetivo: %s", step.objective), UIStyle.LIME, 5.0, y)
		y += 70.0
	elif School.pending():
		Toast.show_in(self, Idioma.f("Objetivo: ve a clase (%s)", LocationDB.display_name(School.PLACE)), UIStyle.LIME, 5.0, y)
		y += 70.0
	if with_map_hint:
		_hint_toast = Toast.show_in(self, "Pulsa  [M]  para abrir el mapa", UIStyle.LIME, 5.0, y)


## Personajes de una ubicación. Durante el guion no hay nadie suelto por el mapa:
## los compañeros aparecen en las escenas.
func _cast(location_id: String) -> Array:
	return [] if GameState.story_step != "" else LocationDB.cast(location_id)


func _enter_explore() -> void:
	mode = Mode.EXPLORE
	_fade_room(true, 0.8)
	_fade_cast(true)
	_show_hud(true)
	_update_empty_hint()


# --- HUD ---------------------------------------------------------------------------

## `full` = interfaz de escenario completa; si no, la de conversación
## (solo la región, en versión compacta).
func _show_hud(full: bool) -> void:
	_region_header.variant = RegionHeader.Variant.SCENARIO if full else RegionHeader.Variant.COMPACT
	var t := create_tween().set_parallel(true)
	t.tween_property(_hud, "modulate:a", 1.0, 0.3)
	t.tween_property(_date_header, "modulate:a", 1.0 if full else 0.0, 0.3)
	t.tween_property(_hint_bar, "modulate:a", 1.0 if full else 0.0, 0.3)


## En una mazmorra se añade «Entrar» (tecla E).
func _refresh_hints() -> void:
	var items := [
		{"id": "menu", "key": "Esc", "label": "Título"},
		{"id": "phone", "key": "T", "label": "Móvil"},
		{"id": "map", "key": "M", "label": "Mapa"},
		{"id": "wait", "key": "P", "label": "Esperar"},
	]
	if grieta.has_rift():
		items.append({"id": "rift", "key": "G", "label": "La grieta"})
	var activity := Training.available_at(GameState.location_id)
	if activity != "":
		items.append({"id": "train", "key": "F", "label": TrainingDB.activity(activity).name})
	if tiendas.shop_here() != "":
		items.append({"id": "shop", "key": "C", "label": "Wez y Delta" if tiendas.shop_here() == Merchants.SHOP else "Comprar"})
	if tiendas.can_repair_here():
		items.append({"id": "repair", "key": "R", "label": "Reparar capturador"})
	if TutorialTour.has_next():
		items.append({"id": "tour", "key": "N", "label": "Siguiente lección"})
	_hint_bar.set_items(items)


func _update_phone_badge() -> void:
	_hint_bar.set_badge("phone", GameState.unread_contacts())


# --- Atajos de la barra de teclas ----------------------------------------------------


func _on_hint_pressed(id: String) -> void:
	if mode != Mode.EXPLORE:
		return
	match id:
		"rift":
			grieta.look_at_rift()
		"train":
			entreno.run_training(Training.available_at(GameState.location_id))
		"shop":
			tiendas.open_shop()
		"repair":
			tiendas.repair_capturer()
		"map":
			_open_map()
		"phone":
			_open_phone()
		"wait":
			tiempo.wait()
		"menu":
			SceneRouter.go_to(TITLE_SCREEN)
		"tour":
			_next_lesson()


## Recorrido de tutoriales: salta a la siguiente lección (TutorialTour).
func _next_lesson() -> void:
	if not TutorialTour.has_next():
		return
	mode = Mode.MENU
	var ok: bool = await ConfirmPopup.ask(self, "Siguiente lección", Idioma.f("Saltas a «%s».", TutorialTour.next_name()),
			"Saltar", "Seguir aquí", UIStyle.LIME)
	if not ok:
		mode = Mode.EXPLORE
		return
	TutorialTour.go_next()


## Ficha de ayuda pendiente al volver a explorar (Tutorial.world_next). Sale una
## cada vez: la siguiente, la próxima vez que se vuelva a explorar.
func _queue_tutorial() -> void:
	if _tutorial_rest:
		_tutorial_rest = false
		return
	if _tutorial_queued:
		return
	_tutorial_queued = true
	await get_tree().create_timer(0.9).timeout
	_tutorial_queued = false
	if mode != Mode.EXPLORE or Tutorial.showing or SceneRouter.is_busy() or _conversation.is_active():
		return
	var strangers := _sprites.keys().any(func(k: String) -> bool:
		return not _props.has(k) and not CharacterDB.is_extra(k) and not Acquaintance.is_friend(k))
	var id := Tutorial.world_next({"strangers": strangers, "rift": grieta.has_rift()})
	if id == "":
		return
	mode = Mode.MENU   # que no responda nada debajo
	_set_cast_interactive(false)
	await Tutorial.show(self, id)
	if mode == Mode.MENU:
		_tutorial_rest = true
		mode = Mode.EXPLORE
		_set_cast_interactive(true)


## Ajustes del móvil → «Salir al menú principal»: pregunta, guarda y vuelve al título.
func _quit_to_title() -> void:
	_phone.close()
	mode = Mode.MENU   # que Esc no salga sin preguntar mientras está la ventana
	var ok: bool = await ConfirmPopup.ask(self, "Salir al menú principal", "Se guarda la partida y vuelves al menú de inicio.",
			"Salir", "Cancelar", UIStyle.LIME)
	if not ok:
		mode = Mode.EXPLORE
		return
	GameState.save_game()
	SceneRouter.go_to(TITLE_SCREEN)


# --- Entrada -----------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	match mode:
		Mode.EXPLORE:
			if event.is_action_pressed("open_map"):
				_open_map()
			elif event.is_action_pressed("open_phone"):
				_open_phone()
			elif event.is_action_pressed("ui_cancel"):
				SceneRouter.go_to(TITLE_SCREEN)
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode == KEY_P:
				tiempo.wait()
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode == KEY_N and TutorialTour.has_next():
				_next_lesson()
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode == KEY_G and grieta.has_rift():
				grieta.look_at_rift()
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode == KEY_F and Training.available_at(GameState.location_id) != "":
				entreno.run_training(Training.available_at(GameState.location_id))
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode == KEY_C and tiendas.shop_here() != "":
				tiendas.open_shop()
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode == KEY_R and tiendas.can_repair_here():
				tiendas.repair_capturer()
			elif (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")) \
					and get_viewport().gui_get_focus_owner() == null:
				_focus_character(_first_character())
			else:
				return
			get_viewport().set_input_as_handled()
		Mode.MAP:
			if event.is_action_pressed("open_map") or event.is_action_pressed("ui_cancel"):
				_map.close()
				get_viewport().set_input_as_handled()


# --- Móvil ----------------------------------------------------------------------------

## Solo desde la exploración: nunca en combate, conversación ni viaje.
func _open_phone() -> void:
	if mode != Mode.EXPLORE:
		return
	if Tutorial.pending("movil"):
		mode = Mode.MENU
		await Tutorial.show(self, "movil")
	mode = Mode.PHONE
	if is_instance_valid(_hint_toast):
		_hint_toast.queue_free()
	_set_cast_interactive(false)
	_empty_hint.visible = false
	_phone.open()


# --- Mapa y viajes -------------------------------------------------------------------

func _open_map() -> void:
	if Tutorial.pending("mapa"):
		mode = Mode.MENU
		_set_cast_interactive(false)
		await Tutorial.show(self, "mapa")
	mode = Mode.MAP
	if is_instance_valid(_hint_toast):
		_hint_toast.queue_free()
	_set_cast_interactive(false)
	_empty_hint.visible = false
	_map.open(GameState.location_id)


func _travel(location_id: String) -> void:
	var step := ChapterDB.step(GameState.story_step)
	if not step.is_empty() and location_id != step.target:
		# El mapa sigue abierto: solo se avisa de adónde hay que ir.
		Toast.show_in(self, Idioma.f("Ahora no. Objetivo: %s", step.objective), UIStyle.LIME, 2.6)
		return
	mode = Mode.TRAVEL
	await _map.close()
	await SceneRouter.fade_out(0.35)
	GameState.set_location(location_id)
	_backdrop.set_location(location_id)
	_refresh_hints()
	_empty_hint.visible = false
	_spawn_cast()
	await get_tree().process_frame
	await SceneRouter.fade_in(0.35)
	_banner.play(LocationDB.display_name(location_id), Idioma.f("Región · %s", GameState.region_name))
	GameState.record("visit", CharacterDB.PROTAGONIST, location_id, {}, Social.present())
	if not step.is_empty():
		await _play_story_step()
		return
	var plan_id := ChapterDB.plan_at(location_id)
	if plan_id != "":
		await _play_plan(plan_id)
		return
	# Entre semana por la mañana, en el instituto: clase (School).
	if School.class_at(location_id):
		await _play_class()
		return
	# Sucesos al llegar (las incursiones en la calle): no en sitios seguros ni en casa.
	if location_id != LocationDB.HOME and not LocationDB.get_location(location_id).get("safe", false) \
			and not LocationDB.is_dungeon(location_id):
		var beat := StoryBeats.check("arrive", "", _cast(location_id))
		if beat != "":
			await incursiones.run_beat(beat, StoryBeats.companion(ChapterDB.BEATS[beat], _cast(location_id)), "")
			return
	# Gente del grupo que ha quedado aquí sin Ren: le saludan (y le presentan a los extras).
	if await quedadas.meet_outing(location_id):
		return
	GameState.save_game()
	mode = Mode.EXPLORE
	_update_empty_hint()
	await tejos.ambient()   # alguien de los presentes puede tirar los tejos


# --- Guion (capítulo 1) ---------------------------------------------------------------

## Escenas del paso de guion en curso; después pasa al siguiente y avisa del objetivo.
func _play_story_step() -> void:
	var step := ChapterDB.step(GameState.story_step)
	mode = Mode.TALK
	_set_cast_interactive(false)
	await get_tree().create_timer(1.4).timeout   # deja ver el cartel de la ubicación
	_show_hud(false)
	for scene: Dictionary in step.scenes:
		if scene.get("black", false):
			await _black_scene(Story.cue(scene.cue))
		else:
			await _conversation.play(Story.cue(scene.cue), scene.get("npc", ""))
	GameState.story_step = step.next
	if step.get("advance_time", false):
		tiempo.pass_time()
	if step.get("end_day", false):
		await tiempo.go_to_next_morning()
	else:
		GameState.save_game()
		_show_hud(true)
		mode = Mode.EXPLORE
		_set_cast_interactive(true)
		_update_empty_hint()
		_show_objective(false)


## Plan propuesto (ChapterDB.PLANS): sus escenas, como un paso del guion, y
## después juego libre en el mismo sitio.
func _play_plan(plan_id: String) -> void:
	var plan := ChapterDB.plan(plan_id)
	mode = Mode.TALK
	_set_cast_interactive(false)
	_empty_hint.visible = false
	await get_tree().create_timer(1.4).timeout   # deja ver el cartel de la ubicación
	_show_hud(false)
	# Quien Ren no conoce no cuenta como presente (p. ej. Akane en la reunión); quien
	# viene de la mano de otro (Yuna con Kenji) sí, si se le deja venir (Tagalong).
	GameState.scene_cast = plan.get("cast", []).filter(func(c: String) -> bool:
		return Acquaintance.is_friend(c) or (Tagalong.brought_by(c) != "" and Acquaintance.is_known(c)))
	Invites.current_plan = plan_id   # para Story.activity() / other_guests() en las quedadas
	var joined := await _bring_tagalongs(plan.get("there_anyway", []))
	for scene: Dictionary in plan.scenes:
		if scene.get("black", false):
			await _black_scene(Story.cue(scene.cue))
		else:
			await _conversation.play(Story.cue(scene.cue), scene.get("npc", ""))
	# En un plan de los de siempre (no los que cambian la historia), alguno puede
	# tirar los tejos (a Ren o a otro) delante de los demás.
	if not plan.has("sets_phase") and not Flirting.now().is_empty():
		await tejos.play_current()
	# Acaba de entrar en el grupo y Ren no tiene su número: se lo pide.
	for id: String in joined:
		if not Acquaintance.is_friend(id):
			var cue := id + "_pide_numero"
			await _conversation.play(Story.cue(cue if Story.has_cue(cue) else "conocido_pide_numero"), id)
			Acquaintance.befriend(id)
			Toast.show_in(self, Idioma.f("%s ya está en tus contactos", CharacterDB.display_name(id)), UIStyle.LIME, 3.0, 170.0)
	var cast: Array = GameState.scene_cast
	GameState.scene_cast = []
	GameState.scene_absent = []
	if School.is_class_plan(plan) and School.pending():
		School.attend()   # un plan en el instituto por la mañana es la clase del día
	GameState.set_flag(ChapterDB.PLAN_DONE + plan_id)
	GameState.set_flag(ChapterDB.PLAN_DAY + plan_id, GameState.day_number())
	GameState.record("plan", CharacterDB.PROTAGONIST, plan_id, {}, cast)
	# A solas con alguien al acabar el plan: puede saltar un suceso (la incursión).
	if cast.size() == 1:
		var beat := StoryBeats.check("plan_end", cast[0], cast)
		if beat != "":
			await incursiones.run_beat(beat, cast[0], "")
	if plan.has("sets_phase"):
		GameState.set_phase(plan.sets_phase)
		_backdrop.set_location(GameState.location_id)   # la ubicación puede cambiar con la fase
		_refresh_hints()
	if plan.get("advance_time", false) and GameState.slot_id() != "noche":
		tiempo.pass_time()
	_spawn_cast()
	GameState.save_game()
	_show_hud(true)
	mode = Mode.EXPLORE
	_set_cast_interactive(true)
	_update_empty_hint()
	tiempo.announce_plans()


## Clase de entre semana (School): la escena de la profesora (momento «clase»),
## el resto de la mañana sobre negro y pasa la franja.
func _play_class() -> void:
	mode = Mode.TALK
	_set_cast_interactive(false)
	_empty_hint.visible = false
	await get_tree().create_timer(1.4).timeout   # deja ver el cartel de la ubicación
	_show_hud(false)
	_fade_cast(false, 0.25)
	GameState.scene_cast = School.present()
	await _conversation.play(Story.pick("profesora", "clase"), "profesora")
	await _black_scene(Story.cue("profesora_clase_fin"))
	GameState.scene_cast = []
	School.attend()
	tiempo.pass_time()
	_spawn_cast()
	GameState.save_game()
	_fade_cast(true, 0.3)
	_show_hud(true)
	mode = Mode.EXPLORE
	_set_cast_interactive(true)
	_update_empty_hint()
	tiempo.announce_plans()


## Antes de un plan: quien aún no es del grupo viene si le trae alguien que está
## (pregunta: `<quien>_trae_<id>`) y nadie dice que no; si no, se queda fuera de la
## escena (GameState.scene_absent). Devuelve quién acaba de entrar en el grupo.
## `anyway` = quien está en el plan por su cuenta (no hay que preguntar). Si quien
## la trae no está en el plan, es un plan suyo: está.
func _bring_tagalongs(anyway: Array) -> Array:
	var joined := []
	GameState.scene_absent = []
	for id: String in Tagalong.pending(GameState.scene_cast):
		var bringer := Tagalong.brought_by(id)
		if id in anyway or not bringer in GameState.scene_cast:
			continue
		GameState.scene_cast.erase(id)   # aún no está: le están preguntando
		Tagalong.current = id
		Tagalong.objector = Tagalong.objector_among(id, GameState.scene_cast)
		GameState.set_flag(Tagalong.REFUSED_FLAG, false)
		var cue := "%s_trae_%s" % [bringer, id]
		await _conversation.play(Story.cue(cue if Story.has_cue(cue) else "generico_trae"), bringer)
		var comes: bool = not GameState.get_flag(Tagalong.REFUSED_FLAG)
		GameState.set_flag(Tagalong.REFUSED_FLAG, false)
		Tagalong.current = ""
		if comes:
			GameState.scene_cast.append(id)
			if Tagalong.accept(id):
				joined.append(id)
		else:
			GameState.scene_absent.append(id)
			Tagalong.refuse(id)
	return joined


## Fundido a negro, narración sobre negro y vuelta a la escena.
func _black_scene(entry: Dictionary) -> void:
	await SceneRouter.fade_out(0.5)
	_fade_room(false)
	await SceneRouter.fade_in(0.2)
	await _conversation.play(entry, "", false)
	await SceneRouter.fade_out(0.4)
	_fade_room(true)
	await SceneRouter.fade_in(0.5)


## Muestra u oculta la ubicación entera (fondo, objetos y personajes).
## Sin `duration`, de golpe. Cancela cualquier fundido anterior de la ubicación.
func _fade_room(on: bool, duration: float = 0.0) -> void:
	_room_tween = _fade(_backdrop, _room_tween, on, duration)


## Muestra u oculta solo a los personajes del escenario (los objetos se quedan).
func _fade_cast(on: bool, duration: float = 0.0) -> void:
	_cast_tween = _fade(_scenario, _cast_tween, on, duration)


func _fade(node: CanvasItem, previous: Tween, on: bool, duration: float) -> Tween:
	if previous and previous.is_valid():
		previous.kill()
	var alpha := 1.0 if on else 0.0
	if duration <= 0.0:
		node.modulate.a = alpha
		return null
	var t := create_tween()
	t.tween_property(node, "modulate:a", alpha, duration)
	return t


# --- Avisos ---------------------------------------------------------------------------


func _update_empty_hint() -> void:
	var id := GameState.location_id
	_empty_hint.text = "No hay nadie a estas horas."
	if Merchants.here_now():
		_empty_hint.text = "Al fondo hay dos tíos con una lona llena de trastos."
	_empty_hint.visible = id != LocationDB.HOME and not LocationDB.is_dungeon(id) and _cast(id).is_empty() and GameState.story_step == ""


# --- Escenario: personajes -------------------------------------------------------------

## Crea objetos y personajes de la ubicación actual. No cambia su visibilidad:
## eso lo deciden `_fade_room` / `_fade_cast`.
func _spawn_cast() -> void:
	for child in _props_layer.get_children() + _scenario.get_children():
		child.queue_free()
	_sprites.clear()
	_tags.clear()
	_bubbles.clear()
	_props.clear()
	_poses.clear()

	for prop: Dictionary in LocationDB.props(GameState.location_id):
		_spawn_prop(prop)

	for id: String in _cast(GameState.location_id):
		var data := CharacterDB.get_character(id)
		var sprite := CharacterSprite.new()
		sprite.name = id.capitalize()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.glow_color = data.color
		sprite.glow_active = 1.0
		var pose := LocationDB.pose(GameState.location_id, id)
		if pose.is_empty():
			# Sin pose para este lugar: su retrato de pie, con el brillo siempre visible.
			sprite.texture = CharacterDB.portrait(id)
			sprite.glow_idle = 0.85
		else:
			# Integrado en el fondo, en su sitio: solo resalta al pasar por encima.
			sprite.texture = pose.texture
			sprite.stretch = true
			sprite.glow_idle = 0.0
			sprite.outline_screen_px = 2.0
			sprite.glow_screen_px = 8.0
			_poses[id] = pose.rect
		# A los extras no se les habla: están, pero sin menú ni burbuja.
		var extra := CharacterDB.is_extra(id)
		sprite.interactive = not extra
		if extra:
			sprite.glow_idle = 0.0   # sin brillo: no se pueden elegir
		if not extra:
			sprite.activated.connect(_on_character_activated.bind(id))
		sprite.focus_entered.connect(_set_tag_visible.bind(id, true))
		sprite.focus_exited.connect(_set_tag_visible.bind(id, false))
		_scenario.add_child(sprite)
		_sprites[id] = sprite

		var bubble := TalkIndicator.new()
		bubble.color = data.color
		bubble.visible = not extra
		_scenario.add_child(bubble)
		_bubbles[id] = bubble

		var tag := NameTag.new()
		tag.text = data.name
		tag.color = data.color
		tag.visible = false
		_scenario.add_child(tag)
		_tags[id] = tag

	_layout_cast()


## Objeto examinable encajado sobre el fondo, con contorno y menú al seleccionarlo.
func _spawn_prop(prop: Dictionary) -> void:
	var id: String = prop.id
	var sprite := CharacterSprite.new()
	sprite.name = id.capitalize()
	sprite.texture = load(prop.texture)
	sprite.stretch = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.glow_color = PROP_COLOR
	sprite.outline_screen_px = 2.0
	sprite.glow_screen_px = 8.0
	sprite.glow_idle = PROP_GLOW
	sprite.glow_active = 1.0
	sprite.interactive = true
	sprite.activated.connect(_on_prop_activated.bind(id))
	sprite.focus_entered.connect(_set_tag_visible.bind(id, true))
	sprite.focus_exited.connect(_set_tag_visible.bind(id, false))
	_props_layer.add_child(sprite)
	_sprites[id] = sprite
	_props[id] = prop

	var tag := NameTag.new()
	tag.text = prop.name
	tag.color = PROP_COLOR
	tag.visible = false
	_props_layer.add_child(tag)
	_tags[id] = tag


func _layout_cast() -> void:
	var area := _scenario.size
	# Objetos: misma transformación que la imagen de fondo.
	for id: String in _props:
		var r: Rect2 = _props[id].rect
		var sprite: CharacterSprite = _sprites[id]
		sprite.position = _backdrop.image_to_local(r.position)
		sprite.size = r.size * _backdrop.cover_scale()
		var tag: NameTag = _tags[id]
		var top := sprite.position + sprite.head_point()
		tag.position = Vector2(clampf(top.x - tag.size.x * 0.5, 20, area.x - tag.size.x - 20),
				clampf(top.y - tag.size.y - 10, 130, area.y - tag.size.y - 20))
	# Personajes con pose: en su sitio del fondo, como los objetos.
	for id: String in _poses:
		var r: Rect2 = _poses[id]
		var sprite: CharacterSprite = _sprites[id]
		sprite.position = _backdrop.image_to_local(r.position)
		sprite.size = r.size * _backdrop.cover_scale()
		_place_marks(id, sprite.position + sprite.head_point())
	# El resto, repartidos a lo ancho: uno en el centro, dos a tercios, tres a cuartos...
	var ids := _sprites.keys().filter(func(k: String) -> bool: return not _props.has(k) and not _poses.has(k))
	for i in ids.size():
		var id: String = ids[i]
		var scene_data: Dictionary = CharacterDB.get_character(id).scene
		var x := (i + 1.0) / (ids.size() + 1.0)
		var sprite: CharacterSprite = _sprites[id]
		var h: float = scene_data.height * area.y / 1080.0
		var w := h * 0.75
		sprite.size = Vector2(w, h)
		sprite.position = Vector2(area.x * x - w * 0.5, area.y - h)
		_place_marks(id, sprite.position + sprite.head_point())


## Burbuja de «hablar» y nombre de un personaje sobre su cabeza.
func _place_marks(id: String, head: Vector2) -> void:
	var bubble: TalkIndicator = _bubbles[id]
	bubble.position = head + Vector2(-bubble.size.x * 0.5 + 8, -bubble.size.y + 4)
	var tag: NameTag = _tags[id]
	tag.position = head + Vector2(-bubble.size.x * 0.5 - tag.size.x - 4, -tag.size.y - 6)


## Los personajes solo responden en modo exploración (evita que roben el foco
## al menú, al mapa o a la conversación). Los objetos siguen a la vista, pero
## sin su contorno mientras no se pueden examinar.
func _set_cast_interactive(on: bool) -> void:
	for id: String in _sprites:
		var sprite: CharacterSprite = _sprites[id]
		sprite.interactive = on and not CharacterDB.is_extra(id)
		if _props.has(id):
			sprite.glow_idle = PROP_GLOW if on else 0.0


func _first_character() -> String:
	for id: String in _sprites:
		if not CharacterDB.is_extra(id):
			return id
	return ""


func _focus_character(id: String) -> void:
	if _sprites.has(id):
		(_sprites[id] as Control).grab_focus()


func _set_tag_visible(id: String, on: bool) -> void:
	if _tags.has(id):
		_tags[id].visible = on
	if _bubbles.has(id):
		_bubbles[id].highlighted = on


func _on_prop_activated(id: String) -> void:
	if mode != Mode.EXPLORE:
		return
	mode = Mode.MENU
	_last_character = id
	_set_cast_interactive(false)
	var sprite: CharacterSprite = _sprites[id]
	var img := sprite.image_rect()
	var actions: Array = InteractionMenu.OBJECT_ACTIONS.duplicate()
	if id == "cama":
		actions.append_array(BED_ACTIONS)
	_interaction.open(id, Rect2(sprite.position + img.position, img.size), _props[id].name, PROP_COLOR, actions)


func _on_character_activated(id: String) -> void:
	if mode != Mode.EXPLORE:
		return
	mode = Mode.MENU
	_last_character = id
	_set_cast_interactive(false)
	var sprite: CharacterSprite = _sprites[id]
	var img := sprite.image_rect()
	var actions: Array = InteractionMenu.ACTIONS
	if not Acquaintance.is_friend(id):
		actions = Acquaintance.menu_actions(id)   # saludar / charla corta / pedir el número
	elif CharacterDB.get_character(id).get("talk_only", false):
		actions = actions.filter(func(a: Dictionary) -> bool: return a.id in ["talk", "plan"])
	# Entrenar juntos: si en este sitio hay actividad ahora y es del grupo.
	var activity := Training.available_at(GameState.location_id)
	if activity != "" and Training.can_partner(id) and not CharacterDB.get_character(id).get("talk_only", false):
		actions = actions + [{"id": "entrenar", "label": "Entrenar juntos", "icon": "run",
				"desc": "%s (%s)." % [TrainingDB.activity(activity).name, TrainingDB.STAT_NAMES[TrainingDB.activity(activity).stat]]}]
	if Capture.can_repair(id):
		actions = actions + [{"id": "reparar", "label": "Arreglar capturador", "icon": "sparkle",
				"desc": Idioma.f("Que lo lleve a reparar: ¥ %s, listo mañana.", UIStyle.format_money(Capture.REPAIR_FRIEND))}]
	_interaction.open(id, Rect2(sprite.position + img.position, img.size), "", Color(0, 0, 0, 0), actions)


func _on_interaction_closed() -> void:
	if mode == Mode.MENU:
		mode = Mode.EXPLORE
		_set_cast_interactive(true)
		_focus_character(_last_character)


func _on_action_chosen(id: String, action: String) -> void:
	if action in ["nap", "sleep"]:
		await tiempo.use_bed(id, action)
		return
	if action == "date":
		quedadas.open_date_places(id)
		return
	if action == "plan":
		quedadas.open_plan_activities(id)
		return
	if action == "entrenar":
		await entreno.run_training(Training.available_at(GameState.location_id), id)
		return
	if action == "reparar":
		await tiendas.ask_repair(id)
		return
	if action.begins_with(InteractionMenu.PLAN_PREFIX):
		quedadas.open_plan_slots(id, action.trim_prefix(InteractionMenu.PLAN_PREFIX))
		return
	if action.begins_with(InteractionMenu.PLAN_WHEN_PREFIX):
		var parts := action.trim_prefix(InteractionMenu.PLAN_WHEN_PREFIX).split("|")
		await quedadas.run_ren_invite(id, parts[0], int(parts[1]), parts[2])
		return
	if action.begins_with(InteractionMenu.DATE_PREFIX):
		await quedadas.run_date(id, action.trim_prefix(InteractionMenu.DATE_PREFIX))
		return
	mode = Mode.TALK
	get_viewport().gui_release_focus()
	_fade_cast(false, 0.25)
	_show_hud(false)
	if action == "examine":
		GameState.record("examine", CharacterDB.PROTAGONIST, id)
		await _conversation.play(Story.cue("examinar_" + id), "")
	elif not Acquaintance.is_friend(id) and (action == "befriend" or Acquaintance.short_talk(id)):
		await _talk_to_acquaintance(id, action)
	elif action == "talk" and StoryBeats.check("talk", id, _cast(GameState.location_id)) != "":
		Social.begin_interaction(id, action, true)
		await incursiones.run_beat(StoryBeats.check("talk", id, _cast(GameState.location_id)), id, action)
	else:
		var result := Social.begin_interaction(id, action)
		if result != Social.OK:
			# Se ha hartado o no tiene el día: corta antes de empezar.
			await _conversation.play(Story.pick(id, Story.moment_for(action, result)), id)
		else:
			var entry := Story.pick(id, Story.moment_for(action))
			if action == "flirt" and Jealousy.partner_watching(id):
				entry = tejos.flirt_in_front_cue(id)   # con su pareja delante
			if action == "talk":
				# Si le dejaste plantado y no contestaste a su mensaje, te lo dice ahora.
				var reproach := Invites.reproach_cue(id, entry.get("cue", ""))
				if not reproach.is_empty():
					entry = reproach
			await _conversation.play(entry, id, true, action == "flirt")
			if action == "flirt":
				# Lo ven las parejas (la suya y la de Ren): cada una reacciona a su manera.
				await tejos.play_jealousy(Jealousy.on_flirt(id))
				await _conversation.close()
		if action == "fight" and result == Social.OK:
			var won := await incursiones.run_combat(id)
			await _conversation.play(Story.pick(id, "luchar_fin", {"resultado": "gana" if won else "pierde"}), id)
	GameState.save_game()
	_fade_cast(true, 0.3)
	_show_hud(true)
	mode = Mode.EXPLORE
	_set_cast_interactive(true)
	await tejos.ambient()   # alguien de los presentes puede tirar los tejos
	_focus_character(id)


## Charla con alguien que aún no es amigo de Ren (Acquaintance): presentarse, una
## charla corta o pedirle el número (que puede negarle). Sin cue escrito, una
## línea genérica.
func _talk_to_acquaintance(id: String, action: String) -> void:
	var was := Acquaintance.state(id)
	var answer := ""
	if action == "befriend" and was == Acquaintance.INTRODUCED:
		answer = Acquaintance.ask_number(id)
	var cue := Acquaintance.cue_for(id, action, answer if answer != "" else "si")
	if Story.has_cue(cue):
		await _conversation.play(Story.cue(cue), id)
	else:
		await _conversation.play(Story.cue("conocido_" + cue.trim_prefix(id + "_")), id)
	if was == Acquaintance.STRANGER:
		Acquaintance.introduce(id)
	elif answer == "si":
		Acquaintance.befriend(id)
		Toast.show_in(self, Idioma.f("%s ya está en tus contactos", CharacterDB.display_name(id)), UIStyle.LIME, 3.0, 170.0)
	_spawn_cast()   # su nombre en la etiqueta


# --- Comandos de escena (Story.fondo/entra/sale/efecto, desde los .dialogue) -----------------

func scene_background(location_id: String) -> void:
	var id := location_id if location_id != "" else GameState.location_id
	if id == _backdrop.location_id:
		return
	await SceneRouter.fade_out(0.25)
	_fade_cast(id == GameState.location_id)
	_backdrop.set_location(id)
	await SceneRouter.fade_in(0.25)


func scene_enter(id: String) -> void:
	await _conversation.stage_enter(id)


func scene_leave(id: String) -> void:
	await _conversation.stage_leave(id)


func scene_effect(effect: String) -> void:
	match effect:
		"temblor":
			await _quake()
		"destello":
			var flash := ColorRect.new()
			flash.color = Color(1, 1, 1, 0)
			flash.set_anchors_preset(Control.PRESET_FULL_RECT)
			flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(flash)
			var t := create_tween()
			t.tween_property(flash, "color:a", 0.85, 0.06)
			t.tween_property(flash, "color:a", 0.0, 0.45)
			await t.finished
			flash.queue_free()
		# Solo el escenario: la cortina de SceneRouter taparía el cuadro de
		# diálogo (y bloquearía los clics) y la escena se quedaría en negro.
		"negro":
			_fade_room(false, 0.6)
			await get_tree().create_timer(0.6).timeout
		"vuelve":
			_fade_room(true, 0.6)
			await get_tree().create_timer(0.6).timeout
		_:
			push_warning("Story.efecto: efecto desconocido «%s» (ver Story.SCENE_EFFECTS)" % effect)


## Temblor de cámara: sacudida fuerte con destello, réplica y una más pequeña.
func _quake() -> void:
	var flash := ColorRect.new()
	flash.color = Color(UIStyle.VIOLET, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)

	# Zoom ligero para que la sacudida no deje ver los bordes de la pantalla.
	pivot_offset = size * 0.5
	create_tween().tween_property(self, "scale", Vector2(1.05, 1.05), 0.06)
	var ft := create_tween()
	ft.tween_property(flash, "color:a", 0.55, 0.06)
	ft.tween_property(flash, "color:a", 0.0, 0.5)
	await _shake_screen(38.0, 0.9)
	await get_tree().create_timer(0.25).timeout
	ft = create_tween()
	ft.tween_property(flash, "color:a", 0.25, 0.05)
	ft.tween_property(flash, "color:a", 0.0, 0.35)
	await _shake_screen(18.0, 0.55)
	await create_tween().tween_property(self, "scale", Vector2.ONE, 0.2).finished
	flash.queue_free()


func _shake_screen(strength: float, duration: float) -> void:
	if not Ajustes.activo("temblor"):
		return
	var origin := position
	var steps := int(duration / 0.03)
	var t := create_tween()
	for i in steps:
		var k := 1.0 - float(i) / steps
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k
		t.tween_property(self, "position", origin + off, 0.03)
	t.tween_property(self, "position", origin, 0.04)
	await t.finished
