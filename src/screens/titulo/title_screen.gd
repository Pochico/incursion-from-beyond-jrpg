extends Control
## Menú de inicio.

const WORLD_SCREEN := "res://src/screens/mundo/world_screen.tscn"
const TEXTURE_STUDIO := "res://src/tools/texture_studio/texture_studio.tscn"
const DUNGEON_EDITOR := "res://src/tools/editor_mazmorras/editor_mazmorras.tscn"
## Partidas de prueba (para probar un punto de la historia sin jugar hasta él):
## un botón por cada .json, con su campo «titulo». Al pulsarlo se elige ranura,
## se copia en ella y se carga.
##
## Ranuras de guardado (GameState.SLOTS, SlotPicker): «Nueva partida» pide en cuál
## (y confirma si ya tiene una), «Continuar» carga la guardada más recientemente
## y «Cargar partida» deja elegir.
const TEST_SAVES_DIR := "res://src/data/contenido/partidas_prueba/"

@onready var _logo: Control = %Logo
@onready var _menu: VBoxContainer = %Menu
@onready var _info: InfoBar = %Info
@onready var _version: Label = %Version
@onready var _new_game: SlantButton = %NewGame
@onready var _continue: SlantButton = %Continue
@onready var _load: SlantButton = %Load
@onready var _tutorial: SlantButton = %Tutorial
@onready var _options: SlantButton = %Options
@onready var _quit: SlantButton = %Quit


func _ready() -> void:
	_version.text = "v%s" % App.version()
	_continue.disabled = not GameState.any_save()
	_load.disabled = _continue.disabled
	if not _continue.disabled:
		_continue.description = Idioma.f("Retoma la última partida guardada: %s.", SlotPicker.describe(GameState.latest_slot()))

	for button: SlantButton in _buttons():
		button.focus_entered.connect(_on_button_focused.bind(button))

	_new_game.pressed.connect(_on_new_game)
	_continue.pressed.connect(_on_continue)
	_load.pressed.connect(_on_load)
	_tutorial.pressed.connect(_on_tutorial)
	_options.pressed.connect(_on_options)
	_quit.pressed.connect(_on_quit)
	# En el navegador no se puede cerrar el juego: sin «Salir».
	_quit.visible = not OS.has_feature("web")

	_add_tools_button()
	_add_test_saves()
	_play_intro()


## Acceso a herramientas internas: solo al ejecutar desde el editor de Godot
## (las herramientas guardan archivos dentro del proyecto).
func _add_tools_button() -> void:
	if not OS.has_feature("editor"):
		return
	var right := 48.0
	for tool: Array in [["Estudio de texturas", "sparkle", TEXTURE_STUDIO], ["Editor de mazmorras", "menu", DUNGEON_EDITOR]]:
		# El editor de mazmorras vive en su rama: solo si se trajo (tools/herramientas/traer.sh).
		if not ResourceLoader.exists(tool[2]):
			continue
		var b := PillButton.new()
		b.label = tool[0]
		b.icon_name = tool[1]
		b.font_size = 22
		b.pressed.connect(func() -> void:
			SceneRouter.tool_context = {}
			SceneRouter.go_to(tool[2]))
		add_child(b)
		# Arriba a la derecha (anclados al borde derecho), uno junto a otro.
		var w := b.get_combined_minimum_size().x
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.offset_right = -right
		b.offset_left = -right - w
		b.offset_top = 40.0
		b.offset_bottom = 90.0
		right += w + 16.0


func _add_test_saves() -> void:
	if not App.pruebas():
		return
	var bottom := 130.0
	for file in DirAccess.get_files_at(TEST_SAVES_DIR):
		if file.get_extension() != "json":
			continue
		var path := TEST_SAVES_DIR + file
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			continue
		var b := PillButton.new()
		b.label = Idioma.t("Prueba: ") + String(data.get("titulo", file.get_basename()))
		b.icon_name = "play"
		b.font_size = 20
		b.pressed.connect(_load_test_save.bind(path))
		add_child(b)
		# Abajo a la derecha, una encima de otra.
		var w := b.get_combined_minimum_size().x
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_right = -48.0
		b.offset_left = -48.0 - w
		b.offset_bottom = -bottom
		b.offset_top = -bottom - 48.0
		bottom += 60.0


