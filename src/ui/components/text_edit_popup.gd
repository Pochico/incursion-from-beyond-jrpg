class_name TextEditPopup
extends CanvasLayer
## Ventana para cambiar un texto sobre la marcha (solo en pruebas, ver DialogueEdit).
## Con varios ítems, primero se elige cuál (la línea o una de las opciones, los
## mensajes del chat, el título o una línea de una ficha). El juego queda en pausa
## mientras está abierta.
##
##   var done: Dictionary = await TextEditPopup.open(self, items)
##   # {} si se cancela; si no, el ítem ya cambiado (item.text = el texto nuevo)
##
## `edit_button(on_pressed)` crea el botón «Editar» que ponen las pantallas.

signal closed(result: Dictionary)

const WIDTH := 1240.0

var items: Array = []
var _root: Control
var _box: VBoxContainer
var _edit: TextEdit
var _token: LineEdit
var _status: Label
var _item := {}
var _was_paused := false
var _saving := false


static func open(parent: Node, list: Array) -> Dictionary:
	if list.is_empty():
		return {}
	var p := TextEditPopup.new()
	p.items = list
	p.layer = 100
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.get_tree().root.add_child(p)
	p._start()
	var result: Dictionary = await p.closed
	return result


## El botón «Editar» (PillButton) de las pantallas, o null si no se edita aquí.
static func edit_button(on_pressed: Callable) -> PillButton:
	if not DialogueEdit.enabled():
		return null
	var b := PillButton.new()
	b.label = "Editar"
	b.icon_name = "slash"
	b.font_size = 20
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_pressed)
	return b


func _start() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(func() -> void: _root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(UIStyle.INK, 0.8)))
	add_child(_root)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIStyle.NIGHT
	sb.border_color = UIStyle.LIME
	sb.set_border_width_all(2)
	sb.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	panel.size = Vector2(WIDTH, 0)
	panel.position = Vector2((_root.get_viewport_rect().size.x - WIDTH) * 0.5, 90)
	_root.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	panel.add_child(_box)
	if items.size() == 1:
		_show_editor(items[0])
	else:
		_show_list()


func _clear() -> void:
	for c in _box.get_children():
		c.queue_free()


func _title(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UIStyle.FONT_HEAVY_ITALIC)
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", UIStyle.LIME)
	_box.add_child(l)


func _note(text: String, color := UIStyle.GRAY) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UIStyle.FONT_REGULAR)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", color)
	_box.add_child(l)
	return l


func _button(text: String, icon: String, action: Callable) -> SlantButton:
	var b := SlantButton.new()
	b.label = text
	b.icon_name = icon
	b.font_size = 24
	b.slant = 18
	b.custom_minimum_size = Vector2(260, 56)
	b.pressed.connect(action)
	return b


func _show_list() -> void:
	_clear()
	_title(Idioma.t("¿Qué texto cambias?"))
	var first: Control = null
	for it: Dictionary in items:
		var b := SlantButton.new()
		b.label = UIStyle.fit_text(String(it.label), UIStyle.FONT_MEDIUM, 24, WIDTH - 140)
		b.font_size = 24
		b.subtle = true
		b.slant = 16
		b.custom_minimum_size = Vector2(0, 54)
		b.pressed.connect(_show_editor.bind(it))
		_box.add_child(b)
		if first == null:
			first = b
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_button("Cerrar", "chevrons", _finish.bind({})))
	_box.add_child(row)
	if first:
		first.grab_focus.call_deferred()


func _show_editor(it: Dictionary) -> void:
	_item = it
	_clear()
	_title(Idioma.t("Cambiar texto"))
	if it.kind == "dialogue":
		_note("%s · %s %d" % [String(it.path).get_file(), Idioma.t("línea"), int(it.line) + 1])
	else:
		_note("%s · %s" % [Idioma.t("Ficha de ayuda"), it.card])
	# Varias líneas a la vista, pero es una sola: Intro guarda (Mayús+Intro no hace nada).
	_edit = TextEdit.new()
	_edit.text = it.text
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.add_theme_font_override("font", UIStyle.FONT_MEDIUM)
	_edit.add_theme_font_size_override("font_size", 28)
	_edit.custom_minimum_size = Vector2(0, 150)
	_edit.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER):
			_edit.accept_event()
			if not e.shift_pressed:
				_save())
	_edit.text_changed.connect(func() -> void:
		if "\n" in _edit.text:   # pegado con saltos de línea
			var col := _edit.get_caret_column()
			_edit.text = _edit.text.replace("\n", " ")
			_edit.set_caret_column(col))
	_box.add_child(_edit)
	if not DialogueEdit.local():
		if DialogueEdit.token() == "":
			_note(Idioma.t("Se guarda en GitHub (main), como el editor web. Pega el mismo token; se queda en este dispositivo."))
			_token = LineEdit.new()
			_token.secret = true
			_token.placeholder_text = Idioma.t("Token de GitHub")
			_token.add_theme_font_size_override("font_size", 22)
			_box.add_child(_token)
		else:
			_note(Idioma.t("Se guarda en GitHub (main), un commit por cambio."))
	else:
		_note(Idioma.t("Se guarda en el archivo del proyecto: súbelo con git."))
	_status = _note("", UIStyle.RED)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 18)
	row.add_child(_button("Cancelar", "chevrons", _finish.bind({})))
	row.add_child(_button("Guardar", "sparkle", _save))
	_box.add_child(row)
	_edit.grab_focus.call_deferred()
	_edit.set_caret_column(_edit.text.length())


func _save() -> void:
	if _saving:
		return
	if _token != null and _token.text.strip_edges() != "":
		DialogueEdit.set_token(_token.text)
	_saving = true
	_status.add_theme_color_override("font_color", UIStyle.GRAY)
	_status.text = Idioma.t("Guardando…")
	var err: String = await DialogueEdit.save(_item, _edit.text)
	_saving = false
	if err != "":
		_status.add_theme_color_override("font_color", UIStyle.RED)
		_status.text = err
		return
	Sfx.play("movil_aceptar")
	_finish(_item)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _saving:
		get_viewport().set_input_as_handled()
		_finish({})


func _finish(result: Dictionary) -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = _was_paused
	closed.emit(result)
	queue_free()
