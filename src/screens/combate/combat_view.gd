class_name CombatView
extends Control
## Interfaz de combate (ver docs/ui/referencias/02_combate.webp).
##
## Composición (base 1920×1080):
##  - Cabecera roja con el nombre del combate; fecha y dinero arriba a la derecha.
##  - Visor grande: fondo de la ubicación, los rivales (uno a tres) con su silueta
##    de color, sus placas de PV y el medidor de Tensión. Con varios rivales, al
##    atacar o usar algo contra uno se elige a cuál.
##  - Columna derecha: minimapa y fichas del grupo.
##  - Fila de comandos (Atacar, Habilidad, Objeto, Defender, Analizar, Capturar, Huir).
##  - Fila de opciones del comando seleccionado + descripción / registro.
##  - Pantalla de estado (StatusPanel): clic en una ficha del grupo o Tab.
##
## La lógica está en Battle; esta vista solo traduce sus eventos en animaciones.
##
## Uso:
##   combat.setup("kenji")         # mientras la transición tapa la pantalla
##   combat.setup(["imp", "imp", "engendro"], "kenji")   # grupo de hasta tres
##   combat.begin()               # tras descubrirla
##   var won: bool = await combat.finished

signal finished(player_won: bool)

## TARGET: eligiendo rival con el marco lima (ver `_start_targeting`).
enum State { IDLE, COMMAND, OPTION, TARGET, ANIMATING, RESULT, STATUS }

const VIEWPORT_RECT := Rect2(10, 96, 1418, 782)
const COMMAND_Y := 898.0
const OPTION_ROW := Rect2(30, 990, 1864, 70)
const RIGHT_X := 1440.0
const COMMANDS_END_X := 1890.0   ## borde derecho de la fila de comandos (base 1920)

const COMMANDS := [
	{"id": "attack", "label": "Atacar", "icon": "swords", "desc": "Ataque básico con lo que tengas a mano."},
	{"id": "skill", "label": "Habilidad", "icon": "sparkle", "desc": "Técnicas de quien actúa. Gastan PM."},
	{"id": "item", "label": "Objeto", "icon": "flask", "desc": "Usar un objeto del inventario."},
	{"id": "defend", "label": "Defender", "icon": "shield", "desc": "Cubrirte para reducir el próximo golpe."},
	{"id": "analyze", "label": "Analizar", "icon": "antenna", "desc": "Escanear a un rival: descubre algo suyo al azar. No gasta el turno (uno por turno)."},
	{"id": "capture", "label": "Capturar", "icon": "sparkle", "desc": "Encerrar a una criatura en el capturador. Gasta su carga, salga bien o mal."},
	{"id": "flee", "label": "Huir", "icon": "run", "desc": "Abandonar el combate."},
]

var _battle: Battle
## Fondo del visor en lugar del de la ubicación (p. ej. dentro de una mazmorra). null = el de la ubicación.
var backdrop_override: Texture2D
var _actor := Battle.PLAYER       # miembro del grupo al que le toca elegir
var _state := State.IDLE
var _enemy_id := ""
## Reglas de este combate (setup): `basic_only` = solo Atacar, Defender y Huir
## (la primera incursión).
var rules: Dictionary = {}
var _scanned := false         ## el que tiene el turno ya ha usado el escáner
var _pending_item := ""       ## objeto elegido mientras se escoge sobre quién usarlo
var _pending_action := ""     ## acción elegida mientras se escoge a qué rival va
var _target_foe := ""         ## rival enmarcado mientras se elige (State.TARGET)
var _current_command := 0
var _info_text := ""
var _log_text := ""             # última acción del combate (registro)
var _result_text := ""
var _result_sub := ""       ## Línea bajo VICTORIA (dinero y EXP ganados)
var _result_levels := ""    ## Subidas de nivel, debajo
var _result_color := UIStyle.LIME
var _result_t := 0.0

var _viewport: Control
var _backdrop: LocationBackdrop
## Un sprite y una placa por puesto de rival (Battle.FOES).
var _enemies: Array[CharacterSprite] = []
var _plates: Array[EnemyPlate] = []
var _fx: Control                 # capa de efectos dentro del visor (tajos, popups)
var _minimap: MiniMap
var _cards: Array[CombatantCard] = []
var _commands: Array[SlantButton] = []
var _options: HBoxContainer
var _tip: OptionTooltip      ## descripción completa de la opción seleccionada (no cabe en la barra)
var _info: Control
var _status: StatusPanel
var _tension_shown := 0.0
var _banner_text := ""           # nombre de la habilidad en curso
var _banner_color := UIStyle.WHITE
var _banner_t := 0.0
## Primer combate guiado (Tutorial): 1 = que ataque, 2 = que pruebe a defenderse, 0 = sin guía.
var _coach_step := 0
var _coach: CoachLine
var _coach_tween: Tween


## Ancho de más sobre 1920 (pantallas alargadas): lo gana el visor.
var _extra := 0.0


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(Music.COMBAT_GROUP)   # mientras se ve, suena la música de combate
	_build()
	resized.connect(_layout)
	_layout()


## Maqueta a lo ancho: la base es 1920×1080; en pantallas más alargadas el visor
## crece y la columna derecha y la cabecera se pegan al borde.
func _layout() -> void:
	_extra = maxf(size.x - 1920.0, 0.0)
	_viewport.size = Vector2(VIEWPORT_RECT.size.x - 4 + _extra, VIEWPORT_RECT.size.y - 4)
	_minimap.position.x = RIGHT_X + _extra
	for card in _cards:
		card.position.x = RIGHT_X + _extra
	var x0 := 74.0
	var gap := 8.0
	var w := (COMMANDS_END_X + _extra - x0 - gap * (COMMANDS.size() - 1)) / COMMANDS.size()
	for i in _commands.size():
		_commands[i].position = Vector2(x0 + i * (w + gap), COMMAND_Y)
		_commands[i].size = Vector2(w, 72)
		_commands[i].custom_minimum_size = Vector2(w, 72)
	_info.size.x = OPTION_ROW.size.x + _extra
	_status.size = size
	if _battle != null:
		_layout_foes(false)
	queue_redraw()
	_info.queue_redraw()


# --- Construcción ----------------------------------------------------------------------

func _build() -> void:
	# Visor
	_viewport = Control.new()
	_viewport.position = VIEWPORT_RECT.position + Vector2(2, 2)
	_viewport.size = VIEWPORT_RECT.size - Vector2(4, 4)
	_viewport.clip_contents = true
	_viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_viewport)

	_backdrop = LocationBackdrop.new()
	_backdrop.size = _viewport.size
	_viewport.add_child(_backdrop)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)

	var shade := ColorRect.new()
	shade.color = Color(UIStyle.INK, 0.25)
	shade.size = _viewport.size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(shade)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)

	for i in Battle.MAX_FOES:
		var sprite := CharacterSprite.new()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE   # los toques los mira _gui_input
		sprite.visible = false
		_viewport.add_child(sprite)
		_enemies.append(sprite)
	for i in Battle.MAX_FOES:
		var plate := EnemyPlate.new()
		plate.position = Vector2(26, 22)
		plate.visible = false
		_viewport.add_child(plate)
		_plates.append(plate)

	_fx = Control.new()
	_fx.size = _viewport.size
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	_viewport.add_child(_fx)
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)

	# Columna derecha
	_minimap = MiniMap.new()
	_minimap.position = Vector2(RIGHT_X, 62)
	_minimap.size = Vector2(1908 - RIGHT_X, 238)
	add_child(_minimap)
	for i in 4:
		var card := CombatantCard.new()
		card.position = Vector2(RIGHT_X, 310 + i * 102)
		card.size = Vector2(1908 - RIGHT_X, 94)
		card.pressed.connect(_open_status.bind(i))
		add_child(card)
		_cards.append(card)

	# Comandos
	var x := 74.0
	var w := 296.0
	for i in COMMANDS.size():
		var b := SlantButton.new()
		b.label = COMMANDS[i].label
		b.icon_name = COMMANDS[i].icon
		b.description = COMMANDS[i].desc
		b.hover_focus = false   # El comando se elige con clic; el hover solo afecta a las opciones.
		b.font_size = 30
		b.slant = 26
		b.position = Vector2(x + i * (w + 8), COMMAND_Y)
		b.size = Vector2(w, 72)
		b.custom_minimum_size = Vector2(w, 72)
		b.focus_entered.connect(_on_command_focused.bind(i))
		b.pressed.connect(_on_command_pressed.bind(i))
		add_child(b)
		_commands.append(b)

	# Fila de opciones + descripción
	_info = Control.new()
	_info.position = OPTION_ROW.position
	_info.size = OPTION_ROW.size
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.draw.connect(_draw_info)
	add_child(_info)

	_options = HBoxContainer.new()
	_options.position = OPTION_ROW.position + Vector2(18, 10)
	_options.size = Vector2(900, 50)
	_options.add_theme_constant_override("separation", 18)
	add_child(_options)
	_tip = OptionTooltip.new()
	add_child(_tip)
	_coach = CoachLine.new()
	add_child(_coach)

	# Pantalla de estado, por encima de todo.
	_status = StatusPanel.new()
	_status.size = Vector2(1920, 1080)
	_status.closed.connect(_on_status_closed)
	add_child(_status)


# --- API ---------------------------------------------------------------------------------

