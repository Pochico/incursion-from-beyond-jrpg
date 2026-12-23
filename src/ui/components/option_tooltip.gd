class_name OptionTooltip
extends Control
## Cuadro flotante con la descripción completa de una opción (ataque, habilidad,
## objeto…) encima del botón seleccionado o bajo el ratón, para que se lea
## entera aunque haya muchas opciones en la fila.
##
##   _tip = OptionTooltip.new(); add_child(_tip)
##   _tip.show_for(boton, "Puñete  5 PM", "Golpe contundente…")
##   _tip.hide()
##
## No captura el ratón. Se queda dentro de la pantalla del padre.

const WIDTH := 640.0
const PAD := Vector2(28, 20)
const TITLE_SIZE := 24
const TEXT_SIZE := 22
const GAP := 14.0

var title := ""
var text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	z_index = 50
	visible = false


## Lo pone encima de `anchor` con su título y su texto.
func show_for(anchor: Control, title_text: String, body: String) -> void:
	if body == "" or not is_instance_valid(anchor):
		hide()
		return
	title = title_text
	text = body
	var text_h := UIStyle.FONT_REGULAR.get_multiline_string_size(Idioma.t(text), HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH - PAD.x * 2, TEXT_SIZE).y
	size = Vector2(WIDTH, PAD.y * 2 + TITLE_SIZE + 12 + text_h)
	var screen := get_viewport_rect().size
	var a := anchor.get_global_rect()
	position = Vector2(clampf(a.position.x, 10.0, screen.x - WIDTH - 10.0), maxf(a.position.y - size.y - GAP, 10.0))
	visible = true
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var shape := UIStyle.chamfer_rect(r, [0.0, 18.0, 0.0, 18.0])
	draw_colored_polygon(shape, Color(UIStyle.INK, 0.96))
	UIStyle.draw_outline(self, shape, UIStyle.LIME, 1.5)
	draw_colored_polygon(UIStyle.slanted_rect(Rect2(PAD.x - 6, PAD.y + 2, 8, TITLE_SIZE), 6), UIStyle.LIME)
	draw_string(UIStyle.FONT_BOLD_ITALIC, Vector2(PAD.x + 14, PAD.y + TITLE_SIZE), Idioma.t(title), HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH - PAD.x * 2 - 14, TITLE_SIZE, UIStyle.WHITE)
	draw_multiline_string(UIStyle.FONT_REGULAR, Vector2(PAD.x, PAD.y + TITLE_SIZE + 12 + TEXT_SIZE), Idioma.t(text),
			HORIZONTAL_ALIGNMENT_LEFT, WIDTH - PAD.x * 2, TEXT_SIZE, -1, Color(UIStyle.WHITE, 0.92))
