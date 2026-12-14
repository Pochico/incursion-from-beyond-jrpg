class_name CombatantCard
extends Control
## Ficha de un miembro del grupo en combate (columna derecha de la referencia):
## miniatura, «01 Ren», «Nivel 14», barras de PV (lima) y PM (cian) y emblema.
## Sin datos (`character_id` vacío) se dibuja como hueco libre.

## Clic sobre la ficha de un miembro del grupo (abre su pantalla de estado).
signal pressed

const PM_COLOR := Color("27b4f5")
const CUT := 14.0

var character_id := ""
var slot := 1
var level := 1
var pv := 0.0:
	set(value):
		pv = value
		queue_redraw()
var pv_max := 1
var pm := 0.0:
	set(value):
		pm = value
		queue_redraw()
var pm_max := 1
var guarding := false:
	set(value):
		guarding = value
		queue_redraw()
## Le toca elegir acción a este miembro del grupo (contorno lima).
var active := false:
	set(value):
		active = value
		queue_redraw()
## Estados alterados (p. ej. «MALDICIÓN 2»). Vacío = ninguno.
var status_text := "":
	set(value):
		status_text = value
		queue_redraw()
## Los mismos estados, para marcarlos sobre el retrato: [{id, turns}].
var statuses: Array = []:
	set(value):
		statuses = value
		queue_redraw()

var _flash := 0.0
var _texture: Texture2D
## Región de la cara dentro del retrato (px de textura) para la miniatura.
var _face_region := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _process(_delta: float) -> void:
	if StatusBadges.debuff_color(statuses).a > 0.0:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


func setup(id: String, slot_index: int, fighter: Dictionary = {}) -> void:
	character_id = id
	slot = slot_index
	# Solo las fichas ocupadas se pueden pulsar.
	mouse_filter = Control.MOUSE_FILTER_IGNORE if id == "" else Control.MOUSE_FILTER_STOP
	if id == "":
		queue_redraw()
		return
	_texture = CharacterDB.portrait(id)
	_face_region = CharacterDB.face_region(id)
	level = fighter.get("level", 1)
	pv_max = fighter.get("pv_max", 1)
	pm_max = maxi(fighter.get("pm_max", 1), 1)
	pv = fighter.get("pv", 0)
	pm = fighter.get("pm", 0)


## Anima la barra de PV hasta `value`.
func animate_pv(value: int) -> void:
	create_tween().tween_property(self, "pv", float(value), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func animate_pm(value: int) -> void:
	create_tween().tween_property(self, "pm", float(value), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func flash(color: Color = UIStyle.RED) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_flash = v
		queue_redraw(), 1.0, 0.0, 0.5)
	_flash_color = color


var _flash_color := UIStyle.RED


func _draw() -> void:
	var s := size
	var shape := UIStyle.chamfer_rect(Rect2(Vector2.ZERO, s), [CUT, 0.0, CUT, 0.0])
	if character_id == "":
		draw_colored_polygon(shape, Color(UIStyle.NIGHT, 0.45))
		UIStyle.draw_outline(self, shape, Color(UIStyle.WHITE, 0.25), 1.5)
		UIStyle.draw_spaced(self, UIStyle.FONT_REGULAR, Vector2(s.x * 0.5 - 40, s.y * 0.5 + 8), "LIBRE", 18, 4.0, Color(UIStyle.WHITE, 0.3))
		return

	var color := CharacterDB.color(character_id)
	draw_colored_polygon(shape, Color(UIStyle.INK, 0.92))
	if _flash > 0.0:
		draw_colored_polygon(shape, Color(_flash_color, 0.35 * _flash))
	UIStyle.draw_outline(self, shape, UIStyle.LIME if active else UIStyle.LINE, 3.0 if active else 1.5)
	# Esquina de color.
	draw_colored_polygon(PackedVector2Array([Vector2(0, CUT), Vector2(CUT, 0), Vector2(CUT + 26, 0), Vector2(0, CUT + 26)]), color)

	# Miniatura.
	var thumb := Rect2(Vector2(14, 10), Vector2(s.y - 20, s.y - 20))
	draw_rect(thumb, Color(UIStyle.GRAPHITE, 1.0))
	if _texture:
		draw_texture_rect_region(_texture, thumb, _face_region)
	draw_rect(thumb, Color(UIStyle.WHITE, 0.35), false, 1.0)
	if not statuses.is_empty():
		# Retrato teñido y con marco que late si hay un estado perjudicial; rombos abajo.
		var bad := StatusBadges.debuff_color(statuses)
		if bad.a > 0.0:
			var p := StatusBadges.pulse()
			draw_rect(thumb, Color(bad, 0.12 + 0.18 * p))
			draw_rect(thumb.grow(1.0), Color(bad, 0.5 + 0.5 * p), false, 3.0)
		StatusBadges.draw_dots(self, Vector2(thumb.get_center().x, thumb.end.y - 9), statuses, 7.5)

	# Textos.
	var x := thumb.end.x + 18
	var right := s.x - 70
	draw_string(UIStyle.FONT_MEDIUM, Vector2(x, 30), Idioma.t("%02d" % slot), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(UIStyle.WHITE, 0.8))
	draw_string(UIStyle.FONT_MEDIUM, Vector2(x + 30, 31), Idioma.t(CharacterDB.display_name(character_id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UIStyle.WHITE)
	draw_string(UIStyle.FONT_REGULAR, Vector2(x, 31), Idioma.f("Nivel %d", level), HORIZONTAL_ALIGNMENT_RIGHT, right - x, 19, UIStyle.WHITE)
	if status_text != "":
		var sw := UIStyle.FONT_MEDIUM.get_string_size(Idioma.t(status_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var pill := Rect2(Vector2(s.x - sw - 34, -7), Vector2(sw + 20, 18))
		var pill_col := StatusBadges.debuff_color(statuses)
		draw_colored_polygon(UIStyle.slanted_rect(pill, 6), pill_col if pill_col.a > 0.0 else UIStyle.VIOLET)
		draw_string(UIStyle.FONT_MEDIUM, pill.position + Vector2(10, 14), Idioma.t(status_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIStyle.WHITE)

	_bar(Vector2(x, 44), right - x, "PV", pv, pv_max, UIStyle.LIME)
	_bar(Vector2(x, 72), right - x, "PM", pm, pm_max, PM_COLOR)

	# Emblema (escudo; resaltado si está en guardia).
	UIIcons.shield(self, Vector2(s.x - 34, s.y * 0.5), 34, UIStyle.LIME if guarding else Color(UIStyle.WHITE, 0.85))


func _bar(pos: Vector2, width: float, label: String, value: float, max_value: int, color: Color) -> void:
	draw_string(UIStyle.FONT_MEDIUM, pos + Vector2(0, 14), Idioma.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
	var txt := "%d / %d" % [roundi(value), max_value]
	draw_string(UIStyle.FONT_MEDIUM, pos + Vector2(0, 14), Idioma.t(txt), HORIZONTAL_ALIGNMENT_RIGHT, width, 17, UIStyle.WHITE)
	var bar := Rect2(pos + Vector2(0, 19), Vector2(width, 5))
	draw_rect(bar, Color(UIStyle.WHITE, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(value / max_value, 0.0, 1.0), bar.size.y)), color)