const DEFAULT_ENEMY_SIZE := Vector2(560, 600)


## Prepara el combate contra `enemy_ids` (un id o una lista de hasta tres) y lo
## hace visible (sin dar el control). Con `ally_ids` (un id o hasta tres), los
## compañeros luchan junto al protagonista; `ally_skills` sustituye las del primero. `vitals`
## (Battle.party_vitals) = PV y PM con los que empieza el grupo (vacío = al
## máximo); al acabar, `party_vitals()`. `enemy_level` > 0 fija el nivel de las
## criaturas (ver ProgressionDB). `boss`: el primero es el jefe de la zona.
## Reglas (`combat_rules`): `basic_only` (sin habilidades, objetos ni analizar),
## `retreat` (retirada forzada, Battle.should_retreat) y `no_restore` (sin
## objetos que curen: se entra con lo puesto) y `ambush` (emboscada: una patrulla
## ha pillado al grupo por la espalda y los rivales actúan antes).
func setup(enemy_ids: Variant, ally_ids: Variant = "", ally_skills: Array = [], vitals: Dictionary = {},
		enemy_level: int = 0, boss: bool = false, combat_rules: Dictionary = {}) -> void:
	rules = combat_rules
	_scanned = false
	var ids: Array = enemy_ids if enemy_ids is Array else [enemy_ids]
	_enemy_id = ids[0]
	_battle = Battle.new(CharacterDB.PROTAGONIST, ids, ally_ids, ally_skills, enemy_level, boss)
	_battle.set_party_vitals(vitals, 1)
	_actor = Battle.PLAYER
	_state = State.IDLE
	_tension_shown = 0.0
	_result_text = ""
	_result_sub = ""
	_result_levels = ""
	_result_t = 0.0
	_banner_text = ""
	_log_text = ""

	_backdrop.set_location(GameState.location_id)
	if backdrop_override != null:
		_backdrop.set_texture(backdrop_override)
	_minimap.location_id = GameState.location_id
	_minimap.queue_redraw()

	_layout_foes()

	for i in _cards.size():
		_cards[i].guarding = false
		_cards[i].status_text = ""
		_cards[i].statuses = []
		_cards[i].active = false
		if i < _battle.party.size():
			var f := _battle.fighter(_battle.party[i])
			_cards[i].setup(f.id, i + 1, f)
		else:
			_cards[i].setup("", i + 1)

	for i in COMMANDS.size():
		_commands[i].modulate.a = 0.4 if _blocked(COMMANDS[i].id) else 1.0
	_build_options(0)
	var who := _foe_names()
	var verb := "te cierran" if _battle.foes.size() > 1 else "te cierra"
	if _battle.party.size() > 1:
		var names: Array = _battle.party.slice(1).map(func(w: String) -> String: return _fighter_name(w))
		var team: String = names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " y " + names.back()
		_log(Idioma.f("¡%s %s el paso! %s %s a tu lado.", [who, verb, team, "luchan" if names.size() > 1 else "lucha"]))
	elif CharacterDB.is_enemy(_enemy_id):
		_log(Idioma.f("¡%s %s el paso!", [who, verb]))
	else:
		_log(Idioma.f("¡%s acepta el duelo!", who))
	visible = true
	Sfx.play("combate_inicio", 0.0)
	queue_redraw()
	_fx.queue_redraw()


## Coloca a los rivales en fila: uno, en su sitio de siempre (`battle_rect`); dos o
## tres, más pequeños y repartidos, cada uno con su placa encima.
const FOE_SLOTS := {1: [0.56], 2: [0.3, 0.72], 3: [0.18, 0.5, 0.82]}
const FOE_SCALE := {1: 1.0, 2: 0.74, 3: 0.58}

func _layout_foes(reset: bool = true) -> void:
	var vs := _viewport.size
	var n := _battle.foes.size()
	var plate_w := 560.0 if n < 3 else 440.0
	for i in Battle.MAX_FOES:
		var sprite := _enemies[i]
		var plate := _plates[i]
		sprite.visible = i < n
		plate.visible = i < n
		if i >= n:
			continue
		var f := _battle.fighter(_battle.foes[i])
		var default_rect := Rect2(Vector2(vs.x * 0.56 - DEFAULT_ENEMY_SIZE.x * 0.5, vs.y - DEFAULT_ENEMY_SIZE.y), DEFAULT_ENEMY_SIZE)
		var rect: Rect2 = CharacterDB.get_character(f.id).get("battle_rect", default_rect)
		rect.position.x += _extra * 0.56   # el sitio de siempre, en el visor más ancho
		if n > 1:
			var s: float = FOE_SCALE[n]
			var cx: float = vs.x * FOE_SLOTS[n][i]
			rect = Rect2(Vector2(cx - rect.size.x * s * 0.5, rect.end.y - rect.size.y * s), rect.size * s)
		sprite.position = rect.position
		plate.size = Vector2(plate_w, 120)
		plate.position = Vector2(26 + i * (plate_w + 16), 22)
		if not reset:
			sprite.size = rect.size
			sprite.pivot_offset = Vector2(rect.size.x * 0.5, rect.size.y)
			continue
		sprite.size = rect.size
		sprite.pivot_offset = Vector2(rect.size.x * 0.5, rect.size.y)
		sprite.texture = CharacterDB.portrait(f.id)
		sprite.clear_statuses()
		sprite.glow_color = CharacterDB.color(f.id)
		sprite.glow_idle = 0.9
		sprite.modulate = Color.WHITE
		sprite.scale = Vector2.ONE
		plate.setup(f)
		plate.size = Vector2(plate_w, 120)
		plate.position = Vector2(26 + i * (plate_w + 16), 22)
		plate.analyzed = Bestiary.knows(f.id, "pv") if CharacterDB.is_enemy(f.id) else false
		plate.statuses = []
		plate.modulate = Color.WHITE
		plate.tag = "JEFE" if f.boss else "RIVAL"


func _foe_index(who: String) -> int:
	return maxi(Battle.FOES.find(who), 0)


func _sprite(who: String) -> CharacterSprite:
	return _enemies[_foe_index(who)]


func _plate_of(who: String) -> EnemyPlate:
	return _plates[_foe_index(who)]


## Punto del visor sobre el rival `who` (a qué altura sale un número o un efecto).
func _foe_point(who: String, y: float) -> Vector2:
	var s := _sprite(who)
	return s.position + Vector2(s.size.x * 0.5, minf(y, s.size.y * 0.45))


## «Imp», «Imp y Engendro», «Imp, Imp y Engendro».
func _foe_names() -> String:
	var names: Array = _battle.foes.map(func(w: String) -> String: return _battle.fighter(w).name)
	if names.size() == 1:
		return names[0]
	return ", ".join(names.slice(0, -1)) + " y " + names.back()


## PV y PM del grupo al terminar (ver `setup`).
func party_vitals() -> Dictionary:
	return _battle.party_vitals() if _battle else {}


## Da el control al jugador. El resultado llega por la señal `finished(player_won)`.
func begin() -> void:
	# Pequeño margen para que las pulsaciones de Enter con las que se avanzaba
	# el diálogo previo no ejecuten una acción sin querer.
	await get_tree().create_timer(0.3).timeout
	_current_command = 0
	if rules.get("ambush", false):
		_skill_banner(Idioma.t("¡Emboscada!"), UIStyle.RED)
		_log(Idioma.t("Os han pillado por la espalda: atacan ellos primero."))
		await get_tree().create_timer(0.9).timeout
		await _foes_act()
		if not _battle.is_over():
			_battle.end_round()
			var alive := _battle.alive_party()
			if not alive.is_empty():
				_actor = alive[0]
	await _prompt()


# --- Estados y entrada ---------------------------------------------------------------------

func _enter_command_state(index: int) -> void:
	_clear_target()
	for i in _battle.party.size():
		_cards[i].active = _battle.party.size() > 1 and _battle.party[i] == _actor
	_state = State.COMMAND
	_set_commands_enabled(true)
	_commands[index].grab_focus()
	_on_command_focused(index)
	_update_coach()


# --- Ayudas (Tutorial) -----------------------------------------------------------------------

## Al empezar el turno de alguien del grupo: la ficha de ayuda que toque (una).
## Tras la del combate, el primer combate va guiado (`_coach_step`).
func _tutorial_turn() -> void:
	if Tutorial.showing:
		return
	var items: bool = not _blocked("item") and _options_for("item").any(
			func(o: Dictionary) -> bool: return not o.get("disabled", false))
	var id := Tutorial.combat_next({
		"ambush": rules.get("ambush", false),
		"skills": not _blocked("skill") and not _battle.fighter(_actor).get("skills", []).is_empty(),
		"items": items,
		"statuses": _battle.fighters.values().any(func(f: Dictionary) -> bool: return not f.statuses.is_empty()),
		"analyze": not _blocked("analyze"),
		"capture": not _blocked("capture"),
	})
	if id == "":
		return
	await Tutorial.show(self, id)
	if id == "combate":
		_coach_step = 1


