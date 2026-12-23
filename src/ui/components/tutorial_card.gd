class_name TutorialCard
extends CanvasLayer
## Ficha de ayuda (Tutorial, textos en TutorialDB): oscurece la pantalla y enseña
## un título, la zona y unas líneas cortas, con un botón «Entendido». Va en su
## propia capa, por encima de todo (también del móvil), y se queda con las teclas
## mientras está abierta para que no se mueva nada debajo.
##
##   await TutorialCard.open(self, "planes")
##
## Enter, Espacio, Esc o el botón la cierran.

signal closed

const WIDTH := 1000.0
const LAYER := 90
const LINE_SIZE := 26
const LINE_GAP := 18.0

var id := ""
## Desde la Guía del móvil: sin la etiqueta «Nuevo».
var review := false
var _root: Control
var _panel := Rect2()
var _lines_y: Array[float] = []
var _ok: SlantButton
var _ready_at := 0


## Abre la ficha `card_id` sobre la pantalla y espera a que se cierre.
static func open(parent: Node, card_id: String, from_guide := false) -> void:
	var c := TutorialCard.new()
	c.id = card_id
	c.review = from_guide
	c.layer = LAYER
	parent.get_tree().root.add_child(c)
	c._build()
	# Si la pantalla que la abrió se va (cambio de escena), la ficha se va con ella.
	parent.tree_exiting.connect(c._dismiss, CONNECT_ONE_SHOT)
	await c.closed


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_card)
	add_child(_root)
	var vs := _root.get_viewport_rect().size
	var card := TutorialDB.card(id)
	var width := WIDTH - 140
	var y := 150.0
	_lines_y.clear()
	for line: String in card.get("lines", []):
		_lines_y.append(y)
		var h := UIStyle.FONT_REGULAR.get_multiline_string_size(Idioma.t(line), HORIZONTAL_ALIGNMENT_LEFT,
				width, LINE_SIZE).y
		y += h + LINE_GAP
	var height := y + 110
	_panel = Rect2((vs - Vector2(WIDTH, height)) * 0.5, Vector2(WIDTH, height))
	_ok = SlantButton.new()
	_ok.label = "Entendido"
	_ok.icon_name = "chevrons"
	_ok.font_size = 26
	_ok.slant = 20
	_ok.size = Vector2(300, 62)
	_ok.custom_minimum_size = _ok.size
	_ok.position = Vector2(_panel.end.x - 350, _panel.end.y - 90)
	_ok.pressed.connect(_close)
	_root.add_child(_ok)
	_ok.grab_focus.call_deferred()
	var edit := TextEditPopup.edit_button(_on_edit)   # solo en pruebas
	if edit:
		_root.add_child(edit)
		edit.position = Vector2(_panel.position.x + 40, _panel.end.y - 82)
	_ready_at = Time.get_ticks_msec() + 350   # que la pulsación que la abrió no la cierre
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)
	Sfx.play("movil_mensaje")


func _on_edit() -> void:
	var done: Dictionary = await TextEditPopup.open(self, DialogueEdit.tutorial_items(id))
	if done.is_empty():
		return
	_root.queue_free()
	_build()


func _dismiss() -> void:
	if not is_queued_for_deletion():
		closed.emit()
		queue_free()


func _close() -> void:
	if is_queued_for_deletion() or Time.get_ticks_msec() < _ready_at:
		return
	Sfx.play("movil_aceptar")
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_accept")
				or event.is_action_pressed("ui_cancel")):
			_close()
		get_viewport().set_input_as_handled()


func _draw_card() -> void:
	var c := _root
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(UIStyle.INK, 0.74))
	var shape := UIStyle.chamfer_rect(_panel, [0.0, 30.0, 0.0, 30.0])
	c.draw_colored_polygon(shape, Color(UIStyle.INK, 0.97))
	UIStyle.draw_outline(c, shape, UIStyle.LINE, 1.5)
	var p := _panel.position
	var card := TutorialDB.card(id)
	# Etiqueta: «/// NUEVO · Combate» (o solo la zona, desde la Guía).
	var area := Idioma.t(String(TutorialDB.AREAS.get(card.get("area", ""), "")))
	var tag := area if review else Idioma.f("Nuevo · %s", area)
	var tag_w := UIStyle.FONT_BOLD_ITALIC.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 46
	var tag_rect := Rect2(p + Vector2(52, 30), Vector2(tag_w, 34))
	c.draw_colored_polygon(UIStyle.slanted_rect(tag_rect, 10), UIStyle.LIME)
	c.draw_string(UIStyle.FONT_BOLD_ITALIC, tag_rect.position + Vector2(22, 24), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UIStyle.INK)
	for i in 3:
		var sx := _panel.end.x - 120 + i * 16
		c.draw_line(Vector2(sx, p.y + 66), Vector2(sx + 14, p.y + 40), Color(UIStyle.VIOLET, 0.9), 3.0, true)
	c.draw_string(UIStyle.FONT_HEAVY_ITALIC, p + Vector2(52, 118), Idioma.t(String(card.get("title", ""))),
			HORIZONTAL_ALIGNMENT_LEFT, _panel.size.x - 120, 42, UIStyle.WHITE)
	var lines: Array = card.get("lines", [])
	for i in lines.size():
		var y: float = p.y + _lines_y[i] + 20
		c.draw_colored_polygon(UIStyle.slanted_rect(Rect2(p + Vector2(56, _lines_y[i] + 6), Vector2(8, 22)), 5), UIStyle.VIOLET)
		c.draw_multiline_string(UIStyle.FONT_REGULAR, Vector2(p.x + 84, y + 6), Idioma.t(String(lines[i])),
				HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 140, LINE_SIZE, -1, Color(UIStyle.WHITE, 0.92))
	c.draw_line(Vector2(p.x + 52, _panel.end.y - 112), Vector2(_panel.end.x - 52, _panel.end.y - 112), Color(UIStyle.WHITE, 0.15), 1.0)
