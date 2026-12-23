class_name LevelUpPanel
extends Control
## Pantalla de subida de nivel: una franja «¡SUBIDA DE NIVEL!» y una ficha por
## cada personaje que ha subido (cara, nombre, nivel de antes y de ahora, PV, PM
## y los atributos que han crecido, con lo que han ganado en lima).
##
##   await LevelUpPanel.show_in(self, results)
##
## `results` son los de GameState.grant_xp / add_xp / level_up: solo salen los que
## han subido (traen `before` y `after`). Si nadie ha subido, vuelve al momento.
## Se cierra con cualquier tecla, botón o toque (pasado un instante, para no
## saltarla sin querer).

signal closed

const CARD := Vector2(380, 470)
const GAP := 28.0
## Orden y nombre corto de lo que se compara.
const ROWS := [["PV", "PV"], ["PM", "PM"], ["FUE", "FUE"], ["TEC", "TEC"], ["INT", "INT"],
	["VOL", "VOL"], ["RES", "RES"], ["AGI", "AGI"]]
const MIN_TIME := 0.6   ## segundos antes de poder cerrarla

var _ups: Array[Dictionary] = []
var _t := 0.0           ## animación de entrada (0..1)
var _ready_at := 0


static func show_in(parent: Control, results: Array) -> void:
	var ups: Array[Dictionary] = []
	for r: Dictionary in results:
		if int(r.get("to", 0)) > int(r.get("from", 0)) and r.has("before"):
			ups.append(r)
	if ups.is_empty() or not is_instance_valid(parent):
		return
	var p := LevelUpPanel.new()
	p._ups = ups.slice(0, 4)
	parent.add_child(p)
	await p.closed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 50
	grab_focus.call_deferred()
	Sfx.play("subir_nivel", 0.0)
	_ready_at = Time.get_ticks_msec() + int(MIN_TIME * 1000)
	create_tween().tween_method(func(v: float) -> void:
		_t = v
		queue_redraw(), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Ajustes.vibrar(60)


func _close() -> void:
	if is_queued_for_deletion() or Time.get_ticks_msec() < _ready_at:
		return
	closed.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		_close()
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		_close()
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		_close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var vs := size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(UIStyle.INK, 0.78 * _t))
	# Franja con el título, que entra desde la izquierda.
	var band_y := vs.y * 0.5 - CARD.y * 0.5 - 120
	var band := Rect2(0, band_y, vs.x * _t, 84)
	draw_colored_polygon(UIStyle.slanted_rect(band, 30), Color(UIStyle.LIME, 0.95))
	var title := Idioma.t("¡SUBIDA DE NIVEL!")
	var tw := UIStyle.FONT_HEAVY_ITALIC.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
	draw_string(UIStyle.FONT_HEAVY_ITALIC, Vector2((vs.x - tw) * 0.5 + (1.0 - _t) * -200, band_y + 64), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(UIStyle.INK, _t))
	for i in 3:
		var sx := vs.x * 0.5 + tw * 0.5 + 30 + i * 18
		draw_line(Vector2(sx, band_y + 62), Vector2(sx + 14, band_y + 22), Color(UIStyle.INK, 0.8 * _t), 4.0, true)
	# Fichas.
	var n := _ups.size()
	var total := n * CARD.x + (n - 1) * GAP
	var x0 := (vs.x - total) * 0.5
	for i in n:
		var k := clampf(_t * 1.6 - i * 0.18, 0.0, 1.0)
		var pos := Vector2(x0 + i * (CARD.x + GAP), vs.y * 0.5 - CARD.y * 0.5 + (1.0 - k) * 60)
		_draw_card(Rect2(pos, CARD), _ups[i], k)
	if Time.get_ticks_msec() >= _ready_at:
		var hint := Idioma.t("Toca o pulsa cualquier tecla para seguir.")
		var hw := UIStyle.FONT_REGULAR_ITALIC.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(UIStyle.FONT_REGULAR_ITALIC, Vector2((vs.x - hw) * 0.5, vs.y * 0.5 + CARD.y * 0.5 + 70), hint,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(UIStyle.WHITE, 0.7))
	else:
		get_tree().create_timer(0.1).timeout.connect(queue_redraw, CONNECT_ONE_SHOT)