## Línea de guía y comando que late en el primer combate.
func _update_coach() -> void:
	if _coach_tween and _coach_tween.is_valid():
		_coach_tween.kill()
	for b in _commands:
		b.modulate = Color.WHITE
	var target := ""
	match _coach_step:
		1:
			_coach.say("Elige Atacar y, abajo, el golpe")
			target = "attack"
		2:
			_coach.say("Prueba Defender: el siguiente golpe te hará menos daño")
			target = "defend"
		_:
			_coach.say("")
	# Arriba en el centro del visor (abajo están la Tensión y el registro).
	_coach.position = Vector2(VIEWPORT_RECT.position.x + (VIEWPORT_RECT.size.x + _extra - _coach.size.x) * 0.5,
			VIEWPORT_RECT.position.y + 130)
	var i := COMMANDS.map(func(c: Dictionary) -> String: return c.id).find(target)
	if i >= 0 and _state == State.COMMAND:
		var b := _commands[i]
		_coach_tween = create_tween().set_loops()
		_coach_tween.tween_property(b, "modulate", Color(1.5, 1.5, 1.5), 0.45)
		_coach_tween.tween_property(b, "modulate", Color.WHITE, 0.45)


## Avanza la guía al hacer algo (atacar en el paso 1; cualquier cosa en el 2).
func _coach_after(action: String) -> void:
	if _coach_step == 1 and action.begins_with("attack"):
		_coach_step = 2
	elif _coach_step == 2:
		_coach_step = 0
	_coach.say("")
	if _coach_tween and _coach_tween.is_valid():
		_coach_tween.kill()
	for b in _commands:
		b.modulate = Color.WHITE


func _set_commands_enabled(on: bool) -> void:
	for b in _commands:
		b.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	for c in _options.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


func _on_command_focused(index: int) -> void:
	if not _choosing():
		return
	# Volver a la fila de comandos (con ↑ o el ratón) sale de la de opciones.
	_clear_target()
	_state = State.COMMAND
	_current_command = index
	for i in _commands.size():
		_commands[i].active = i == index
	_build_options(index)
	_set_info(COMMANDS[index].desc)


func _on_command_pressed(index: int) -> void:
	if not _choosing():
		return
	# Si el botón ya tenía el foco no llega focus_entered: se vuelve aquí a su
	# fila de opciones (si no, el toque se perdía).
	if _state != State.COMMAND or index != _current_command:
		_on_command_focused(index)
	# El comando solo abre sus opciones (queda marcado); lo que se hace se elige
	# siempre abajo, también con una sola opción, para que un toque no actúe solo.
	var first := _first_enabled_option()
	if first:
		_state = State.OPTION
		first.grab_focus()


func _first_enabled_option() -> PillButton:
	for c in _options.get_children():
		if c is PillButton and not c.disabled:
			return c
	return null


## ¿Está el comando cerrado por las reglas de este combate?
func _blocked(command_id: String) -> bool:
	if command_id == "analyze" and GameState.item_count(ItemDB.SCANNER) <= 0:
		return true   # sin escáner no se puede analizar (fase 6)
	if command_id == "capture" and (not Capture.charged() or not CharacterDB.is_enemy(_enemy_id)):
		return true   # sin capturador cargado, o contra una persona
	return rules.get("basic_only", false) and command_id in ["skill", "item", "analyze", "capture"]


## Opciones de cada comando.
func _options_for(command_id: String) -> Array:
	var p := _battle.fighter(_actor)
	if command_id == "analyze" and GameState.item_count(ItemDB.SCANNER) <= 0:
		return [{"label": "Sin escáner", "icon": "lock", "disabled": true,
			"desc": "Hace falta un escáner para analizar a las criaturas."}]
	if command_id == "capture" and not Capture.charged() and CharacterDB.is_enemy(_enemy_id):
		return [{"label": "Descargado" if Capture.has_device() else "Sin capturador", "icon": "lock", "disabled": true,
			"desc": "El capturador está descargado: hay que repararlo en casa o pedir a alguien que lo lleve a arreglar."
				if Capture.has_device() else "Hace falta un capturador. Está en algún sitio de la grieta."}]
	if _blocked(command_id):
		return [{"label": "Ahora no", "icon": "lock", "disabled": true,
			"desc": "No hay tiempo para nada más: atacar, cubrirse o huir."}]
	match command_id:
		"attack":
			var can := _battle.can_attack(_actor)
			return [{"label": p.attack, "icon": "slash", "action": "attack", "disabled": not can,
				"desc": (Idioma.f("Ataque básico: golpe físico (FUE contra RES). Daño estimado: ~%d.", _battle.attack_preview(_actor)))
					if can else "Ahora no puede dar golpes físicos."}]
		"skill":
			var opts := []
			for id: String in p.skills:
				opts.append(_skill_option(id))
			if opts.is_empty():
				opts.append({"label": "Ninguna", "icon": "lock", "disabled": true,
					"desc": Idioma.f("%s no tiene habilidades.", p.name)})
			return opts
		"item":
			var opts := []
			var can_use := _battle.can_use_items(_actor)
			for id: String in GameState.inventory:
				var n := GameState.item_count(id)
				if n <= 0 or not ItemDB.usable_in_combat(id) or (rules.get("no_restore", false) and ItemDB.restores(id)):
					continue
				opts.append({"label": "%s  ×%d" % [ItemDB.display_name(id), n], "icon": ItemDB.get_item(id).get("icon", "can"),
					"action": "item:%s" % id, "disabled": not can_use,
					"desc": ItemDB.description(id) if can_use else "Fuera del cuerpo no puede coger nada."})
			if opts.is_empty():
				opts.append({"label": "Nada", "icon": "can", "disabled": true,
					"desc": "No llevas nada que sirva en combate."})
			return opts
		"item_target":
			# Tras elegir objeto: sobre quién del grupo (en pie) se usa.
			var item_id := _pending_item
			var opts := []
			for who in _battle.alive_party():
				var f := _battle.fighter(who)
				var pm_item: bool = ItemDB.get_item(item_id).get("heal", 0) <= 0
				opts.append({"label": f.name, "icon": ItemDB.get_item(item_id).get("icon", "can"), "action": "item:%s:%s" % [item_id, who],
					"desc": "Usar %s con %s (%s)." % [ItemDB.display_name(item_id), f.name,
						(Idioma.f("%d/%d PM", [f.pm, f.pm_max])) if pm_item else (Idioma.f("%d/%d PV", [f.pv, f.pv_max]))]})
			return opts
		"defend":
			return [{"label": "Guardia", "icon": "shield", "action": "defend",
				"desc": "Te cubres: el próximo golpe del rival te hará la mitad de daño."}]
		"analyze":
			var opts := []
			for who in _battle.alive_foes():
				var f := _battle.fighter(who)
				var left := Bestiary.unknown(f.id).size() if CharacterDB.is_enemy(f.id) else (0 if _plate_of(who).analyzed else 1)
				opts.append({"label": Idioma.f("Escanear: %s", f.name), "icon": "antenna", "action": Idioma.t("analyze@") + who,
					"disabled": _scanned or left == 0,
					"desc": "Ya has usado el escáner este turno." if _scanned
						else (Idioma.f("Ya lo sabes todo de %s.", f.name)) if left == 0
						else Idioma.f("Descubre algo de %s al azar (PV, PM, naturaleza, un atributo o una habilidad). No gasta el turno.", f.name)})
			return opts
		"capture":
			var opts := []
			for who in _battle.alive_foes():
				var f := _battle.fighter(who)
				var odds := Capture.chance(f)
				opts.append({"label": "%s  %d %%" % [f.name, roundi(odds * 100)], "icon": "sparkle", "action": Idioma.t("capture@") + who,
					"disabled": odds <= 0.0,
					"desc": (Idioma.f("Probabilidad: %d %%. Cuanto más débil, más fácil. Gasta la carga del capturador aunque falle.", roundi(odds * 100)))
						if odds > 0.0 else "Es demasiado fuerte: no cabe en el capturador."})
			return opts
		"flee":
			if CharacterDB.is_enemy(_enemy_id):
				return [{"label": "Huir", "icon": "run", "action": "flee",
					"desc": "Intentas escapar de la criatura. Cuenta como derrota."}]
			return [{"label": "Rendirse", "icon": "run", "action": "flee",
				"desc": "Abandonas el duelo. Cuenta como derrota."}]
	return []


## Cambia las opciones del comando Objeto por los miembros del grupo.
func _show_item_targets() -> void:
	_tip.hide()
	for c in _options.get_children():
		c.queue_free()
	for opt in _options_for("item_target"):
		var b := PillButton.new()
		b.label = opt.label
		b.icon_name = opt.icon
		b.selectable = true
		b.description = opt.desc
		b.font_size = 24
		b.custom_minimum_size = Vector2(250, 50)
		_hook_tip(b, opt.label)
		b.pressed.connect(_execute.bind(opt.action))
		_options.add_child(b)
	_log("¿A quién?")
	_state = State.OPTION
	(_options.get_child(_options.get_child_count() - 1) as Control).grab_focus.call_deferred()


func _skill_option(id: String) -> Dictionary:
	var skill := SkillDB.get_skill(id)
	var cost := _battle.skill_cost(_actor, id)
	var tier: String = (Idioma.f(" Tier %d.", skill.tier)) if skill.get("tier", 0) > 0 else ""
	var desc := Idioma.f("%s Efecto: %s. Coste: %d PM.%s", [skill.desc, _battle.skill_summary(_actor, id), cost, tier])
	if skill.cd > 0:
		desc += Idioma.f(" Recarga: %d turnos.", skill.cd)
	var problem := _battle.skill_problem(_actor, id)
	var disabled := problem != ""
	if disabled:
		desc = "%s %s" % [problem, desc]
	return {"label": Idioma.f("%s  %d PM", [skill.name, cost]), "icon": skill.get("icon", "sparkle"),
		"action": "skill:" + id, "disabled": disabled, "desc": desc}


