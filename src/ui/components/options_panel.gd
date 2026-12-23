class_name OptionsPanel
extends Control
## Opciones del menú de inicio, con el estilo de SlotPicker: una fila por opción
## de Ajustes (volumen, visualización, velocidad del texto, idioma...) con su
## valor a la derecha entre «‹ ›» y, abajo, lo que hace la que está elegida.
## En la partida las mismas opciones salen en el móvil (app Ajustes).
##
##   await OptionsPanel.open(self)
##
## Teclado o mando: arriba/abajo eligen, izquierda/derecha cambian el valor,
## Enter pasa al siguiente, Esc cierra. Ratón o dedo: «‹» y «›», la barra del
## volumen (toca donde quieras) o la fila entera (siguiente valor).

signal closed

const PANEL_SIZE := Vector2(1240, 960)
const ROW_H := 66.0
const ROWS_Y := 124.0
const ARROW_W := 64.0
const VALUE_W := 420.0

var _panel := Rect2()
var _ids: Array[String] = []
var _selected := 0
var _hover := -1


static func open(parent: Control) -> void:
	var p := OptionsPanel.new()
	parent.add_child(p)
	p._build()
	await p.closed


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for o: Dictionary in Ajustes.visibles():
		_ids.append(o.id)
	_ids.append("volver")
	var vs := get_viewport_rect().size if size == Vector2.ZERO else size
	var h := minf(PANEL_SIZE.y, ROWS_Y + _ids.size() * ROW_H + 150)
	_panel = Rect2((vs - Vector2(PANEL_SIZE.x, h)) * 0.5, Vector2(PANEL_SIZE.x, h))
	grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func _close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


func _row_rect(i: int) -> Rect2:
	return Rect2(_panel.position.x + 50, _panel.position.y + ROWS_Y + i * ROW_H, _panel.size.x - 100, ROW_H - 10)


## Zona de la fila con el valor: «‹», valor (o barra) y «›».
func _value_rect(i: int) -> Rect2:
	var r := _row_rect(i)
	return Rect2(r.end.x - VALUE_W - 16, r.position.y, VALUE_W, r.size.y)


func _change(i: int, step: int) -> void:
	if i < 0 or i >= _ids.size():
		return
	if _ids[i] == "volver":
		_close()
		return
	Ajustes.cambiar(_ids[i], step)
	Sfx.play("ui_mover")
	queue_redraw()


## Toque o clic en la fila `i`, en `p`: flechas, barra de volumen o la fila.
func _tap(i: int, p: Vector2) -> void:
	_selected = i
	if _ids[i] == "volver":
		_close()
		return
	if not tap_value(_value_rect(i), _ids[i], p):
		_change(i, 1)
	queue_redraw()


## Toque en `p` sobre «‹ valor ›» dibujado en `v` (draw_value): «‹» baja, «›»
## sube y la barra del volumen pone el nivel tocado. Devuelve si ha cambiado algo.
static func tap_value(v: Rect2, id: String, p: Vector2) -> bool:
	if not v.grow(8).has_point(p):
		return false
	var aw := minf(ARROW_W, v.size.x * 0.16)
	if p.x < v.position.x + aw:
		Ajustes.cambiar(id, -1)
	elif p.x > v.end.x - aw:
		Ajustes.cambiar(id, 1)
	elif Ajustes.opcion(id).tipo == "nivel":
		var bar := _bar_of(v)
		Ajustes.establecer(id, clampi(ceili((p.x - bar.position.x) / bar.size.x * 10.0), 0, 10))
	else:
		Ajustes.cambiar(id, 1)
	return true