func _load_test_save(path: String) -> void:
	var slot := await _pick_slot_to_write("Partida de prueba: ¿en qué ranura?")
	if slot == 0:
		return
	var f := FileAccess.open(GameState.save_path(slot), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(FileAccess.get_file_as_string(path))
	f.close()
	if GameState.load_game(slot):
		SceneRouter.go_to(WORLD_SCREEN)


## «Tutorial»: el recorrido de lecciones (TutorialTour) desde cero, en la ranura que elijas.
func _on_tutorial() -> void:
	var slot := await _pick_slot_to_write("Tutorial: ¿en qué ranura?")
	if slot == 0:
		return
	GameState.save_slot = slot
	GameState.new_game()
	Tutorial.reset()
	TutorialTour.setup(0)
	GameState.save_game()
	if GameState.load_game(slot):
		SceneRouter.go_to(WORLD_SCREEN)


## Ranura donde escribir una partida (0 si se cancela). Si ya tiene una, pregunta.
func _pick_slot_to_write(title_text: String) -> int:
	var slot: int = await SlotPicker.ask(self, title_text, false)
	if slot == 0 or not GameState.has_save(slot):
		return slot
	var ok: bool = await ConfirmPopup.ask(self, Idioma.f("¿Sobrescribir la ranura %d?", slot),
			Idioma.f("Ya hay una partida: %s. Se perderá.", SlotPicker.describe(slot)), "Sobrescribir", "Volver")
	return slot if ok else 0


func _buttons() -> Array[SlantButton]:
	var result: Array[SlantButton] = []
	for child in _menu.get_children():
		if child is SlantButton:
			result.append(child)
	return result


func _play_intro() -> void:
	_logo.modulate.a = 0.0
	_info.modulate.a = 0.0
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, "modulate:a", 1.0, 0.6)
	var buttons := _buttons()
	for i in buttons.size():
		buttons[i].reveal = 0.0
		tween.tween_property(buttons[i], "reveal", 1.0, 0.4).set_delay(0.25 + i * 0.07)
	tween.tween_property(_info, "modulate:a", 1.0, 0.4).set_delay(0.6)
	_new_game.grab_focus()


func _on_button_focused(button: SlantButton) -> void:
	_info.text = button.description


func _on_new_game() -> void:
	var slot := await _pick_slot_to_write("Nueva partida: ¿en qué ranura?")
	if slot == 0:
		_new_game.grab_focus()
		return
	GameState.save_slot = slot
	GameState.new_game()
	GameState.save_game()   # la ranura queda ya con la partida nueva
	SceneRouter.go_to(WORLD_SCREEN)


func _on_continue() -> void:
	if _continue.disabled:
		return
	if GameState.load_game(GameState.latest_slot()):
		SceneRouter.go_to(WORLD_SCREEN)


func _on_load() -> void:
	if _load.disabled:
		return
	var slot: int = await SlotPicker.ask(self, "Cargar partida", true)
	if slot == 0:
		_load.grab_focus()
		return
	if GameState.load_game(slot):
		SceneRouter.go_to(WORLD_SCREEN)


## Opciones (Ajustes): volumen, visualización, velocidad del texto, idioma...
func _on_options() -> void:
	await OptionsPanel.open(self)
	# Por si ha cambiado el idioma: los botones dibujan su texto traducido.
	for button: SlantButton in _buttons():
		button.queue_redraw()
	_continue.description = Idioma.f("Retoma la última partida guardada: %s.", SlotPicker.describe(GameState.latest_slot())) \
			if not _continue.disabled else _continue.description
	_info.text = _options.description
	_options.grab_focus()


func _on_quit() -> void:
	get_tree().quit()