## Al seleccionar una opción (teclado o ratón): su descripción en la barra y,
## entera, en el cuadro flotante.
func _hook_tip(b: PillButton, title: String) -> void:
	var reveal := func() -> void:
		_set_info(b.description)
		_tip.show_for(b, title, b.description)
	b.focus_entered.connect(reveal)
	b.mouse_entered.connect(reveal)
	b.mouse_exited.connect(func() -> void:
		if not b.has_focus():
			_tip.hide())


func _build_options(index: int) -> void:
	_tip.hide()
	for c in _options.get_children():
		c.queue_free()
	for opt in _options_for(COMMANDS[index].id):
		var b := PillButton.new()
		b.label = opt.label
		b.icon_name = opt.icon
		b.selectable = true
		b.description = opt.desc
		b.disabled = opt.get("disabled", false)
		b.font_size = 24
		b.custom_minimum_size = Vector2(250, 50)
		if b.disabled:
			b.modulate.a = 0.45
		_hook_tip(b, opt.label)
		if opt.has("action"):
			b.set_meta("action", opt.action)
			b.pressed.connect(_execute.bind(opt.action))
		_options.add_child(b)


## Abre la pantalla de estado del miembro del grupo de la ficha `slot`.
## Solo mientras el jugador está eligiendo acción.
func _open_status(slot: int) -> void:
	if not _choosing():
		return
	if slot >= _battle.party.size():
		return
	_state = State.STATUS
	get_viewport().gui_release_focus()
	_set_commands_enabled(false)
	_status.open(_battle, _battle.party[slot])


func _on_status_closed() -> void:
	_enter_command_state(_current_command)


func _input(event: InputEvent) -> void:
	# Tab: estado de quien está eligiendo. En _input porque, si no, Tab lo
	# gasta antes el sistema de foco de los botones.
	if visible and _choosing() and event.is_action_pressed("ui_focus_next"):
		_open_status(_battle.party.find(_actor))
		get_viewport().set_input_as_handled()
	# Eligiendo rival: ←/→ mueven el marco, Enter confirma, Esc vuelve. Aquí
	# antes de que el foco de los botones se lleve las flechas.
	elif visible and _state == State.TARGET:
		var step := -1 if event.is_action_pressed("ui_left") else (1 if event.is_action_pressed("ui_right") else 0)
		if step != 0:
			var alive := _battle.alive_foes()
			_set_target(alive[wrapi(alive.find(_target_foe) + step, 0, alive.size())])
			Sfx.play("ui_mover")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_confirm_target()
		elif event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			Sfx.play("ui_atras")
			_cancel_target()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _state == State.OPTION and event.is_action_pressed("ui_cancel"):
		_enter_command_state(_current_command)
		get_viewport().set_input_as_handled()
	elif _state == State.RESULT and (event.is_action_pressed("ui_accept") or
			(event is InputEventMouseButton and event.pressed)):
		_state = State.IDLE
		get_viewport().set_input_as_handled()
		finished.emit(_battle.player_won())


func _gui_input(event: InputEvent) -> void:
	if _state == State.RESULT and event is InputEventMouseButton and event.pressed:
		_state = State.IDLE
		accept_event()
		finished.emit(_battle.player_won())
		return
	# Tocar a un rival lo enmarca (si no se estaba eligiendo, para atacarle) y
	# tocar al ya enmarcado confirma: nunca se actúa con un solo toque.
	if _choosing() and event is InputEventMouseButton \
			and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var who := _foe_at(event.position)
		if who == "":
			return
		accept_event()
		if _state == State.TARGET:
			if who == _target_foe:
				_confirm_target()
			else:
				_set_target(who)
		elif _battle.can_attack(_actor):
			_current_command = 0
			for i in _commands.size():
				_commands[i].active = i == 0
			_build_options(0)
			_start_targeting("attack", who)


## Rival en pie bajo el punto `p` (coordenadas de la vista), o "".
func _foe_at(p: Vector2) -> String:
	var best := ""
	for who in _battle.alive_foes():
		var r := _foe_rect(who).grow(30)
		r.position += _viewport.position
		if r.has_point(p):
			best = who   # el último de la fila manda si se solapan
	return best


# --- Ejecución de turnos ---------------------------------------------------------------------

func _execute(action: String) -> void:
	if not _choosing():
		return
	# Con el marco puesto, volver a pulsar la misma opción confirma.
	if _state == State.TARGET and action == _pending_action:
		_confirm_target()
		return
	# Objeto con más de uno en el grupo: antes, elegir sobre quién.
	var parts := action.split(":")
	if parts[0] == "item" and parts.size() == 2 and _battle.alive_party().size() > 1 and not ItemDB.is_attack(parts[1]):
		_pending_item = parts[1]
		_show_item_targets()
		return
	# Las acciones contra un rival piden a cuál con el marco (también con uno solo).
	if not action.contains("@") and _needs_foe_target(action):
		_start_targeting(action, _target_foe if _state == State.TARGET else "")
		return
	_clear_target()
	await _run_action(action)
	await _prompt()


## ¿La acción va contra un único rival? (ataque básico, habilidad «enemy», objeto de ataque)
func _needs_foe_target(action: String) -> bool:
	if action == "attack":
		return true
	if action.begins_with("skill:"):
		var skill := SkillDB.get_skill(action.substr(6))
		return skill.get("target", "") == "enemy"
	if action.begins_with("item:"):
		return ItemDB.is_attack(action.split(":")[1])
	return false


## ¿Está el jugador eligiendo qué hacer (comando, opción o rival)?
func _choosing() -> bool:
	return _state == State.COMMAND or _state == State.OPTION or _state == State.TARGET


## Pasa a elegir rival para `action`: marco lima sobre `who` (o el primero en pie
## por la izquierda). La opción elegida queda marcada abajo; se confirma tocando
## al rival enmarcado, volviendo a pulsar la opción o con Enter.
func _start_targeting(action: String, who: String = "") -> void:
	_tip.hide()
	_pending_action = action
	_state = State.TARGET
	for c in _options.get_children():
		if c.get_meta("action", "") == action:
			(c as Control).grab_focus()
	_set_target(who if who != "" else _battle.alive_foes()[0])
	if App.is_touch():
		_log("¿Contra quién? Toca al marcado para confirmar, o a otro.")
	else:
		_log("¿Contra quién? ←/→ cambia · Enter o clic confirma · Esc vuelve.")


func _set_target(who: String) -> void:
	_target_foe = who
	_highlight_foe(who)
	_fx.queue_redraw()


func _confirm_target() -> void:
	if _state == State.TARGET and _target_foe != "":
		_execute("%s@%s" % [_pending_action, _target_foe])


## Esc eligiendo rival: vuelve a la fila de opciones, con la elegida marcada.
func _cancel_target() -> void:
	_clear_target()
	_state = State.OPTION
	_set_info(COMMANDS[_current_command].desc)


func _clear_target() -> void:
	_pending_action = ""
	if _target_foe == "":
		return
	_target_foe = ""
	if _battle:
		for w in _battle.foes:
			_sprite(w).glow_idle = 0.9 if _battle.is_alive(w) else 0.0
	_fx.queue_redraw()


## Parte visible del rival `who` en el visor (sin el aire transparente de su imagen).
func _foe_rect(who: String) -> Rect2:
	var s := _sprite(who)
	var r := s.content_rect()
	return Rect2(s.position + r.position, r.size)


## Nombre de la acción para la etiqueta del marco: «Atacar», «Golpe psíquico»...
func _action_name(action: String) -> String:
	if action.begins_with("skill:"):
		return SkillDB.display_name(action.substr(6))
	if action.begins_with("item:"):
		return ItemDB.display_name(action.split(":")[1])
	return "Atacar"


## Resalta un momento al rival que se está señalando.
func _highlight_foe(who: String) -> void:
	for w in _battle.foes:
		_sprite(w).glow_idle = 1.0 if w == who else (0.9 if _battle.is_alive(w) else 0.0)
	var t := create_tween()
	_sprite(who).modulate = Color(1.5, 1.5, 1.5)
	t.tween_property(_sprite(who), "modulate", Color.WHITE, 0.25)


## Da el turno a `_actor`: si pierde el turno (aturdido, desactivado...) o tiene
## que actuar al azar (Adivinación), lo resuelve solo y pasa al siguiente.
func _prompt() -> void:
	while not _battle.is_over():
		var pre := _battle.start_turn(_actor)
		await _play_events(pre.events)
		if _battle.is_over():
			break
		if pre.skip:
			await _advance()
		elif pre.forced != "":
			await _run_action(pre.forced)
		else:
			if _battle.party.size() > 1:
				_log(Idioma.f("Turno de %s.", _fighter_name(_actor)))
			await _tutorial_turn()
			_enter_command_state(_current_command)
			return
	await _show_result()


