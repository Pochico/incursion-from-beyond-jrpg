extends Control
## Menú de inicio.

const WORLD_SCREEN := "res://src/screens/mundo/world_screen.tscn"
const TEXTURE_STUDIO := "res://src/tools/texture_studio/texture_studio.tscn"
const DUNGEON_EDITOR := "res://src/tools/editor_mazmorras/editor_mazmorras.tscn"
## Partidas de prueba (para probar un punto de la historia sin jugar hasta él):
## un botón por cada .json, con su campo «titulo». Al pulsarlo pasa a ser la
## partida guardada y se carga.
const TEST_SAVES_DIR := "res://src/data/contenido/partidas_prueba/"

@onready var _logo: Control = %Logo
@onready var _menu: VBoxContainer = %Menu
@onready var _info: InfoBar = %Info
@onready var _version: Label = %Version
@onready var _new_game: SlantButton = %NewGame
@onready var _continue: SlantButton = %Continue
@onready var _options: SlantButton = %Options
@onready var _quit: SlantButton = %Quit


func _ready() -> void:
	_version.text = "v%s" % App.version()
	_continue.disabled = not GameState.has_save()

	for button: SlantButton in _buttons():
		button.focus_entered.connect(_on_button_focused.bind(button))

	_new_game.pressed.connect(_on_new_game)
	_continue.pressed.connect(_on_continue)
	_options.pressed.connect(_on_options)
	_quit.pressed.connect(_on_quit)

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
	var bottom := 130.0
	for file in DirAccess.get_files_at(TEST_SAVES_DIR):
		if file.get_extension() != "json":
			continue
		var path := TEST_SAVES_DIR + file
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			continue
		var b := PillButton.new()
		b.label = "Prueba: " + String(data.get("titulo", file.get_basename()))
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
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(FileAccess.get_file_as_string(path))
	f.close()
	if GameState.load_game():
		SceneRouter.go_to(WORLD_SCREEN)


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
	GameState.new_game()
	SceneRouter.go_to(WORLD_SCREEN)


func _on_continue() -> void:
	if _continue.disabled:
		return
	if GameState.load_game():
		SceneRouter.go_to(WORLD_SCREEN)


func _on_options() -> void:
	# TODO: pantalla de opciones.
	_info.text = "Las opciones todavía no están disponibles."


func _on_quit() -> void:
	get_tree().quit()
