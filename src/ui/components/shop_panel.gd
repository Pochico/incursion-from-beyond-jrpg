class_name ShopPanel
extends Control
## Tienda con el estilo del juego (como ConfirmPopup): lo que vende `shop_id`
## (ShopDB), con precio, lo que llevas (máximo ItemDB.MAX_STACK) y, si tiene,
## lo que les queda. Al comprar un arma se elige quién la lleva (`carriers`) o
## se guarda en el inventario.
##
##   await ShopPanel.open(self, "pidl")
##   await ShopPanel.open(self, "wez_delta", ["ren", "yuna", "kenji"])
##
## Esc, clic fuera o «Salir» la cierran. Se borra sola al cerrarse.

signal closed

const PANEL_SIZE := Vector2(1180, 760)
const ROW_H := 74.0

var shop_id := ""
var carriers: Array = []
var _panel := Rect2()
var _rows: Array[SlantButton] = []
var _ids: Array = []
var _info := ""
var _info_color := UIStyle.WHITE
var _pending_weapon := ""     ## arma recién comprada: ¿quién la lleva?
var _who_buttons: Array[PillButton] = []


static func open(parent: Control, id: String, who_can_carry: Array = []) -> void:
	var p := ShopPanel.new()
	p.shop_id = id
	p.carriers = who_can_carry
	parent.add_child(p)
	p._build()
	await p.closed


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := get_viewport_rect().size if size == Vector2.ZERO else size
	_panel = Rect2((vs - PANEL_SIZE) * 0.5, PANEL_SIZE)
	_ids = ShopDB.shop(shop_id).get("items", {}).keys()
	for i in _ids.size():
		var id: String = _ids[i]
		var b := SlantButton.new()
		b.subtle = true
		b.font_size = 26
		b.slant = 18
		b.position = _panel.position + Vector2(60, 170 + i * ROW_H)
		b.size = Vector2(_panel.size.x - 120, 60)
		b.custom_minimum_size = b.size
		b.pressed.connect(_buy.bind(id))
		b.focus_entered.connect(_describe.bind(id))
		b.mouse_entered.connect(_describe.bind(id))
		add_child(b)
		_rows.append(b)
	var close := SlantButton.new()
	close.label = "Salir"
	close.font_size = 26
	close.slant = 20
	close.size = Vector2(300, 64)
	close.custom_minimum_size = close.size
	close.position = Vector2(_panel.end.x - 360, _panel.end.y - 96)
	close.pressed.connect(_close)
	add_child(close)
	_refresh()
	if not _rows.is_empty():
		_rows[0].grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


## Borde de abajo de la lista (debajo van la descripción y, si toca, quién lleva el arma).
func _rows_end() -> float:
	return _panel.position.y + 170 + _ids.size() * ROW_H


func _refresh() -> void:
	for i in _ids.size():
		var id: String = _ids[i]
		var left := ShopDB.stock(shop_id, id)
		var parts: Array[String] = ["%s" % ItemDB.display_name(id), "¥ %s" % UIStyle.format_money(ShopDB.price(shop_id, id))]
		if not ItemDB.is_weapon(id):
			parts.append(Idioma.f("Llevas %d/%d", [GameState.item_count(id), ItemDB.MAX_STACK]))
		if left >= 0:
			parts.append(Idioma.f("Quedan %d", left))
		_rows[i].label = "   ·   ".join(parts)
		_rows[i].disabled = left == 0 or _pending_weapon != ""
		_rows[i].modulate.a = 0.45 if left == 0 else 1.0
	queue_redraw()


func _describe(id: String) -> void:
	if _pending_weapon != "":
		return
	_info = ItemDB.description(id)
	_info_color = UIStyle.WHITE
	queue_redraw()


func _buy(id: String) -> void:
	var problem := GameState.buy(shop_id, id)
	if problem != "":
		_info = problem
		_info_color = UIStyle.RED
	else:
		_info = Idioma.f("Compras: %s.", ItemDB.display_name(id))
		_info_color = UIStyle.LIME
		if ItemDB.is_weapon(id) and not carriers.is_empty():
			_ask_carrier(id)
	_refresh()


## Arma comprada: quién del grupo la lleva (o se guarda).
func _ask_carrier(id: String) -> void:
	_pending_weapon = id
	_info = Idioma.f("¿Quién lleva %s?", ItemDB.display_name(id).to_lower())
	_info_color = UIStyle.LIME
	var options: Array = carriers + [""]
	for i in options.size():
		var who: String = options[i]
		var b := PillButton.new()
		var current := GameState.weapon_of(who) if who != "" else ""
		b.label = (CharacterDB.display_name(who) + ((Idioma.f(" (deja %s)", ItemDB.display_name(current).to_lower())) if current != "" else "")) \
				if who != "" else "Guardarla"
		b.icon_name = ""
		b.selectable = true
		b.font_size = 24
		b.position = Vector2(_panel.position.x + 60 + (i % 3) * 360, _rows_end() + 110 + (i / 3) * 64)
		b.pressed.connect(_give.bind(who))
		add_child(b)
		_who_buttons.append(b)
	_who_buttons[0].grab_focus.call_deferred()


func _give(who: String) -> void:
	if who != "":
		GameState.equip(who, _pending_weapon)
		_info = Idioma.f("%s lleva %s.", [CharacterDB.display_name(who), ItemDB.display_name(_pending_weapon).to_lower()])
	else:
		_info = "La guardas. Se le puede dar a alguien desde Objetos, en la mazmorra."
	_info_color = UIStyle.LIME
	_pending_weapon = ""
	for b in _who_buttons:
		b.queue_free()
	_who_buttons.clear()
	_refresh()
	if not _rows.is_empty():
		_rows[0].grab_focus.call_deferred()


func _close() -> void:
	if is_queued_for_deletion() or _pending_weapon != "":
		return
	closed.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _panel.has_point(event.position):
		_close()
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UIStyle.INK, 0.72))
	var shape := UIStyle.chamfer_rect(_panel, [0.0, 28.0, 0.0, 28.0])
	draw_colored_polygon(shape, Color(UIStyle.INK, 0.97))
	UIStyle.draw_outline(self, shape, UIStyle.LINE, 1.5)
	var p := _panel.position
	draw_colored_polygon(UIStyle.slanted_rect(Rect2(p + Vector2(48, 44), Vector2(10, 40)), 8), UIStyle.LIME)
	draw_string(UIStyle.FONT_HEAVY_ITALIC, p + Vector2(76, 78), Idioma.t(ShopDB.shop(shop_id).get("name", shop_id)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 38, UIStyle.WHITE)
	draw_string(UIStyle.FONT_MEDIUM, Vector2(_panel.end.x - 360, p.y + 78), Idioma.t("¥ %s" % UIStyle.format_money(GameState.money)),
			HORIZONTAL_ALIGNMENT_RIGHT, 300, 30, UIStyle.WHITE)
	draw_string(UIStyle.FONT_REGULAR, p + Vector2(60, 134), Idioma.f("Máximo %d de cada cosa.", ItemDB.MAX_STACK),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(UIStyle.WHITE, 0.7))
	draw_multiline_string(UIStyle.FONT_REGULAR, Vector2(p.x + 60, _rows_end() + 50), Idioma.t(_info), HORIZONTAL_ALIGNMENT_LEFT,
			_panel.size.x - 120, 24, -1, _info_color)