## Ejecuta la acción de `_actor` y, si gasta el turno, pasa al siguiente.
func _run_action(action: String) -> void:
	_coach_after(action)
	_tip.hide()
	_state = State.ANIMATING
	get_viewport().gui_release_focus()
	_set_commands_enabled(false)

	var events: Array = []
	var uses_turn := true
	var target := ""
	if action.contains("@"):
		target = action.get_slice("@", 1)
		action = action.get_slice("@", 0)
	match action:
		"attack":
			events = _battle.attack(_actor, target)
		"defend":
			events = _battle.defend(_actor)
		"analyze":
			_scanned = true
			events = _battle.analyze(target)
			uses_turn = false
		"capture":
			Capture.spend()
			events = _battle.capture(_actor, target)
			for ev: Dictionary in events:
				if ev.ok:
					Capture.add(ev.enemy)
		"flee":
			events = _battle.surrender()
		_:
			if action.begins_with("item:"):
				var parts := action.split(":")
				events = _battle.use_item(_actor, parts[1], parts[2] if parts.size() > 2 else target)
			elif action.begins_with("skill:"):
				events = _battle.use_skill(_actor, action.substr(6), target)
	await _play_events(events)
	await _check_retreat()
	if not _battle.is_over() and uses_turn:
		await _advance()


## Le toca al siguiente del grupo en pie; si no queda nadie, al rival.
func _advance() -> void:
	_scanned = false
	var next := _next_actor(_actor)
	if next != "":
		_actor = next
		return
	await _foes_act()
	if _battle.is_over():
		return
	_battle.end_round()
	var alive := _battle.alive_party()
	if not alive.is_empty():
		_actor = alive[0]


## Cada rival en pie actúa por orden; la guardia dura hasta que acaban todos.
func _foes_act() -> void:
	for who in _battle.foes:
		if _battle.is_over():
			break
		if not _battle.is_alive(who):
			continue
		await get_tree().create_timer(0.35).timeout
		await _play_events(_battle.enemy_turn(who))
		await _check_retreat()


## Retirada forzada (regla `retreat`): si va demasiado mal, alguien del grupo
## (un compañero en pie, si hay) dice de irse y el combate acaba sin derrota.
func _check_retreat() -> void:
	if not rules.get("retreat", false) or _battle.is_over() or not _battle.should_retreat():
		return
	var speaker := Battle.PLAYER
	for who in _battle.alive_party():
		if who != Battle.PLAYER:
			speaker = who
			break
	await _play_events(_battle.retreat(speaker))


## ¿Ha caído todo el grupo? (DungeonScreen vuelve a la entrada.)
func party_down() -> bool:
	return _battle != null and _battle.alive_party().is_empty()


## ¿Ha acabado en retirada? (DungeonScreen saca al grupo de la mazmorra.)
func retreated() -> bool:
	return _battle != null and _battle.retreated


## Siguiente miembro del grupo en pie después de `who` en esta ronda ("" si no hay).
func _next_actor(who: String) -> String:
	var i := _battle.party.find(who)
	for j in range(i + 1, _battle.party.size()):
		if _battle.is_alive(_battle.party[j]):
			return _battle.party[j]
	return ""


func _card(who: String) -> CombatantCard:
	return _cards[maxi(_battle.party.find(who), 0)]


func _play_events(events: Array) -> void:
	for ev: Dictionary in events:
		match ev.type:
			"damage":
				if ev.get("immune", false):
					await _anim_immune(ev)
				elif ev.get("shared", false):
					await _anim_shared(ev)
				elif Battle.is_enemy(ev.target):
					await _anim_player_hits(ev)
				else:
					await _anim_enemy_hits(ev)
			"miss":
				Sfx.play("fallo")
				_log(Idioma.f("%s falla: %s no alcanza a %s.", [_fighter_name(ev.source), ev.move, _fighter_name(ev.target)]))
				_popup(ev.target, "FALLO", UIStyle.GRAY)
				await get_tree().create_timer(0.7).timeout
			"self_damage":
				var why := SkillDB.display_name(ev.skill) if ev.skill != "" else "El calor de la sobrecarga"
				_log(Idioma.f("%s: %s pierde %d PV.", [why, _fighter_name(ev.target), ev.amount]))
				_refresh_pv(ev.target)
				_popup(ev.target, str(ev.amount), Color("ff6b7d"))
				await get_tree().create_timer(0.7).timeout
			"cooldown":
				_log("%s: %s" % [SkillDB.display_name(ev.skill), (Idioma.f("%d habilidad espera un turno menos." if ev.count == 1 else "%d habilidades esperan un turno menos.", ev.count)) if ev.count > 0 else Idioma.t("no tenía nada en espera.")])
				await get_tree().create_timer(0.8).timeout
			"pm_restore":
				_log(Idioma.f("%s: %s recupera %d PM.", [SkillDB.display_name(ev.skill), _fighter_name(ev.target), ev.amount]))
				if not Battle.is_enemy(ev.target):
					_card(ev.target).animate_pm(_battle.fighter(ev.target).pm)
				Sfx.play("curacion")
				_popup(ev.target, Idioma.f("+%d PM", ev.amount), CombatantCard.PM_COLOR)
				await get_tree().create_timer(0.7).timeout
			"regen":
				_log(Idioma.f("%s: %s recupera %d PV.", [SkillDB.STATUS_NAMES.get(ev.status, ev.status), _fighter_name(ev.target), ev.amount]))
				_refresh_pv(ev.target)
				Sfx.play("curacion")
				_popup(ev.target, "+%d" % ev.amount, UIStyle.LIME)
				await get_tree().create_timer(0.6).timeout
			"cleanse":
				var names: Array = ev.statuses.map(func(s: String) -> String: return SkillDB.STATUS_NAMES.get(s, s).to_lower())
				_log(Idioma.f("%s se libra de %s.", [_fighter_name(ev.target), ", ".join(names)]) if not names.is_empty()
						else Idioma.f("%s no tenía nada que quitarse.", _fighter_name(ev.target)))
				Sfx.play("estado_bueno")
				_update_status_tags()
				await get_tree().create_timer(0.6).timeout
			"skip":
				_log(Idioma.f("%s pierde el turno (%s).", [_fighter_name(ev.target), SkillDB.STATUS_NAMES.get(ev.status, ev.status).to_lower()]))
				await get_tree().create_timer(0.8).timeout
			"random":
				_log(Idioma.f("%s se deja llevar por la intuición...", _fighter_name(ev.target)))
				await get_tree().create_timer(0.7).timeout
			"wait":
				_log(Idioma.f("%s no puede hacer nada.", _fighter_name(ev.target)))
				await get_tree().create_timer(0.7).timeout
			"heal":
				await _anim_heal(ev)
			"skill":
				await _anim_skill(ev)
			"restore":
				await _anim_restore(ev)
			"status":
				await _anim_status(ev)
			"tick":
				await _anim_tick(ev)
			"status_end":
				_log(Idioma.f("%s: %s se disipa.", [_fighter_name(ev.target), SkillDB.STATUS_NAMES.get(ev.status, ev.status)]))
				_update_status_tags()
				await get_tree().create_timer(0.6).timeout
			"defend":
				_card(ev.target).guarding = true
				Sfx.play("defensa")
				_log(Idioma.f("%s se pone en guardia.", _fighter_name(ev.target)))
				await get_tree().create_timer(0.6).timeout
			"analyze":
				# Una pieza al azar de cada uno (Bestiary); a una persona, sus PV.
				var whos: Array = [ev.target] if ev.get("target", "") != "" else _battle.alive_foes()
				Sfx.play("escaner")
				var parts: Array[String] = []
				for who: String in whos:
					var e := _battle.fighter(who)
					if not CharacterDB.is_enemy(e.id):
						_plate_of(who).analyzed = true
						parts.append(Idioma.f("%s: %d / %d PV", [e.name, e.pv, e.pv_max]))
						continue
					var piece := Bestiary.scan(e.id)
					_plate_of(who).analyzed = Bestiary.knows(e.id, "pv")
					parts.append(("%s: %s" % [e.name, Bestiary.describe(e, piece)]) if piece != ""
							else Idioma.f("%s: ya no queda nada por saber", e.name))
				_log(Idioma.t("Escáner. ") + ". ".join(parts) + ".")
				await get_tree().create_timer(0.9 + 0.4 * (whos.size() - 1)).timeout
			"capture":
				await _anim_capture(ev)
			"surrender":
				_log(Idioma.f("%s levanta las manos. Se acabó el duelo.", _pname()))
				await get_tree().create_timer(0.8).timeout
			"retreat":
				var id: String = _battle.fighter(ev.target).id
				var line := DungeonBanter.line(id, "retreat")
				Sfx.play("huida")
				_log("%s: %s" % [_fighter_name(ev.target), line] if line != "" else "El grupo se retira.")
				await get_tree().create_timer(2.2).timeout
		for who in _battle.party:
			_card(who).guarding = _battle.fighter(who).defending
		_tween_tension()


func _anim_player_hits(ev: Dictionary) -> void:
	var e := _battle.fighter(ev.target)
	var sprite := _sprite(ev.target)
	if ev.skill != "":
		_log(Idioma.f("%s recibe %d de daño.", [e.name, ev.amount]))
	else:
		_log(Idioma.f("%s usa %s. %s recibe %d de daño.", [_fighter_name(ev.source), ev.move, e.name, ev.amount]))
	# Animación del tipo de golpe sobre el rival (ver AttackFx).
	var kind := AttackFx.kind_for(ev.skill)
	_hit_sound(ev)
	var fx := AttackFx.play(_fx, _foe_point(ev.target, 260), kind)
	await get_tree().create_timer(AttackFx.DURATION[kind] * 0.6).timeout
	_flash_enemy(ev.target)
	_shake(sprite, 24.0 if kind == "mechanical" else 14.0)
	if is_instance_valid(fx):
		await fx.done
	_plate_of(ev.target).animate_pv(e.pv)
	DamagePopup.spawn(_fx, _foe_point(ev.target, 160), str(ev.amount), UIStyle.WHITE)
	await get_tree().create_timer(0.7).timeout
	if e.pv <= 0:
		await _anim_foe_down(ev.target)


