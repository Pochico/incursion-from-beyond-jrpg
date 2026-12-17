@tool
class_name KeyHintButton
extends Button
## Atajo clicable: placa inclinada con la insignia de la tecla (o un icono) y el
## texto. Ej.: Ⓜ Mapa, ≡ Menú. Grande para que se pulse fácil (también táctil).

@export var key_text: String = "M":
	set(value):
		key_text = value
		_update_size()

@export var label: String = "Mapa":
	set(value):
		label = value
		_update_size()

## Si se indica (p. ej. "menu"), se dibuja este icono de UIIcons en lugar de la insignia.
@export var icon_name: String = "":
	set(value):
		icon_name = value
		_update_size()

## Numerito en la esquina (p. ej. mensajes sin leer en «Móvil»); 0 = sin él.
var badge := 0:
	set(value):
		if value != badge:
			badge = value
			queue_redraw()

const FONT_SIZE := 27
const BADGE := 38.0
const GAP := 12.0
## Placa inclinada detrás de cada atajo: más alta y ancha que el dibujo, para que
## se pulse fácil también con el dedo.
const HEIGHT := 72.0
const PAD := 26.0
const SLANT := 16.0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(style, empty)


func _ready() -> void:
	_update_size()
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _badge_width() -> float:
	if icon_name != "":
		return BADGE
	var w := UIStyle.FONT_BOLD.get_string_size(Idioma.t(key_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	return maxf(BADGE, w + 18.0)


## Button calcula su tamaño mínimo a partir de su propio texto (vacío), así que
## fijamos custom_minimum_size con el tamaño de nuestro dibujo.
func _update_size() -> void:
	var tw := UIStyle.FONT_REGULAR.get_string_size(Idioma.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	custom_minimum_size = Vector2(PAD * 2.0 + SLANT + _badge_width() + GAP + tw, HEIGHT)
	queue_redraw()


func _draw() -> void:
	var hovered := is_hovered()
	var down := is_pressed() or button_pressed
	# Placa: grafito translúcido; al pasar, borde lima; al pulsar, lima entera.
	var plate := UIStyle.slanted_rect(Rect2(Vector2.ZERO, size), SLANT)
	var fill := UIStyle.LIME if down else Color(UIStyle.GRAY_DARK, 0.92 if hovered else 0.78)
	draw_colored_polygon(plate, fill)
	UIStyle.draw_outline(self, plate, UIStyle.LIME if hovered or down else Color(UIStyle.WHITE, 0.28), 2.0)
	var color := UIStyle.INK if down else (UIStyle.LIME if hovered else UIStyle.WHITE)
	var badge_color := UIStyle.INK if down else color
	var text_ink := UIStyle.LIME if down else UIStyle.INK
	var cy := size.y * 0.5
	var x0 := PAD + SLANT * 0.5
	var bw := _badge_width()
	if icon_name != "":
		UIIcons.draw_named(self, icon_name, Vector2(x0 + bw * 0.5, cy), BADGE, badge_color)
	else:
		var sb := StyleBoxFlat.new()
		sb.bg_color = badge_color
		sb.set_corner_radius_all(int(BADGE * 0.5) if key_text.length() == 1 else 8)
		draw_style_box(sb, Rect2(Vector2(x0, cy - BADGE * 0.5), Vector2(bw, BADGE)))
		var kf := UIStyle.FONT_BOLD
		var kw := kf.get_string_size(Idioma.t(key_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string(kf, Vector2(x0 + (bw - kw) * 0.5, cy + 7.0), Idioma.t(key_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, text_ink)
	draw_string(UIStyle.FONT_REGULAR, Vector2(x0 + bw + GAP, cy + 10), Idioma.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1,
			FONT_SIZE, color)
	if badge > 0:
		_draw_badge()


## Círculo violeta con el número, montado sobre la esquina de arriba a la derecha.
func _draw_badge() -> void:
	var text := str(badge) if badge < 10 else "9+"
	var f := UIStyle.FONT_BOLD
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var r := 17.0
	var c := Vector2(size.x - SLANT * 0.5 - 6.0, 6.0)
	var w := maxf(0.0, tw + 14.0 - r * 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UIStyle.VIOLET
	sb.set_corner_radius_all(int(r))
	sb.border_color = UIStyle.WHITE
	sb.set_border_width_all(2)
	draw_style_box(sb, Rect2(c - Vector2(r + w * 0.5, r), Vector2(r * 2.0 + w, r * 2.0)))
	draw_string(f, Vector2(c.x - tw * 0.5, c.y + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UIStyle.WHITE)
