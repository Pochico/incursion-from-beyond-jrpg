class_name CoachLine
extends Control
## Línea de ayuda fija para los pasos guiados (el primer combate y la primera vez
## en la mazmorra, ver Tutorial): un panel inclinado con una marca lima que late,
## como un Toast pero sin irse solo. `say(texto)` la cambia; `say("")` la oculta.

const FONT_SIZE := 26
var text := ""
var _font := UIStyle.FONT_MEDIUM_ITALIC
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func say(message: String) -> void:
	if message == text and visible == (message != ""):
		return
	text = message
	visible = message != ""
	if not visible:
		return
	size = Vector2(_font.get_string_size(Idioma.t(message), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 110, 56)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var shape := UIStyle.chamfer_rect(Rect2(Vector2.ZERO, size), [16.0, 0.0, 16.0, 0.0])
	draw_colored_polygon(shape, Color(UIStyle.NIGHT, 0.94))
	UIStyle.draw_outline(self, shape, Color(UIStyle.LIME, 0.6 + 0.4 * sin(_t * 4.0)), 2.0)
	draw_colored_polygon(UIStyle.slanted_rect(Rect2(Vector2(30, 13), Vector2(12, 30)), 7), UIStyle.LIME)
	draw_string(_font, Vector2(60, 37), Idioma.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, UIStyle.WHITE)