## Un rival cae: se apaga y su placa se atenúa (los demás siguen).
## El capturador: un destello lima sobre la criatura; si entra, se encoge hasta
## desaparecer; si no, se sacude y se suelta.
func _anim_capture(ev: Dictionary) -> void:
	var who: String = ev.target
	var sprite := _sprite(who)
	_log(Idioma.f("%s usa el capturador con %s (%d %%)...", [_fighter_name(ev.source), _fighter_name(who), roundi(ev.chance * 100)]))
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(1.4, 1.8, 0.6), 0.25)
	t.tween_property(sprite, "modulate", Color.WHITE, 0.25)
	Sfx.play("captura")
	await t.finished
	await get_tree().create_timer(0.4).timeout
	if not ev.ok:
		Sfx.play("ui_error")
		_shake(sprite, 18.0)
		_popup(who, "SE SUELTA", UIStyle.GRAY)
		_log(Idioma.f("¡%s se suelta! El capturador se queda sin carga.", _fighter_name(who)))
		await get_tree().create_timer(0.9).timeout
		return
	var base := sprite.scale
	var t2 := create_tween().set_parallel(true)
	t2.tween_property(sprite, "scale", base * 0.05, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t2.tween_property(sprite, "modulate", Color(0.8, 1.6, 0.3, 0.0), 0.45)
	t2.tween_property(_plate_of(who), "modulate", Color(1, 1, 1, 0.35), 0.45)
	await t2.finished
	sprite.scale = base
	sprite.glow_idle = 0.0
	_popup(who, "CAPTURADO", UIStyle.LIME)
	_log(Idioma.f("¡%s capturado!", _fighter_name(who)))
	await get_tree().create_timer(0.9).timeout


func _anim_foe_down(who: String) -> void:
	_log(Idioma.f("¡%s cae!", _fighter_name(who)))
	var t := create_tween().set_parallel(true)
	t.tween_property(_sprite(who), "modulate", Color(0.25, 0.25, 0.3, 0.0), 0.5)
	t.tween_property(_plate_of(who), "modulate", Color(1, 1, 1, 0.35), 0.5)
	await t.finished
	_sprite(who).glow_idle = 0.0


## Sonido del golpe según lo que es: disparo, zarpazo, puñetazo… (SfxDB.hit_for).
func _hit_sound(ev: Dictionary) -> void:
	var nature: String = _battle.fighters.get(ev.get("source", ""), {}).get("nature", "")
	Sfx.play(SfxDB.hit_for(ev.get("skill", ""), ev.get("move", ""), nature))


func _anim_enemy_hits(ev: Dictionary) -> void:
	var e := _battle.fighter(ev.source) if Battle.is_enemy(ev.source) else _battle.enemy()
	var sprite := _sprite(ev.source)
	var extra := " (guardia)" if ev.get("guarded", false) else ""
	if ev.skill != "":
		_log(Idioma.f("%s recibe %d de daño%s.", [_fighter_name(ev.target), ev.amount, extra]))
	else:
		_log(Idioma.f("%s usa %s. %s recibe %d de daño%s.", [e.name, ev.move, _fighter_name(ev.target), ev.amount, extra]))
	# El rival se abalanza hacia la cámara.
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_QUAD)
	t.tween_property(sprite, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD)
	await get_tree().create_timer(0.12).timeout
	# Animación del tipo de golpe sobre la ficha de quien lo recibe.
	var kind := AttackFx.kind_for(ev.skill, e.get("nature", ""))
	_hit_sound(ev)
	var card := _card(ev.target)
	AttackFx.play(self, card.position + card.size * 0.5, kind, 0.3)
	_shake(self, 16.0 if kind == "mechanical" else 10.0)
	Ajustes.vibrar(120 if kind == "mechanical" else 70)
	_card(ev.target).flash(UIStyle.RED)
	_card(ev.target).animate_pv(_battle.fighter(ev.target).pv)
	DamagePopup.spawn(self, _card(ev.target).position + Vector2(_card(ev.target).size.x * 0.55, 30), str(ev.amount), Color("ff6b7d"), false)
	await get_tree().create_timer(0.75).timeout


func _anim_heal(ev: Dictionary) -> void:
	Sfx.play("curacion")
	var item_name: String = ItemDB.get_item(ev.item).get("name", "objeto")
	var pm: int = ev.get("pm", 0)
	var gain := (Idioma.f("%d PM", pm)) if pm > 0 and ev.amount <= 0 else (Idioma.f("%d PV", ev.amount))
	if not Battle.is_enemy(ev.target):
		if ev.get("source", ev.target) != ev.target:
			_log(Idioma.f("%s le da un %s a %s. Recupera %s.", [_fighter_name(ev.source), item_name, _fighter_name(ev.target), gain])
					if pm > 0 else Idioma.f("%s le da una %s a %s. Recupera %s.", [_fighter_name(ev.source), item_name, _fighter_name(ev.target), gain]))
		else:
			_log(Idioma.f("%s se toma %s. Recupera %s.", [_fighter_name(ev.target), item_name, gain]))
		var col := CombatantCard.PM_COLOR if pm > 0 else UIStyle.LIME
		_card(ev.target).flash(col)
		_card(ev.target).animate_pv(_battle.fighter(ev.target).pv)
		_card(ev.target).animate_pm(_battle.fighter(ev.target).pm)
		DamagePopup.spawn(self, _card(ev.target).position + Vector2(_card(ev.target).size.x * 0.55, 30),
				(Idioma.f("+%d PM", pm)) if pm > 0 and ev.amount <= 0 else "+%d" % ev.amount, col, false)
	else:
		var e := _battle.fighter(ev.target)
		_log(Idioma.f("%s bebe una %s. Recupera %d PV.", [e.name, item_name, ev.amount]))
		_plate_of(ev.target).animate_pv(e.pv)
		DamagePopup.spawn(_fx, _foe_point(ev.target, 160), "+%d" % ev.amount, UIStyle.LIME)
	await get_tree().create_timer(0.8).timeout


## Anuncio de una habilidad: nombre, gasto de PM y destello del color de su naturaleza.
func _anim_skill(ev: Dictionary) -> void:
	var skill := SkillDB.get_skill(ev.skill)
	var color := SkillDB.nature_color(skill.nature)
	_log(Idioma.f("%s usa %s.", [_fighter_name(ev.source), skill.name]))
	if not Battle.is_enemy(ev.source):
		_card(ev.source).animate_pm(_battle.fighter(ev.source).pm)
		_card(ev.source).flash(color)
		DamagePopup.spawn(self, _card(ev.source).position + Vector2(_card(ev.source).size.x * 0.3, 60), Idioma.f("−%d PM", ev.cost), CombatantCard.PM_COLOR, false)
	else:
		var t := create_tween()
		var sprite := _sprite(ev.source)
		sprite.modulate = Color(color.r * 1.8, color.g * 1.8, color.b * 1.8)
		t.tween_property(sprite, "modulate", Color.WHITE, 0.45)
	_skill_banner(skill.name, color)
	await get_tree().create_timer(0.6).timeout


func _anim_restore(ev: Dictionary) -> void:
	Sfx.play("curacion")
	var skill_name := SkillDB.display_name(ev.skill)
	if not Battle.is_enemy(ev.target):
		_log(Idioma.f("%s: %s recupera %d PV.", [skill_name, _fighter_name(ev.target), ev.amount]))
		_card(ev.target).flash(UIStyle.LIME)
		_card(ev.target).animate_pv(_battle.fighter(ev.target).pv)
		DamagePopup.spawn(self, _card(ev.target).position + Vector2(_card(ev.target).size.x * 0.55, 30), "+%d" % ev.amount, UIStyle.LIME, false)
	else:
		var e := _battle.fighter(ev.target)
		_log(Idioma.f("%s: %s recupera %d PV.", [skill_name, e.name, ev.amount]))
		_plate_of(ev.target).animate_pv(e.pv)
		DamagePopup.spawn(_fx, _foe_point(ev.target, 160), "+%d" % ev.amount, UIStyle.LIME)
	await get_tree().create_timer(0.8).timeout


func _anim_status(ev: Dictionary) -> void:
	var status_name: String = SkillDB.STATUS_NAMES.get(ev.status, ev.status)
	var who := _fighter_name(ev.target)
	var debuff: bool = SkillDB.status(ev.status).get("debuff", false)
	var turns := Idioma.f("%d turno" if ev.turns == 1 else "%d turnos", ev.turns)
	if ev.applied and not ev.get("immune", false):
		Sfx.play("estado_malo" if debuff else "estado_bueno")
	if ev.get("immune", false):
		_log(Idioma.f("A %s no le afecta: %s.", [who, status_name.to_lower()]))
	elif ev.applied and debuff:
		_log(Idioma.f("¡%s sufre %s durante %s! (%d %%)", [who, status_name.to_lower(), turns, roundi(ev.chance)]))
		if not Battle.is_enemy(ev.target):
			_card(ev.target).flash(UIStyle.VIOLET)
	elif ev.applied:
		_log(Idioma.f("%s: %s durante %s.", [who, status_name, turns]))
		if not Battle.is_enemy(ev.target):
			_card(ev.target).flash(UIStyle.LIME)
	else:
		_log(Idioma.f("%s resiste: %s. (%d %%)", [who, status_name.to_lower(), roundi(ev.chance)]))
	_update_status_tags()
	await get_tree().create_timer(0.8).timeout


