class_name SlotPicker
extends Control
## Elegir ranura de guardado (GameState.SLOTS), con el estilo de ConfirmPopup.
## Cada ranura dice qué partida tiene (fecha del juego, franja, sitio, nivel de
## Ren y cuándo se guardó) o «Vacía».
##
##   var slot: int = await SlotPicker.ask(self, "Cargar partida", true)
##   # 1..SLOTS, o 0 si se cancela.
##
## Con `only_saved`, las vacías no se pueden elegir (cargar). Esc o clic fuera = cancelar.

signal answered(slot: int)

const PANEL_SIZE := Vector2(1180, 700)
const ROW_H := 92.0

var title := ""
var only_saved := false
var _panel := Rect2()
var _buttons: Array[SlantButton] = []


static func ask(parent: Control, title_text: String, saved_only: bool) -> int:
	var p := SlotPicker.new()
	p.title = title_text
	p.only_saved = saved_only
	parent.add_child(p)
	p._build()
	return await p.answered


## «Ranura 2 · 18 NOV · Tarde · Colinas · Nv 3 · guardada el 03/12 a las 18:40» o «Ranura 2 · Vacía».
static func describe(slot: int) -> String:
	var s := GameState.slot_summary(slot)
	if s.is_empty():
		return Idioma.f("Ranura %d  ·  Vacía", slot)
	if s.get("broken", false):
		return Idioma.f("Ranura %d  ·  Partida dañada", slot)
	var d: Dictionary = s.date
	var saved := Time.get_datetime_dict_from_unix_time(int(s.saved) + Time.get_time_zone_from_system().bias * 60)
	return Idioma.f("Ranura %d  ·  %d %s  ·  %s  ·  %s  ·  Nv %d  ·  %02d/%02d %02d:%02d", [slot, d.day,
		GameState.MONTHS_SHORT[int(d.month) - 1], GameState.TIME_SLOTS[clampi(int(s.time_slot), 0, 3)].name,
		LocationDB.display_name(s.location), s.level, saved.day, saved.month, saved.hour, saved.minute])


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := get_viewport_rect().size if size == Vector2.ZERO else size
	_panel = Rect2((vs - PANEL_SIZE) * 0.5, PANEL_SIZE)
	for n in range(1, GameState.SLOTS + 1):
		var b := SlantButton.new()
		b.label = describe(n)
		b.index_label = "%02d" % n
		b.font_size = 24
		b.slant = 20
		b.position = Vector2(_panel.position.x + 50, _panel.position.y + 130 + (n - 1) * ROW_H)
		b.size = Vector2(_panel.size.x - 100, 72)
		b.custom_minimum_size = b.size
		b.disabled = only_saved and not GameState.has_save(n)
		b.pressed.connect(_answer.bind(n))
		add_child(b)
		_buttons.append(b)
	var back := SlantButton.new()
	back.label = "Volver"
	back.font_size = 24
	back.slant = 20
	back.position = Vector2(_panel.end.x - 50 - 300, _panel.end.y - 100)
	back.size = Vector2(300, 64)
	back.custom_minimum_size = back.size
	back.pressed.connect(_answer.bind(0))
	add_child(back)
	var first := _buttons.filter(func(b: SlantButton) -> bool: return not b.disabled)
	(first[0] if not first.is_empty() else back).grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func _answer(slot: int) -> void:
	if is_queued_for_deletion():
		return
	answered.emit(slot)
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _panel.has_point(event.position):
		_answer(0)
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_answer(0)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UIStyle.INK, 0.72))
	var shape := UIStyle.chamfer_rect(_panel, [0.0, 28.0, 0.0, 28.0])
	draw_colored_polygon(shape, Color(UIStyle.INK, 0.97))
	UIStyle.draw_outline(self, shape, UIStyle.LINE, 1.5)
	var p := _panel.position
	draw_colored_polygon(UIStyle.slanted_rect(Rect2(p + Vector2(48, 44), Vector2(10, 40)), 8), UIStyle.LIME)
	draw_string(UIStyle.FONT_HEAVY_ITALIC, p + Vector2(76, 78), Idioma.t(title), HORIZONTAL_ALIGNMENT_LEFT, _panel.size.x - 120, 38, UIStyle.WHITE)
	for i in 3:
		var sx := _panel.end.x - 110 + i * 16
		draw_line(Vector2(sx, p.y + 70), Vector2(sx + 14, p.y + 46), Color(UIStyle.LIME, 0.9), 3.0, true)