func _draw_card(r: Rect2, up: Dictionary, k: float) -> void:
	var shape := UIStyle.chamfer_rect(r, [0.0, 24.0, 0.0, 24.0])
	draw_colored_polygon(shape, Color(UIStyle.INK, 0.96 * k))
	UIStyle.draw_outline(self, shape, Color(UIStyle.LIME, k), 2.0)
	var id: String = up.id
	# Cara.
	var face := Rect2(r.position + Vector2(24, 24), Vector2(96, 96))
	var fs := UIStyle.chamfer_rect(face, [12.0, 12.0, 12.0, 12.0])
	draw_colored_polygon(fs, Color(UIStyle.NIGHT, k))
	var tex := CharacterDB.portrait(id)
	if tex:
		draw_texture_rect_region(tex, face.grow(-4), CharacterDB.face_region(id), Color(1, 1, 1, k))
	UIStyle.draw_outline(self, fs, Color(UIStyle.WHITE, 0.7 * k), 1.5)
	# Nombre y niveles.
	var x := face.end.x + 20
	draw_string(UIStyle.FONT_HEAVY_ITALIC, Vector2(x, r.position.y + 60), UIStyle.fit_text(CharacterDB.display_name(id),
			UIStyle.FONT_HEAVY_ITALIC, 34, r.end.x - x - 20), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(UIStyle.WHITE, k))
	draw_string(UIStyle.FONT_SEMIBOLD, Vector2(x, r.position.y + 104), Idioma.f("NV %d", up.from), HORIZONTAL_ALIGNMENT_LEFT, -1, 26,
			Color(UIStyle.WHITE, 0.6 * k))
	var lw := UIStyle.FONT_SEMIBOLD.get_string_size(Idioma.f("NV %d", up.from), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	_arrow(Vector2(x + lw + 14, r.position.y + 95), Color(UIStyle.LIME, k))
	draw_string(UIStyle.FONT_HEAVY_ITALIC, Vector2(x + lw + 52, r.position.y + 106), Idioma.f("NV %d", up.to), HORIZONTAL_ALIGNMENT_LEFT, -1, 34,
			Color(UIStyle.LIME, k))
	draw_line(Vector2(r.position.x + 24, r.position.y + 140), Vector2(r.end.x - 24, r.position.y + 140), Color(UIStyle.WHITE, 0.25 * k), 1.5)
	# Lo que ha cambiado.
	var before: Dictionary = up.before
	var after: Dictionary = up.after
	var y := r.position.y + 182
	for row: Array in ROWS:
		var key: String = row[0]
		if not after.has(key):
			continue
		var a := int(before.get(key, 0))
		var b := int(after.get(key, 0))
		var grew := b > a
		var col := Color(UIStyle.WHITE, (1.0 if grew else 0.45) * k)
		draw_string(UIStyle.FONT_SEMIBOLD, Vector2(r.position.x + 30, y), Idioma.t(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
		draw_string(UIStyle.FONT_MEDIUM, Vector2(r.position.x + 110, y), str(a), HORIZONTAL_ALIGNMENT_RIGHT, 60, 22, col)
		if grew:
			_arrow(Vector2(r.position.x + 190, y - 8), Color(UIStyle.LIME, k), 0.7)
		draw_string(UIStyle.FONT_BOLD, Vector2(r.position.x + 210, y), str(b), HORIZONTAL_ALIGNMENT_RIGHT, 60, 22,
				Color(UIStyle.LIME, k) if grew else col)
		if grew:
			draw_string(UIStyle.FONT_BOLD_ITALIC, Vector2(r.position.x + 286, y), "+%d" % (b - a), HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
					Color(UIStyle.LIME, k))
		y += 34


func _arrow(p: Vector2, col: Color, s := 1.0) -> void:
	draw_line(p + Vector2(0, 0), p + Vector2(18 * s, 0), col, 3.0 * s)
	draw_colored_polygon(PackedVector2Array([p + Vector2(18 * s, -7 * s), p + Vector2(28 * s, 0), p + Vector2(18 * s, 7 * s)]), col)