func _anim_tick(ev: Dictionary) -> void:
	Sfx.play("estado_malo", 0.08, -4.0)
	var status_name: String = SkillDB.STATUS_NAMES.get(ev.status, ev.status)
	_log(Idioma.f("%s: %s pierde %d PV.", [status_name, _fighter_name(ev.target), ev.amount]))
	if not Battle.is_enemy(ev.target):
		_card(ev.target).flash(UIStyle.VIOLET)
		_card(ev.target).animate_pv(_battle.fighter(ev.target).pv)
		DamagePopup.spawn(self, _card(ev.target).position + Vector2(_card(ev.target).size.x * 0.55, 30), str(ev.amount), UIStyle.VIOLET, false)
	else:
		_plate_of(ev.target).animate_pv(_battle.fighter(ev.target).pv)
		DamagePopup.spawn(_fx, _foe_point(ev.target, 160), str(ev.amount), UIStyle.VIOLET)
	_update_status_tags()
	await get_tree().create_timer(0.7).timeout
	if Battle.is_enemy(ev.target) and _battle.fighter(ev.target).pv <= 0:
		await _anim_foe_down(ev.target)


## Golpe sin efecto: el objetivo está fuera de su cuerpo.
func _anim_immune(ev: Dictionary) -> void:
	_log(Idioma.f("%s atraviesa a %s sin hacerle nada.", [ev.move, _fighter_name(ev.target)]))
	_popup(ev.target, "INMUNE", UIStyle.VIOLET)
	await get_tree().create_timer(0.7).timeout


## Parte del daño que llega por Empatía.
func _anim_shared(ev: Dictionary) -> void:
	_log(Idioma.f("Empatía: %s comparte el golpe y recibe %d de daño.", [_fighter_name(ev.target), ev.amount]))
	if not Battle.is_enemy(ev.target):
		_card(ev.target).flash(UIStyle.RED)
	_refresh_pv(ev.target)
	_popup(ev.target, str(ev.amount), Color("ff6b7d"))
	await get_tree().create_timer(0.6).timeout


## Actualiza la barra de PV de `who` (ficha o placa del rival).
func _refresh_pv(who: String) -> void:
	if Battle.is_enemy(who):
		_plate_of(who).animate_pv(_battle.fighter(who).pv)
	else:
		_card(who).animate_pv(_battle.fighter(who).pv)


## Número flotante sobre `who`.
func _popup(who: String, text: String, color: Color) -> void:
	if Battle.is_enemy(who):
		DamagePopup.spawn(_fx, _foe_point(who, 160), text, color)
	else:
		DamagePopup.spawn(self, _card(who).position + Vector2(_card(who).size.x * 0.55, 30), text, color, false)


func _update_status_tags() -> void:
	for who in _battle.party:
		var parts := []
		var statuses: Dictionary = _battle.fighter(who).statuses
		for status: String in statuses:
			parts.append("%s %d" % [SkillDB.STATUS_NAMES.get(status, status).to_upper(), statuses[status].turns])
		_card(who).status_text = " · ".join(parts)
		_card(who).statuses = StatusBadges.from_fighter(_battle.fighter(who))
	for who in _battle.foes:
		_plate_of(who).statuses = StatusBadges.from_fighter(_battle.fighter(who))
		var alive := _battle.is_alive(who)
		_sprite(who).set_statuses(_battle.fighter(who).statuses.keys() if alive else [])


func _pname() -> String:
	return _battle.player().name


func _fighter_name(who: String) -> String:
	return _battle.fighters[who].name


## Nombre de la habilidad en grande sobre el visor durante un momento.
func _skill_banner(text: String, color: Color) -> void:
	_banner_text = text
	_banner_color = color
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_banner_t = v
		_fx.queue_redraw(), 0.0, 1.0, 1.1)
	t.tween_callback(func() -> void:
		_banner_text = ""
		_fx.queue_redraw())


func _show_result() -> void:
	_coach_step = 0
	_coach.say("")
	var won := _battle.player_won()
	Sfx.play("victoria" if won else ("huida" if _battle.retreated else "derrota"), 0.0)
	_result_text = "VICTORIA" if won else ("RETIRADA" if _battle.retreated else "DERROTA")
	_result_color = UIStyle.LIME if won else (UIStyle.VIOLET if _battle.retreated else UIStyle.RED)
	_result_sub = ""
	_result_levels = ""
	var gains: Array[String] = []
	var results: Array = []
	var money := _battle.reward()
	if money > 0:
		GameState.add_money(money)
		gains.append("+ ¥ %s" % UIStyle.format_money(money))
		queue_redraw()   # La cabecera muestra el dinero.
	var xp := _battle.xp_reward()
	if xp > 0:
		# Quien ha caído se lleva una parte (ProgressionDB.FALLEN_SHARE) y vuelve con 1 PV.
		results = GameState.grant_xp(_battle.standing_ids(), xp, _battle.fallen_ids())
		gains.append(Idioma.f("+ %d EXP", xp))
		_result_levels = GameState.level_up_text(results)
		for i in _battle.party.size():
			var f := _battle.fighter(_battle.party[i])
			f.level = GameState.level_of(f.id)
			_cards[i].setup(f.id, i + 1, f)
	if won:
		# Criaturas derrotadas por primera vez: salen en el móvil (Bestiary).
		var fresh: Array[String] = []
		for who in _battle.foes:
			var id: String = _battle.fighter(who).id
			if CharacterDB.is_enemy(id) and not Bestiary.is_defeated(id):
				Bestiary.on_defeated(id)
				fresh.append(CharacterDB.display_name(id))
		if not fresh.is_empty():
			gains.append(Idioma.f("Nueva en Criaturas: %s", ", ".join(fresh)))
	_result_sub = "   ·   ".join(gains)
	if won:
		var visible_foes := _battle.foes.filter(func(w: String) -> bool: return _sprite(w).modulate.a > 0.0)
		if not visible_foes.is_empty():   # un Tween sin pasos da error
			var t := create_tween().set_parallel(true)
			for who: String in visible_foes:
				t.tween_property(_sprite(who), "modulate", Color(0.35, 0.35, 0.4, 1.0), 0.5)
	_set_info("Pulsa Enter para continuar.")
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_result_t = v
		_fx.queue_redraw(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	# Quien haya subido de nivel: su pantalla (antes de poder continuar).
	await get_tree().create_timer(0.5).timeout
	await LevelUpPanel.show_in(self, results)
	_state = State.RESULT


# --- Efectos --------------------------------------------------------------------------------

func _flash_enemy(who: String) -> void:
	var t := create_tween()
	var sprite := _sprite(who)
	sprite.modulate = Color(2.2, 2.2, 2.2)
	t.tween_property(sprite, "modulate", Color.WHITE, 0.3)


func _shake(node: Control, strength: float) -> void:
	if not Ajustes.activo("temblor"):
		return
	var origin := node.position
	var t := create_tween()
	for i in 6:
		var off := Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * strength * (1.0 - i / 6.0)
		t.tween_property(node, "position", origin + off, 0.035)
	t.tween_property(node, "position", origin, 0.04)


func _tween_tension() -> void:
	create_tween().tween_method(func(v: float) -> void:
		_tension_shown = v
		_fx.queue_redraw(), _tension_shown, _battle.tension, 0.4)


## Registro del combate: se muestra en el visor y también en la barra inferior.
func _log(text: String) -> void:
	_log_text = text
	_set_info(text)
	_fx.queue_redraw()


func _set_info(text: String) -> void:
	_info_text = text
	if _info:
		_info.queue_redraw()


# --- Dibujo ------------------------------------------------------------------------------------

func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), UIStyle.INK)

	# Cabecera izquierda: barra roja, título y subtítulo.
	draw_rect(Rect2(28, 16, 12, 50), UIStyle.RED)
	var title := Idioma.f("Combate - %s", (_foe_names() if _battle != null else ""))
	draw_string(UIStyle.FONT_MEDIUM, Vector2(70, 46), Idioma.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UIStyle.WHITE)
	var sub := Idioma.f("%s / Zona: %s", [GameState.region_name, LocationDB.display_name(GameState.location_id)])
	UIStyle.draw_spaced(self, UIStyle.FONT_REGULAR, Vector2(72, 74), sub, 18, 1.5, Color(UIStyle.WHITE, 0.9))

	# Línea de marco superior con quiebros (une cabecera y columna derecha).
	var e := _extra
	draw_polyline(PackedVector2Array([
		Vector2(0, 112), Vector2(24, 88), Vector2(500, 88), Vector2(522, 70),
		Vector2(1400 + e, 70), Vector2(1430 + e, 40), Vector2(1440 + e, 40),
	]), UIStyle.LINE, 1.5, true)

	# Cabecera derecha: fecha y dinero.
	var hdr := PackedVector2Array([Vector2(1440 + e, 40), Vector2(1470 + e, 6), Vector2(1790 + e, 6), Vector2(1760 + e, 40)])
	draw_colored_polygon(hdr, Color(UIStyle.INK, 1.0))
	UIIcons.calendar(self, Vector2(1490 + e, 26), 26, UIStyle.WHITE)
	draw_string(UIStyle.FONT_MEDIUM, Vector2(1516 + e, 36), Idioma.t(GameState.weekday_short().capitalize()), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UIStyle.WHITE)
	draw_line(Vector2(1592 + e, 14), Vector2(1592 + e, 40), UIStyle.WHITE, 1.5)
	draw_string(UIStyle.FONT_MEDIUM, Vector2(1608 + e, 36), Idioma.t("¥ %s" % UIStyle.format_money(GameState.money)), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UIStyle.WHITE)
	for i in 7:
		var sx := w - 120 + i * 14
		draw_line(Vector2(sx, 40), Vector2(sx + 16, 6), UIStyle.WHITE, 2.5, true)

	# Marco del visor.
	var vp := UIStyle.chamfer_rect(Rect2(VIEWPORT_RECT.position, VIEWPORT_RECT.size + Vector2(e, 0)), [0.0, 0.0, 22.0, 0.0])
	UIStyle.draw_outline(self, vp, UIStyle.LINE, 1.5)

	# Línea de guía a la izquierda de los comandos.
	draw_line(Vector2(0, COMMAND_Y + 40), Vector2(70, COMMAND_Y + 40), UIStyle.LINE, 1.5)