## Barra de diez tramos del volumen dentro de `v`.
static func _bar_of(v: Rect2) -> Rect2:
	var aw := minf(ARROW_W, v.size.x * 0.16)
	var inner := Rect2(v.position.x + aw, v.position.y, v.size.x - aw * 2, v.size.y)
	return Rect2(inner.position.x + 10, v.get_center().y - 9, inner.size.x - 46.0 - 20, 18)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		_key(event)
		accept_event()
		return
	if event is InputEventMouseMotion:
		var h := _row_at(event.position)
		if h != _hover:
			_hover = h
			if h >= 0:
				_selected = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				var i := _row_at(event.position)
				if i >= 0:
					_tap(i, event.position)
				elif not _panel.has_point(event.position):
					_close()
			MOUSE_BUTTON_WHEEL_UP:
				_change(_selected, 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_change(_selected, -1)
	accept_event()


func _row_at(p: Vector2) -> int:
	for i in _ids.size():
		if _row_rect(i).has_point(p):
			return i
	return -1


## Por si el foco se ha ido a otro sitio.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		_key(event)
		get_viewport().set_input_as_handled()


func _key(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	if event.is_action_pressed("ui_cancel"):
		Sfx.play("ui_atras")
		_close()
	elif event.is_action_pressed("ui_up"):
		_selected = posmod(_selected - 1, _ids.size())
		Sfx.play("ui_mover")
	elif event.is_action_pressed("ui_down"):
		_selected = posmod(_selected + 1, _ids.size())
		Sfx.play("ui_mover")
	elif event.is_action_pressed("ui_left"):
		_change(_selected, -1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		_change(_selected, 1)
	else:
		return
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UIStyle.INK, 0.72))
	var shape := UIStyle.chamfer_rect(_panel, [0.0, 28.0, 0.0, 28.0])
	draw_colored_polygon(shape, Color(UIStyle.INK, 0.97))
	UIStyle.draw_outline(self, shape, UIStyle.LINE, 1.5)
	var p := _panel.position
	draw_colored_polygon(UIStyle.slanted_rect(Rect2(p + Vector2(48, 44), Vector2(10, 40)), 8), UIStyle.LIME)
	draw_string(UIStyle.FONT_HEAVY_ITALIC, p + Vector2(76, 78), Idioma.t("Opciones"), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, UIStyle.WHITE)
	for i in 3:
		var sx := _panel.end.x - 110 + i * 16
		draw_line(Vector2(sx, p.y + 70), Vector2(sx + 14, p.y + 46), Color(UIStyle.LIME, 0.9), 3.0, true)
	for i in _ids.size():
		_draw_row(i)
	# Lo que hace la opción elegida.
	var desc := "Vuelve al menú de inicio." if _ids[_selected] == "volver" else String(Ajustes.opcion(_ids[_selected]).desc)
	var y := _panel.end.y - 60
	draw_line(Vector2(p.x + 50, y - 34), Vector2(_panel.end.x - 50, y - 34), Color(UIStyle.WHITE, 0.25), 1.5)
	draw_string(UIStyle.FONT_REGULAR_ITALIC, Vector2(p.x + 50, y), Idioma.t(desc), HORIZONTAL_ALIGNMENT_LEFT, _panel.size.x - 100, 24, Color(UIStyle.WHITE, 0.8))


func _draw_row(i: int) -> void:
	var r := _row_rect(i)
	var on := i == _selected
	var shape := UIStyle.chamfer_rect(r, [12.0, 12.0, 12.0, 12.0])
	draw_colored_polygon(shape, Color("232a0c", 0.97) if on else Color("101014", 0.95))
	UIStyle.draw_outline(self, shape, UIStyle.LIME if on else Color(UIStyle.WHITE, 0.35), 2.0 if on else 1.2)
	var id := _ids[i]
	if id == "volver":
		draw_string(UIStyle.FONT_ITALIC, r.position + Vector2(28, 38), Idioma.t("Volver"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UIStyle.LIME if on else UIStyle.WHITE)
		return
	var x := r.position.x + 28
	if on:
		draw_circle(Vector2(x + 6, r.get_center().y - 1), 6, UIStyle.LIME)
		x += 22
	draw_string(UIStyle.FONT_ITALIC, Vector2(x, r.position.y + 38), Idioma.t(Ajustes.opcion(id).label), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UIStyle.WHITE)
	draw_value(self, _value_rect(i), id, on)


## Dibuja «‹ valor ›» (o la barra del volumen) en `v`. También lo usa el móvil.
static func draw_value(c: CanvasItem, v: Rect2, id: String, on: bool, font_size := 24) -> void:
	var col := UIStyle.LIME if on else UIStyle.WHITE
	var cy := v.get_center().y
	var aw := minf(ARROW_W, v.size.x * 0.16)
	for side in [-1, 1]:
		var cx := v.position.x + aw * 0.5 if side < 0 else v.end.x - aw * 0.5
		c.draw_polyline(PackedVector2Array([Vector2(cx - 5 * side, cy - 11), Vector2(cx + 6 * side, cy), Vector2(cx - 5 * side, cy + 11)]),
				col, 3.0, true)
	var inner := Rect2(v.position.x + aw, v.position.y, v.size.x - aw * 2, v.size.y)
	if Ajustes.opcion(id).tipo == "nivel":
		var n := Ajustes.nivel(id)
		var num_w := 46.0
		var bar := _bar_of(v)
		var seg := bar.size.x / 10.0
		for k in 10:
			var cell := Rect2(bar.position.x + k * seg + 2, bar.position.y, seg - 4, bar.size.y)
			c.draw_colored_polygon(UIStyle.slanted_rect(cell, 5), col if k < n else Color(UIStyle.WHITE, 0.15))
		c.draw_string(UIStyle.FONT_SEMIBOLD, Vector2(bar.end.x + 8, cy + font_size * 0.36), Ajustes.texto_valor(id),
				HORIZONTAL_ALIGNMENT_RIGHT, num_w, font_size, col)
	else:
		c.draw_string(UIStyle.FONT_SEMIBOLD, Vector2(inner.position.x, cy + font_size * 0.36),
				UIStyle.fit_text(Ajustes.texto_valor(id), UIStyle.FONT_SEMIBOLD, font_size, inner.size.x),
				HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, font_size, col)
