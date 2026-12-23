@tool
class_name SlantButton
extends Button
## Botón en forma de paralelogramo, como los comandos de combate de las referencias.
##
## - Normal: panel negro con contorno blanco fino.
## - Seleccionado (foco o ratón encima): relleno lima, texto negro y sombra violeta.
## - Deshabilitado: atenuado, pero se puede seleccionar para leer su descripción.

## Texto mostrado. Se usa en lugar de `Button.text` porque el dibujo es propio.
@export var label: String = "Opción":
	set(value):
		label = value
		update_minimum_size()
		queue_redraw()

## Prefijo pequeño a la izquierda (p. ej. «01»). Vacío para ocultarlo.
@export var index_label: String = "":
	set(value):
		index_label = value
		update_minimum_size()
		queue_redraw()

## Icono de UIIcons a la izquierda del texto (p. ej. "speech", "swords", "heart").
@export var icon_name: String = "":
	set(value):
		icon_name = value
		update_minimum_size()
		queue_redraw()

## Si el texto no cabe en el ancho que le da su contenedor, se corta con «…»
## (y el botón no pide más ancho por el texto).
@export var ellipsis: bool = false:
	set(value):
		ellipsis = value
		update_minimum_size()
		queue_redraw()

## Texto de ayuda que la pantalla puede mostrar al seleccionar el botón.
@export_multiline var description: String = ""

@export var font_size: int = 32:
	set(value):
		font_size = value
		update_minimum_size()
		queue_redraw()

@export var slant: float = 22.0:
	set(value):
		slant = value
		queue_redraw()

## Estilo fino: relleno azul noche, contorno de 1,5 px y cursiva más ligera
## (opciones de diálogo). El estado seleccionado sigue siendo lima.
@export var subtle: bool = false:
	set(value):
		subtle = value
		queue_redraw()

## Si es false, pasar el ratón por encima no lo selecciona: solo el clic
## (o el teclado). Para menús en los que el hover no debe cambiar la elección.
@export var hover_focus: bool = true

## Fuerza el aspecto seleccionado (p. ej. el comando activo mientras se elige
## una de sus opciones).
@export var active: bool = false:
	set(value):
		active = value
		_animate_highlight()

## 0 = oculto (desplazado a la izquierda), 1 = visible. Útil para animar entradas.
@export_range(0.0, 1.0) var reveal: float = 1.0:
	set(value):
		reveal = value
		queue_redraw()

const PADDING := 26.0
const INDEX_GAP := 18.0

var _highlight := 0.0
var _tween: Tween


func _init() -> void:
	# El dibujo estándar de Button se sustituye por el de _draw().
	flat = true
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(style, empty)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(0, 68)


func _ready() -> void:
	focus_entered.connect(_animate_highlight)
	if not Engine.is_editor_hint():
		var born := Engine.get_process_frames()
		# El foco que se pone solo al abrir una pantalla no suena; el del jugador, sí.
		focus_entered.connect(func() -> void:
			if Engine.get_process_frames() - born > 2 and is_visible_in_tree():
				Sfx.play("ui_mover"))
		pressed.connect(func() -> void: Sfx.play("ui_aceptar"))
	focus_exited.connect(_animate_highlight)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_animate_highlight)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	toggled.connect(func(_on: bool) -> void: _animate_highlight())


func _on_mouse_entered() -> void:
	if not Engine.is_editor_hint() and hover_focus and focus_mode != Control.FOCUS_NONE and not has_focus():
		grab_focus()
	else:
		_animate_highlight()


func _is_highlighted() -> bool:
	if active:
		return true
	if toggle_mode and button_pressed:
		return true
	if focus_mode == Control.FOCUS_NONE:
		return is_hovered()
	return has_focus()


func _animate_highlight() -> void:
	if not is_inside_tree():
		return
	var target := 1.0 if _is_highlighted() else 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_highlight, _highlight, target, 0.14)


