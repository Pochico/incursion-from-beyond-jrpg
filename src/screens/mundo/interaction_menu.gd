class_name InteractionMenu
extends Control
## Menú contextual que aparece al seleccionar a un personaje o un objeto del
## escenario. Ocupa toda la pantalla (para cerrar al hacer clic fuera); el panel
## se coloca junto a lo seleccionado.

signal action_chosen(character_id: String, action: String)
signal closed

const ACTIONS := [
	{"id": "talk", "label": "Hablar", "icon": "speech", "desc": "Conversar con calma."},
	{"id": "fight", "label": "Luchar", "icon": "swords", "desc": "Proponer un combate."},
	{"id": "flirt", "label": "Ligar", "icon": "heart", "desc": "Probar suerte."},
	{"id": "date", "label": "Cita", "icon": "sparkle", "desc": "Pedirle una cita (elige el sitio)."},
	{"id": "plan", "label": "Quedar", "icon": "calendar", "desc": "Proponerle un plan para luego o mañana."},
]
## Prefijos del menú «Quedar»: actividad («quedar:cine») y cuándo («quedar_en:cine|6|tarde»).
const PLAN_PREFIX := "quedar:"
const PLAN_WHEN_PREFIX := "quedar_en:"
## Prefijo de las opciones del menú de sitios de una cita: «cita:galeria».
const DATE_PREFIX := "cita:"
const OBJECT_ACTIONS := [
	{"id": "examine", "label": "Examinar", "icon": "antenna", "desc": "Fijarte en ello un momento."},
]
const PANEL_WIDTH := 400.0
const BUTTON_STEP := 70.0   ## Altura de cada opción más la separación.
const CUT := 26.0

var _character_id := ""
var _panel: Control
var _list: VBoxContainer
var _header_color := UIStyle.LIME
var _header_name := ""
var _desc := ""


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.draw.connect(_draw_panel)
	add_child(_panel)

	_list = VBoxContainer.new()
	_list.position = Vector2(22, 96)
	_list.size = Vector2(PANEL_WIDTH - 40, 200)
	_list.add_theme_constant_override("separation", 12)
	_panel.add_child(_list)


func _build_actions(actions: Array) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for action: Dictionary in actions:
		var b := SlantButton.new()
		b.label = action.label
		b.icon_name = action.icon
		b.description = action.desc
		b.font_size = 28
		b.slant = 16
		b.custom_minimum_size = Vector2(0, 58)
		b.pressed.connect(_on_action.bind(action.id))
		b.focus_entered.connect(func() -> void:
			_desc = b.description
			_panel.queue_redraw())
		_list.add_child(b)
	_panel.size = Vector2(PANEL_WIDTH, 96 + actions.size() * BUTTON_STEP + 66)


func is_open() -> bool:
	return visible


## Abre el menú para `character_id`, colocándolo junto a `anchor` (rect en pantalla).
## Para objetos: pasar `title`, `color` y `actions` (p. ej. OBJECT_ACTIONS).
func open(character_id: String, anchor: Rect2, title: String = "", color: Color = Color(0, 0, 0, 0),
		actions: Array = ACTIONS) -> void:
	_character_id = character_id
	_header_name = title if title != "" else CharacterDB.display_name(character_id)
	_header_color = color if color.a > 0.0 else CharacterDB.color(character_id)
	_build_actions(actions)
	var panel_size := _panel.size

	var pos := Vector2(anchor.end.x - anchor.size.x * 0.2, anchor.position.y + anchor.size.y * 0.25)
	if pos.x + panel_size.x > size.x - 40:
		pos.x = anchor.position.x + anchor.size.x * 0.2 - panel_size.x
	pos.x = clampf(pos.x, 40, size.x - panel_size.x - 40)
	pos.y = clampf(pos.y, 160, size.y - panel_size.y - 120)
	_panel.position = pos
	_panel.queue_redraw()

	visible = true
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.92, 0.92)
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_panel, "modulate:a", 1.0, 0.15)
	t.tween_property(_panel, "scale", Vector2.ONE, 0.2)
	for b: SlantButton in _list.get_children():
		b.reveal = 1.0
	(_list.get_child(0) as Control).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _on_action(action: String) -> void:
	visible = false
	action_chosen.emit(_character_id, action)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _draw_panel() -> void:
	var s := _panel.size
	var shape := UIStyle.chamfer_rect(Rect2(Vector2.ZERO, s), [CUT, 0.0, CUT, 0.0])
	# Sombra de color desplazada y cuerpo.
	_panel.draw_colored_polygon(UIStyle.chamfer_rect(Rect2(Vector2(8, 8), s), [CUT, 0.0, CUT, 0.0]), Color(_header_color, 0.45))
	_panel.draw_colored_polygon(shape, Color(UIStyle.NIGHT.darkened(0.35), 0.96))
	UIStyle.draw_outline(_panel, shape, UIStyle.LINE, 2.0)

	# Cabecera: «////» gris, barra de color, nombre y subtítulo.
	UIStyle.draw_stripes(_panel, Vector2(CUT + 8, 18), 4, Vector2(14, 8), 4, Color(UIStyle.WHITE, 0.35))
	_panel.draw_colored_polygon(UIStyle.slanted_rect(Rect2(28, 30, 12, 46), 6), _header_color)
	_panel.draw_string(UIStyle.FONT_BOLD_ITALIC, Vector2(56, 70), Idioma.t(_header_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, UIStyle.WHITE)
	UIStyle.draw_spaced(_panel, UIStyle.FONT_REGULAR, Vector2(s.x - 150, 70), "INTERACTUAR", 13, 2.0, Color(UIStyle.WHITE, 0.55))
	_panel.draw_line(Vector2(22, 86), Vector2(s.x - 22, 86), Color(UIStyle.WHITE, 0.3), 1.0)

	# Descripción de la opción seleccionada.
	var dy := s.y - 52
	_panel.draw_line(Vector2(22, dy - 14), Vector2(s.x - 22, dy - 14), Color(UIStyle.WHITE, 0.3), 1.0)
	_panel.draw_colored_polygon(UIStyle.slanted_rect(Rect2(28, dy, 8, 22), 5), UIStyle.LIME)
	_panel.draw_string(UIStyle.FONT_REGULAR_ITALIC, Vector2(46, dy + 19), Idioma.t(_desc), HORIZONTAL_ALIGNMENT_LEFT, s.x - 70, 22, Color(UIStyle.WHITE, 0.85))
	UIStyle.draw_stripes(_panel, Vector2(s.x - 70, s.y - 10), 3, Vector2(10, 8), 4, Color(UIStyle.WHITE, 0.35))
