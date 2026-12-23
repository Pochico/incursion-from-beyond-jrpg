class_name SlotBanner
extends Control
## Franja del cambio de hora: una banda con «/// TARDE» que cruza la pantalla de
## derecha a izquierda. Entra rápido, se queda casi quieta para que dé tiempo a
## leerla y sale por la izquierda. La crea WorldTime al pasar de franja.

const IN_TIME := 0.32
const HOLD_TIME := 1.25
const OUT_TIME := 0.3
## Lo que se desliza el texto hacia la izquierda mientras se lee.
const DRIFT := 70.0
const BAND_H := 132.0

var _title := ""
var _subtitle := ""
var _x := 0.0       # desplazamiento de la banda (0 = en su sitio)
var _drift := 0.0   # deriva del texto mientras está quieta


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50
	visible = false


## Muestra la franja y espera a que termine.
func play(title: String, subtitle: String) -> void:
	_title = Idioma.t(title).to_upper()
	_subtitle = subtitle.to_upper()
	visible = true
	var w := maxf(size.x, 1920.0)
	_set_x(w)
	var t := create_tween()
	t.tween_method(_set_x, w, 0.0, IN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(_set_drift, 0.0, DRIFT, HOLD_TIME)
	t.tween_method(_set_x, 0.0, -w, OUT_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await t.finished
	visible = false


func _set_x(v: float) -> void:
	_x = v
	queue_redraw()


func _set_drift(v: float) -> void:
	_drift = v
	queue_redraw()


func _draw() -> void:
	var y := size.y * 0.36
	var band := UIStyle.slanted_rect(Rect2(Vector2(_x - 60.0, y), Vector2(size.x + 120.0, BAND_H)), 40)
	draw_colored_polygon(band, Color(UIStyle.INK, 0.88))
	draw_rect(Rect2(Vector2(_x - 60.0, y + BAND_H - 6.0), Vector2(size.x + 120.0, 6.0)), UIStyle.LIME)
	draw_rect(Rect2(Vector2(_x - 60.0, y), Vector2(size.x + 120.0, 2.0)), Color(UIStyle.VIOLET, 0.9))
	var font := UIStyle.FONT_HEAVY_ITALIC
	var tw := font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 78).x
	var x := _x + (size.x - tw) * 0.5 + DRIFT * 0.5 - _drift
	UIStyle.draw_spaced(self, UIStyle.FONT_BOLD_ITALIC, Vector2(x + 4.0, y + 34.0), _subtitle, 20, 4.0, UIStyle.LIME)
	draw_string(font, Vector2(x, y + 104.0), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 78, UIStyle.WHITE)
	# Marcas «///» a la izquierda del texto.
	for i in 3:
		var bx := x - 90.0 + i * 20.0
		draw_line(Vector2(bx, y + 100.0), Vector2(bx + 16.0, y + 44.0), UIStyle.LIME, 5.0, true)