func _set_highlight(value: float) -> void:
	_highlight = value
	queue_redraw()


func _get_minimum_size() -> Vector2:
	var font := UIStyle.FONT_ITALIC
	var w := slant + PADDING * 2.0 + (font_size * 4.0 if ellipsis else font.get_string_size(Idioma.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	if index_label != "":
		w += font.get_string_size(Idioma.t(index_label), HORIZONTAL_ALIGNMENT_LEFT, -1, _index_size()).x + INDEX_GAP
	if icon_name != "":
		w += font_size + INDEX_GAP
	return Vector2(w + slant, font_size * 2.0)


func _index_size() -> int:
	return int(font_size * 0.55)


func _draw() -> void:
	var h := _highlight
	var alpha := reveal
	var shift := Vector2(lerpf(-60.0, 0.0, reveal) + 10.0 * h, 0.0)
	draw_set_transform(shift)

	var rect := Rect2(Vector2.ZERO, size)
	var shape := UIStyle.slanted_rect(rect, slant)

	# Sombra violeta desplazada cuando está seleccionado.
	if h > 0.01:
		var shadow := UIStyle.slanted_rect(Rect2(Vector2(7, 7), size), slant)
		draw_colored_polygon(shadow, Color(UIStyle.VIOLET, 0.85 * h * alpha))

	var accent := UIStyle.GRAY if disabled else UIStyle.LIME
	var base := Color(UIStyle.NIGHT, 0.9) if subtle else UIStyle.PANEL
	var fill := base.lerp(accent, h)
	if get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED:
		fill = fill.darkened(0.2)
	fill.a *= alpha
	draw_colored_polygon(shape, fill)

	var outline := UIStyle.WHITE.lerp(accent, h)
	if disabled:
		outline = Color(UIStyle.GRAY, lerpf(0.5, 1.0, h))
	outline.a *= alpha
	UIStyle.draw_outline(self, shape, outline, 1.5 if subtle else 2.0)

	# Texto
	var font := UIStyle.FONT_MEDIUM_ITALIC if subtle else UIStyle.FONT_ITALIC
	var text_color := UIStyle.WHITE.lerp(UIStyle.INK, h)
	if disabled:
		text_color = Color(UIStyle.GRAY, 1.0).lerp(UIStyle.INK, h)
	text_color.a *= alpha
	var baseline := (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var x := slant + PADDING

	if index_label != "":
		var isz := _index_size()
		var index_color := (UIStyle.GRAY if disabled else UIStyle.LIME).lerp(UIStyle.INK, h)
		index_color.a *= alpha
		draw_string(font, Vector2(x, baseline), Idioma.t(index_label), HORIZONTAL_ALIGNMENT_LEFT, -1, isz, index_color)
		x += font.get_string_size(Idioma.t(index_label), HORIZONTAL_ALIGNMENT_LEFT, -1, isz).x + INDEX_GAP

	if icon_name != "":
		UIIcons.draw_named(self, icon_name, Vector2(x + font_size * 0.5, size.y * 0.5), font_size * 1.0, text_color)
		x += font_size + INDEX_GAP

	var shown := label
	if ellipsis:
		shown = UIStyle.fit_text(Idioma.t(label), font, font_size, size.x - slant * 2.0 - PADDING - x)
	draw_string(font, Vector2(x, baseline), Idioma.t(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
	var text_end := x + font.get_string_size(Idioma.t(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

	# Marca «///» al final cuando está seleccionado (solo si cabe sin pisar el texto).
	if h > 0.01 and text_end < size.x - slant - 66.0 - 12.0:
		var stripe_color := Color(UIStyle.INK, h * alpha)
		var origin := Vector2(size.x - slant - 66.0, size.y * 0.5 + 8.0)
		UIStyle.draw_stripes(self, origin, 3, Vector2(9, 16), 5, stripe_color)

	draw_set_transform(Vector2.ZERO)