## Esquinas lima alrededor de `rect` y una etiqueta encima (sin tapar las placas).
func _draw_target(rect: Rect2, label: String) -> void:
	var vs := _fx.size
	var r := rect.grow(14).intersection(Rect2(Vector2(8, 150), vs - Vector2(16, 210)))
	var col := UIStyle.LIME
	var k := minf(40.0, minf(r.size.x, r.size.y) * 0.3)
	for corner in [[r.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 0), Vector2(0, 1)],
			[r.end, Vector2(-1, 0), Vector2(0, -1)], [Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, -1)]]:
		_fx.draw_line(corner[0], corner[0] + corner[1] * k, col, 4.0)
		_fx.draw_line(corner[0], corner[0] + corner[2] * k, col, 4.0)
	var font := UIStyle.FONT_BOLD_ITALIC
	var fs := 26
	var tw := font.get_string_size(Idioma.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tag_pos := Vector2(clampf(r.get_center().x - tw * 0.5 - 24, 10, vs.x - tw - 60), maxf(r.position.y - 54, 150))
	var tag := UIStyle.slanted_rect(Rect2(tag_pos, Vector2(tw + 48, 44)), 12)
	_fx.draw_colored_polygon(tag, Color(UIStyle.INK, 0.85))
	UIStyle.draw_outline(_fx, tag, col, 1.5)
	_fx.draw_colored_polygon(UIStyle.slanted_rect(Rect2(tag_pos + Vector2(14, 10), Vector2(7, 24)), 5), UIStyle.RED)
	_fx.draw_string(font, tag_pos + Vector2(30, 32), Idioma.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIStyle.WHITE)


func _draw_info() -> void:
	var r := Rect2(Vector2.ZERO, _info.size)
	var shape := PackedVector2Array([
		Vector2(0, 16), Vector2(16, 0), Vector2(r.size.x - 22, 0), Vector2(r.size.x, 18),
		Vector2(r.size.x, r.size.y - 16), Vector2(r.size.x - 16, r.size.y), Vector2(0, r.size.y),
	])
	_info.draw_colored_polygon(shape, Color(UIStyle.INK, 0.9))
	UIStyle.draw_outline(_info, shape, UIStyle.LINE, 1.5)
	# Si las opciones ocupan más, la descripción se corre a la derecha (entera, en _tip).
	var div_x := maxf(960.0, _options.get_combined_minimum_size().x + 48.0)
	_info.draw_line(Vector2(div_x, 14), Vector2(div_x, r.size.y - 14), Color(UIStyle.WHITE, 0.6), 1.5)
	_info.draw_colored_polygon(UIStyle.slanted_rect(Rect2(div_x + 34, 22, 9, 28), 7), UIStyle.LIME)
	_info.draw_string(UIStyle.FONT_REGULAR, Vector2(div_x + 60, 44), Idioma.t(_info_text), HORIZONTAL_ALIGNMENT_LEFT,
			r.size.x - div_x - 80, 23, UIStyle.WHITE)


func _draw_fx() -> void:
	var vs := _fx.size
	# Rival elegido: esquinas lima y etiqueta con la acción (como lo de delante en la mazmorra).
	if _state == State.TARGET and _target_foe != "":
		_draw_target(_foe_rect(_target_foe), "%s  ·  %s" % [_action_name(_pending_action), _battle.fighter(_target_foe).name])
	# Medidor de Tensión (abajo a la izquierda del visor).
	var ty := vs.y - 50
	var tshape := PackedVector2Array([Vector2(0, ty), Vector2(460, ty), Vector2(508, vs.y), Vector2(0, vs.y)])
	_fx.draw_colored_polygon(tshape, Color(UIStyle.INK, 0.95))
	UIStyle.draw_outline(_fx, tshape, UIStyle.LINE, 1.5)
	_fx.draw_string(UIStyle.FONT_MEDIUM, Vector2(48, ty + 35), Idioma.t("Tensión"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UIStyle.WHITE)
	var filled := roundi(_tension_shown * 8.0)
	for i in 8:
		var col := UIStyle.MAGENTA if i < filled else Color(UIStyle.WHITE, 0.25)
		_fx.draw_colored_polygon(UIStyle.slanted_rect(Rect2(200 + i * 17, ty + 14, 12, 24), 7), col)
	_fx.draw_string(UIStyle.FONT_MEDIUM, Vector2(360, ty + 37), Idioma.t("%d %%" % roundi(_tension_shown * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UIStyle.WHITE)

	# Registro: última acción, a la derecha del medidor.
	if _log_text != "":
		var lx := 540.0
		var lshape := UIStyle.slanted_rect(Rect2(lx, ty + 6, vs.x - lx - 20, 40), 16)
		_fx.draw_colored_polygon(lshape, Color(UIStyle.INK, 0.7))
		_fx.draw_colored_polygon(UIStyle.slanted_rect(Rect2(lx + 26, ty + 14, 8, 24), 6), UIStyle.MAGENTA)
		_fx.draw_string(UIStyle.FONT_REGULAR_ITALIC, Vector2(lx + 48, ty + 34), Idioma.t(_log_text), HORIZONTAL_ALIGNMENT_LEFT,
				vs.x - lx - 90, 21, UIStyle.WHITE)

	# Nombre de la habilidad: entra deslizándose, se mantiene y se desvanece.
	if _banner_text != "":
		var bt := _banner_t
		var a := clampf(bt * 6.0, 0.0, 1.0) * clampf((1.0 - bt) * 4.0, 0.0, 1.0)
		var bf := UIStyle.FONT_HEAVY_ITALIC
		var bw := bf.get_string_size(Idioma.t(_banner_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
		var bx := vs.x - bw - 60 + (1.0 - clampf(bt * 6.0, 0.0, 1.0)) * 80
		var by := 190.0
		_fx.draw_colored_polygon(UIStyle.slanted_rect(Rect2(bx - 40, by - 50, bw + 80, 66), 22), Color(UIStyle.INK, 0.85 * a))
		_fx.draw_rect(Rect2(bx - 30, by + 16, bw + 60, 4), Color(_banner_color, a))
		_fx.draw_string(bf, Vector2(bx, by), Idioma.t(_banner_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(UIStyle.WHITE, a))
	# Banda de resultado.
	if _result_text != "":
		var p := _result_t
		var band_h := 150.0
		var y := vs.y * 0.42
		_fx.draw_rect(Rect2(0, y - band_h * 0.5 * p, vs.x, band_h * p), Color(UIStyle.INK, 0.85))
		_fx.draw_rect(Rect2(0, y + band_h * 0.5 * p, vs.x * p, 4), _result_color)
		_fx.draw_rect(Rect2(vs.x * (1.0 - p), y - band_h * 0.5 * p - 4, vs.x * p, 4), _result_color)
		var f := UIStyle.FONT_HEAVY_ITALIC
		var tw := f.get_string_size(Idioma.t(_result_text), HORIZONTAL_ALIGNMENT_LEFT, -1, 110).x
		_fx.draw_string(f, Vector2((vs.x - tw) * 0.5 + (1.0 - p) * 200, y + 40), Idioma.t(_result_text),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 110, Color(_result_color, p))
		if _result_sub != "":
			var sf := UIStyle.FONT_SEMIBOLD
			var sw := sf.get_string_size(Idioma.t(_result_sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			_fx.draw_string(sf, Vector2((vs.x - sw) * 0.5, y + band_h * 0.5 * p + 52), Idioma.t(_result_sub),
					HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(UIStyle.WHITE, p))
		if _result_levels != "":
			var lf := UIStyle.FONT_BOLD_ITALIC
			var lw := lf.get_string_size(Idioma.t(_result_levels), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
			_fx.draw_string(lf, Vector2((vs.x - lw) * 0.5, y + band_h * 0.5 * p + 98), Idioma.t(_result_levels),
					HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(UIStyle.LIME, p))
