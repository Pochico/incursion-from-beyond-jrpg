extends Node
## Estado global de la partida en curso.
##
## Región, fecha, dinero, ubicación, punto de la historia, indicadores,
## registro de acontecimientos, relaciones y ánimo (ver Social). Se guarda en una de
## las SLOTS ranuras (`save_path`); el guardado automático va a la de `save_slot`.
## Las mecánicas de naturalezas/asimilación (ver docs/diseno) vivirán en
## sistemas propios.

signal changed
## Llega un mensaje o se leen los de alguien (para el numerito del botón del móvil).
signal inbox_changed

const WEEKDAYS_SHORT := ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
const MONTHS_SHORT := ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"]

const START_REGION := "Leganés"
## Lunes: el capítulo 1 empieza con la vuelta a clase tras el verano.
const START_DATE := {"year": 2026, "month": 9, "day": 7}
## Partidas de antes de la semana de la vuelta a clase (versión 1): empezaban el
## 16 de noviembre. Al cargarlas, su día 1 pasa a ser el 8 (ver _migrate_v1).
const V1_START_DATE := {"year": 2026, "month": 11, "day": 9}
const START_MONEY := 12460

var region_name: String = START_REGION
var date: Dictionary = START_DATE.duplicate()
var money: int = START_MONEY
## Franja del día actual (índice de TIME_SLOTS).
var time_slot := 0
## Ubicación actual (ver LocationDB). Empieza en casa.
var location_id: String = LocationDB.HOME
## Relaciones: de -> a -> dimensión -> valor. Las gestiona Social.
var relations: Dictionary = {}
## Ánimo de cada personaje: id -> {id, intensity}. Lo gestiona Social.
var moods: Dictionary = {}
## Inventario del grupo: id de objeto (ItemDB) -> cantidad.
var inventory: Dictionary = START_INVENTORY.duplicate()
## Conversaciones del móvil: id del contacto -> [{from, text, time, date}], de la más antigua
## a la más reciente. Un contacto aparece en Mensajes desde su primer mensaje.
var messages: Dictionary = {}
## Progreso en cada mazmorra: id del mapa -> estado de DungeonExplorer (puertas,
## enemigos vencidos, objetos cogidos, casillas visitadas).
var dungeons: Dictionary = {}
## Nivel y experiencia de Ren y los compañeros: id -> {level, xp} (xp = la que
## lleva dentro del nivel actual). Sin entrada = nivel de su ficha, 0 EXP.
var levels: Dictionary = {}
## Atributos entrenados con actividades: id -> {atributo: puntos} (fase de preparación).
var stat_bonus: Dictionary = {}
## Quiénes entran con Ren en la grieta (elegidos antes de entrar; ChapterDB.EXPEDITION).
## Vacío = mazmorra con un compañero al azar (sin expedición).
var expedition: Array = []
## Mapa de prueba abierto desde el móvil (app «Mapa nuevo»); "" = ninguno. No se
## guarda: al salir de la mazmorra se vacía y no pasa la franja.
var dungeon_test := ""
## Criaturas capturadas que van con el grupo en esta incursión (hasta
## TeamDB.MAX_CREATURES; ver Team). Se vacía al salir.
var expedition_creatures: Array = []
## Arma que lleva cada uno: id de personaje -> id de objeto (ItemDB `weapon`).
## El arma deja de contar en el inventario mientras la lleva alguien.
var weapons: Dictionary = {}
## Existencias que quedan en las tiendas con `stock` (ShopDB): tienda -> {objeto: n}.
var shop_stock: Dictionary = {}
## Planes que propone Ren (Invites): "ren:N" -> {activity, day, slot, guests: {id: "si"}}.
var ren_plans: Dictionary = {}
## Dispositivo de captura (Capture): {charged, ready_day (reparación en marcha), by}.
var capturer: Dictionary = {"charged": false, "ready_day": 0, "by": ""}
## Criaturas capturadas, en orden: [{id, day}].
var captured: Array = []
## Lo que se sabe de cada criatura (Bestiary): id -> {defeated, revealed: [piezas]}.
var bestiary: Dictionary = {}

const START_INVENTORY := {"pochicola": 3}

## Puntos de la historia, en orden. Los diálogos comparan con `phase_at_least`.
const PHASES: Array[String] = [
	"rutina",         ## Día normal: nadie sabe nada de las criaturas.
	"incursion_1",    ## Tras la primera incursión.
	"reunion",        ## Tras la reunión del grupo en las Cloacas (ChapterDB.PLANS).
	# Resto del capítulo 1 (ver docs/diseno/capitulo_1_hoja_de_ruta.md); aún sin contenido.
	"incursion_2",    ## Tras la segunda incursión.
	"incursion_3",    ## Tras la tercera incursión.
	"grieta",         ## Han encontrado la grieta y se han asomado: preparación.
	"exploracion_1",  ## Tras la primera exploración (retirada forzada).
	"escaner",        ## Tienen el escáner; se abre el Pidl.
	"captura",        ## Tienen el dispositivo de captura.
	"jefe_1",         ## Jefe de la primera mazmorra vencido: fin del capítulo 1.
]

## Franjas del día. Las actividades (ir a clase, las camas elásticas, una
## siesta...) pasan a la siguiente; de noche a mañana cambia el día. `hour` es la
## hora con la que se ilumina el mapa (ver MapConfig.light_at).
const TIME_SLOTS := [
	{"id": "manana", "name": "Mañana", "hour": 8.0},
	{"id": "dia", "name": "Día", "hour": 13.0},
	{"id": "tarde", "name": "Tarde", "hour": 19.5},
	{"id": "noche", "name": "Noche", "hour": 23.0},
]
const WEEKDAYS_LONG := ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]

## Ranuras de guardado: user://partida_<n>.json, de 1 a SLOTS. La de antes de las
## ranuras (OLD_SAVE_PATH) pasa a la 1 la primera vez.
const SLOTS := 4
const OLD_SAVE_PATH := "user://partida.json"
## 2: semana de la vuelta a clase (start_date), vida de los demás (NpcLife).
const SAVE_VERSION := 3

## Ranura en uso: la elige el título (nueva partida, cargar) y en ella guarda todo.
var save_slot := 1

## Punto actual de la historia (uno de PHASES).
var phase: String = PHASES[0]
## Indicadores de historia: nombre -> valor (bool, número o texto).
var flags: Dictionary = {}
## Parejas: id -> id, en los dos sentidos (ver Romance). Kenji y Yuna empiezan juntos.
var partners: Dictionary = {}
## Secretos de Ren (ver Lies): [{target, events, lied, accomplices}].
var secrets: Array = []
## Qué ha pasado y quién lo sabe.
var events := EventLog.new()
## La introducción ya se ha visto (al continuar partida no se repite).
var intro_done := false
## Paso del guion en curso (ver ChapterDB). Vacío = juego libre.
var story_step := ""
## Quién está en la escena de un plan en curso (ChapterDB.PLANS), para que
## reaccionen a las opciones de Ren (Social.present). No se guarda.
var scene_cast: Array = []
## Quién debería estar en el plan en curso pero no ha venido (Tagalong): sus
## líneas no se dicen. No se guarda.
var scene_absent: Array = []

## Primera incursión (suceso `incursion_1` de ChapterDB.BEATS): aparece una de
## estas criaturas, elegida al azar al empezar cada partida.
const INCURSION_ENEMIES: Array[String] = ["tiranosaurio", "oni"]

var incursion_enemy := ""
var incursion_done := false
## El primer combate contra una criatura se hace con un compañero.
var first_creature_fight_done := false
## Gente que Ren va conociendo: id -> "presentado" | "amigo" (ver Acquaintance).
var acquaintance: Dictionary = {}
## Día 1 de esta partida (las de antes de la vuelta a clase empiezan en otra fecha).
var start_date: Dictionary = START_DATE.duplicate()
## Vida de los demás sin Ren (NpcLife): quién conoce a quién («a|b» -> día en que
## se conocieron), los planes que hacen entre ellos y quién está peleado.
var npc_known: Dictionary = {}
var outings: Array = []
var feuds: Dictionary = {}
## Lo accesible que es cada uno en esta partida (Acquaintance.gate): id ->
## {numero, pareja}, la ficha `access` movida un poco al azar al empezar.
var gates: Dictionary = {}
## Líos a espaldas de una pareja (Fidelity): [{who, with, partner, day}].
var affairs: Array = []


func _ready() -> void:
	_migrate_old_save()
	relations = Social.initial_relations()
	moods = Social.initial_moods()
	_reset_incursion()


func new_game() -> void:
	Schedule.reset()
	region_name = START_REGION
	start_date = START_DATE.duplicate()
	date = START_DATE.duplicate()
	money = START_MONEY
	time_slot = 0
	location_id = LocationDB.HOME
	relations = Social.initial_relations()
	moods = Social.initial_moods()
	inventory = START_INVENTORY.duplicate()
	messages = {}
	dungeons = {}
	levels = {}
	stat_bonus = {}
	expedition = []
	expedition_creatures = []
	weapons = {}
	shop_stock = {}
	ren_plans = {}
	capturer = {"charged": false, "ready_day": 0, "by": ""}
	captured = []
	bestiary = {}
	phase = PHASES[0]
	flags = {}
	partners = Romance.START_PARTNERS.duplicate()
	secrets = []
	events = EventLog.new()
	# Kenji y Yuna ya salen al empezar: lo sabe todo el que los conoce.
	for a: String in partners:
		if a < partners[a]:
			RelationEvents.record_couple(a, partners[a], CharacterDB.with_profile())
	acquaintance = {}
	npc_known = NpcLife.initial_known()
	outings = []
	feuds = {}
	gates = {}
	affairs = []
	intro_done = false
	story_step = ChapterDB.FIRST_STEP
	_reset_incursion()
	changed.emit()


func _reset_incursion() -> void:
	incursion_enemy = INCURSION_ENEMIES.pick_random()
	incursion_done = false
	first_creature_fight_done = false


func set_location(id: String) -> void:
	location_id = id
	changed.emit()


func item_count(item_id: String) -> int:
	return inventory.get(item_id, 0)


## Añade hasta `count` sin pasar de ItemDB.MAX_STACK. Devuelve cuántos caben.
func add_item(item_id: String, count: int = 1) -> int:
	var added := clampi(ItemDB.MAX_STACK - item_count(item_id), 0, count)
	inventory[item_id] = item_count(item_id) + added
	changed.emit()
	return added


## ¿Cabe uno más de `item_id`?
func has_room(item_id: String) -> bool:
	return item_count(item_id) < ItemDB.MAX_STACK


# --- Tiendas y armas (ShopDB) ----------------------------------------------------------

## Compra uno de `item_id` en `shop_id`: "" si va bien, o el motivo si no se puede.
func buy(shop_id: String, item_id: String) -> String:
	var price := ShopDB.price(shop_id, item_id)
	var left := ShopDB.stock(shop_id, item_id)
	if left == 0:
		return "No les quedan."
	if money < price:
		return "No te llega el dinero."
	if not has_room(item_id):
		return Idioma.f("No puedes llevar más (máximo %d).", ItemDB.MAX_STACK)
	money -= price
	add_item(item_id)
	if left > 0:
		shop_stock.get_or_add(shop_id, {})[item_id] = left - 1
	changed.emit()
	return ""


## Arma que lleva `who` ("" si ninguna).
func weapon_of(who: String) -> String:
	return weapons.get(who, "")


## `who` coge `item_id` del inventario (el arma que llevaba vuelve al inventario).
## Con `item_id` vacío, la suelta.
func equip(who: String, item_id: String) -> void:
	var old := weapon_of(who)
	if old != "":
		inventory[old] = item_count(old) + 1
		weapons.erase(who)
	if item_id != "" and use_item(item_id):
		weapons[who] = item_id
	changed.emit()


# --- Niveles y experiencia (fórmulas en ProgressionDB) -------------------------------

## Quiénes suben de nivel: Ren y los compañeros que pueden luchar con él.
static func levelled_ids() -> Array[String]:
	var out: Array[String] = [CharacterDB.PROTAGONIST]
	out.append_array(CharacterDB.COMPANIONS)
	return out


func level_of(id: String) -> int:
	if levels.has(id):
		return levels[id].level
	return maxi(int(CharacterDB.get_character(id).get("combat", {}).get("level", 1)), 1)


func xp_of(id: String) -> int:
	return levels.get(id, {}).get("xp", 0)


## Suma EXP a `id` y sube los niveles que toque. Devuelve {id, xp, from, to}
## y, si sube, `before` y `after` (combat_stats de antes y de después, para la
## pantalla de subida de nivel, LevelUpPanel).
func add_xp(id: String, amount: int) -> Dictionary:
	var from := level_of(id)
	var before := combat_stats(id)
	var lv := from
	var xp := xp_of(id) + maxi(amount, 0)
	var gains: Dictionary = levels.get(id, {}).get("gains", {})
	var random_growth: bool = str(CharacterDB.get_character(id).get("combat", {}).get("growth", "")) == ProgressionDB.RANDOM_GROWTH
	while lv < ProgressionDB.MAX_LEVEL and xp >= ProgressionDB.xp_to_next(lv):
		xp -= ProgressionDB.xp_to_next(lv)
		lv += 1
		if random_growth:
			_roll_gains(id, gains)
	if lv >= ProgressionDB.MAX_LEVEL:
		xp = 0
	levels[id] = {"level": lv, "xp": xp, "gains": gains}
	changed.emit()
	var out := {"id": id, "xp": amount, "from": from, "to": lv}
	if lv > from:
		out.before = before
		out.after = combat_stats(id)
	return out


## Atributos de combate de `id` a su nivel (con los puntos al azar y los
## entrenados) y sus PV y PM máximos: {"FUE": 12, ..., "PV": 80, "PM": 30}.
## Lo mismo que calcula Battle al crear al luchador (sin el arma).
func combat_stats(id: String) -> Dictionary:
	var c: Dictionary = CharacterDB.get_character(id).get("combat", {})
	var level := level_of(id)
	var stats := ProgressionDB.stats_at(c.get("stats", {}), level, c.get("growth"))
	var extra := stat_extras(id)
	for attr: String in extra:
		stats[attr] = int(stats.get(attr, 0)) + int(extra[attr])
	stats["PV"] = SkillDB.pv_max(level, stats.get("RES", 10))
	stats["PM"] = SkillDB.pm_max(level, stats.get("INT", 10), stats.get("VOL", 10))
	return stats


## Subida de nivel de quien crece al azar (Ren): RANDOM_GAINS_PER_LEVEL puntos
## en atributos distintos, elegidos al azar.
func _roll_gains(id: String, gains: Dictionary) -> void:
	var attrs: Array = CharacterDB.get_character(id).get("combat", {}).get("stats", {}).keys()
	attrs.shuffle()
	for attr: String in attrs.slice(0, ProgressionDB.RANDOM_GAINS_PER_LEVEL):
		gains[attr] = int(gains.get(attr, 0)) + 1


## Puntos de atributo que no salen de la fórmula: los de subir al azar y los entrenados.
func stat_extras(id: String) -> Dictionary:
	var out: Dictionary = levels.get(id, {}).get("gains", {}).duplicate()
	var trained: Dictionary = stat_bonus.get(id, {})
	for attr: String in trained:
		out[attr] = int(out.get(attr, 0)) + int(trained[attr])
	return out


## Sube a `id` justo al nivel siguiente (la primera incursión).
func level_up(id: String) -> Dictionary:
	return add_xp(id, ProgressionDB.xp_to_next(level_of(id)) - xp_of(id))


## Reparte `amount` a quienes participan (`ids`), FALLEN_SHARE a los que han
## caído (`fallen`) y a los que no estaban su parte según su afecto por Ren
## (ProgressionDB.bench_share). Devuelve los resultados (add_xp), participantes primero.
func grant_xp(ids: Array, amount: int, fallen: Array = []) -> Array:
	var out: Array = []
	for id: String in ids:
		if id in levelled_ids():
			out.append(add_xp(id, amount))
	for id: String in fallen:
		if id in levelled_ids():
			out.append(add_xp(id, roundi(amount * ProgressionDB.FALLEN_SHARE)))
	for id: String in levelled_ids():
		var share := roundi(amount * ProgressionDB.bench_share(id))
		if not id in ids and not id in fallen and share > 0:
			out.append(add_xp(id, share))
	return out


## Texto de las subidas de nivel de unos resultados de grant_xp ("" si no hay).
static func level_up_text(results: Array) -> String:
	var parts: Array[String] = []
	for r: Dictionary in results:
		if r.to > r.from:
			parts.append(Idioma.f("¡%s sube al nivel %d!", [CharacterDB.display_name(r.id), r.to]))
	return "  ".join(parts)


## Estado guardado de la mazmorra `map_id` (se crea vacío; se modifica en sitio).
func dungeon_state(map_id: String) -> Dictionary:
	if not dungeons.has(map_id):
		dungeons[map_id] = {}
	return dungeons[map_id]


func use_item(item_id: String) -> bool:
	if item_count(item_id) <= 0:
		return false
	inventory[item_id] = item_count(item_id) - 1
	return true


## Abre una caja del inventario (ItemDB `loot`): se gasta y da lo que trae.
## Devuelve lo conseguido como texto («Pilas, Pochicola ×2»),
## o "" si no había caja.
func open_box(item_id: String) -> String:
	if not ItemDB.is_box(item_id) or not use_item(item_id):
		return ""
	var got: Array[String] = []
	var contents: Array = ItemDB.get_item(item_id).get("loot_always", []).duplicate()
	var rolled := ItemDB.roll_loot(item_id)
	if not rolled.is_empty():
		contents.append([rolled.item, rolled.count])
	for e: Array in contents:
		var id: String = e[0]
		var n: int = e[1]
		if id == "money":
			add_money(n)
			got.append("¥ %d" % n)
		else:
			add_item(id, n)
			got.append(ItemDB.display_name(id) + (" ×%d" % n if n > 1 else ""))
	changed.emit()
	return ", ".join(got)


# --- Móvil ------------------------------------------------------------------------

## Añade un mensaje a la conversación con `contact` (`from` = quien lo escribe).
func add_money(amount: int) -> void:
	money += amount
	changed.emit()


func add_message(contact: String, from: String, text: String) -> void:
	# Quien no tiene el número de Ren no le escribe (ver Acquaintance).
	if not Acquaintance.is_friend(contact):
		return
	var t := Time.get_time_dict_from_system()
	if not messages.has(contact):
		messages[contact] = []
	var mine := from == CharacterDB.PROTAGONIST
	messages[contact].append({"from": from, "text": text,
		"time": "%02d:%02d" % [t.hour, t.minute], "date": date.duplicate(), "read": mine})
	if not mine:
		Sfx.play("movil_mensaje", 0.02)   # el aviso del móvil (varios a la vez suenan una vez)
		inbox_changed.emit()


## ¿Tiene `contact` mensajes sin leer? (Los de partidas de antes cuentan como leídos.)
func unread(contact: String) -> int:
	var n := 0
	for m: Dictionary in messages.get(contact, []):
		if not m.get("read", true):
			n += 1
	return n


## Cuántas personas han escrito algo que Ren no ha leído (el numerito del móvil).
func unread_contacts() -> int:
	var n := 0
	for contact: String in messages:
		if unread(contact) > 0:
			n += 1
	return n


## Ren abre la conversación con `contact`: todo leído.
func mark_read(contact: String) -> void:
	if unread(contact) == 0:
		return
	for m: Dictionary in messages[contact]:
		m.read = true
	inbox_changed.emit()


## Contactos con conversación, de la más reciente a la más antigua.
func conversations() -> Array[String]:
	var out: Array[String] = []
	out.assign(messages.keys())
	out.sort_custom(func(a: String, b: String) -> bool:
		return _last_stamp(a) > _last_stamp(b))
	return out


func _last_stamp(contact: String) -> String:
	var list: Array = messages.get(contact, [])
	if list.is_empty():
		return ""
	var m: Dictionary = list.back()
	var d: Dictionary = m.date
	return "%04d%02d%02d%s" % [int(d.year), int(d.month), int(d.day), m.time]


# --- Historia ---------------------------------------------------------------------

func set_phase(id: String) -> void:
	assert(id in PHASES, "Fase desconocida: %s" % id)
	phase = id
	set_flag(PHASE_DAY + id, day_number())   # para los sucesos «N días después» (StoryBeats)
	changed.emit()


func phase_at_least(id: String) -> bool:
	return PHASES.find(phase) >= PHASES.find(id)


func set_flag(id: String, value: Variant = true) -> void:
	flags[id] = value


## `dia_N` no se guarda: es true si hoy es el día N de la partida (dia_1 = el
## primer lunes, la vuelta a clase). Sirve en las reglas: «# cuando: hablar, flag dia_9». (Si hay
## un indicador guardado con ese nombre, manda él: así lo simula el editor web.)
func get_flag(id: String, default: Variant = false) -> Variant:
	if not flags.has(id) and id.begins_with(DAY_FLAG) and id.substr(DAY_FLAG.length()).is_valid_int():
		return day_number() == int(id.substr(DAY_FLAG.length()))
	return flags.get(id, default)


const DAY_FLAG := "dia_"
## Flag con el día en que empezó cada fase: «fase_dia:reunion» = 9.
const PHASE_DAY := "fase_dia:"


## Día de la partida: 1 el primer día (start_date), 2 el siguiente...
func day_number() -> int:
	return roundi((_date_to_unix(date) - _date_to_unix(start_date)) / 86400.0) + 1


## Atajo para registrar acontecimientos (ver EventLog.record).
func record(kind: String, actor: String, target: String = "", data: Dictionary = {},
		witnesses: Array = [], id: String = "") -> String:
	return events.record(kind, actor, target, data, witnesses, id)


# --- Guardado ---------------------------------------------------------------------

func save_path(slot: int = 0) -> String:
	return "user://partida_%d.json" % (slot if slot > 0 else save_slot)


## ¿Hay partida en `slot` (0 = la ranura en uso)?
func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(save_path(slot))


func any_save() -> bool:
	for n in range(1, SLOTS + 1):
		if has_save(n):
			return true
	return false


## La ranura guardada más recientemente (0 si no hay ninguna).
func latest_slot() -> int:
	var best := 0
	var best_t := -1
	for n in range(1, SLOTS + 1):
		if has_save(n):
			var t := FileAccess.get_modified_time(save_path(n))
			if t > best_t:
				best = n
				best_t = t
	return best


## Resumen de la ranura para la lista del título ({} si está vacía):
## {slot, date, time_slot, location, phase, level, money, saved (unix)}.
func slot_summary(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path(slot)))
	if not data is Dictionary:
		return {"slot": slot, "broken": true}
	var lv: Dictionary = data.get("levels", {}).get(CharacterDB.PROTAGONIST, {})
	return {"slot": slot, "date": _ints(data.get("date", START_DATE)), "time_slot": int(data.get("time_slot", 0)),
		"location": data.get("location", LocationDB.HOME), "phase": data.get("phase", PHASES[0]),
		"level": int(lv.get("level", 1)), "money": int(data.get("money", START_MONEY)),
		"saved": FileAccess.get_modified_time(save_path(slot))}


func delete_slot(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path(slot)))


## La partida de antes de las ranuras pasa a la ranura 1 (si está libre).
func _migrate_old_save() -> void:
	if not FileAccess.file_exists(OLD_SAVE_PATH):
		return
	if not has_save(1):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(OLD_SAVE_PATH), ProjectSettings.globalize_path(save_path(1)))


func save_game() -> void:
	var data := to_dict()
	var f := FileAccess.open(save_path(), FileAccess.WRITE)
	if f == null:
		push_error("No se pudo guardar la partida: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data, "\t"))


## Copia en memoria de la partida, para volver a ella con `restore` (el «Atrás» de
## las conversaciones deshace así lo que cambió después: ánimo, relaciones, indicadores…).
func snapshot() -> Dictionary:
	var snap := to_dict().duplicate(true)
	snap["scene_cast"] = scene_cast.duplicate()
	snap["scene_absent"] = scene_absent.duplicate()
	return snap


func restore(snap: Dictionary) -> void:
	var d: Dictionary = snap.duplicate(true)
	Schedule.reset()
	region_name = d.region
	date = d.date
	time_slot = d.time_slot
	money = d.money
	location_id = d.location
	inventory = d.inventory
	messages = d.messages
	dungeons = d.dungeons
	levels = d.levels
	stat_bonus = d.stat_bonus
	expedition = d.expedition
	weapons = d.weapons
	shop_stock = d.shop_stock
	ren_plans = d.ren_plans
	capturer = d.capturer
	captured = d.captured
	bestiary = d.bestiary
	expedition_creatures = d.expedition_creatures
	relations = d.relations
	moods = d.moods
	phase = d.phase
	flags = d.flags
	partners = d.partners
	secrets = d.secrets
	events = EventLog.from_dict(d.events)
	intro_done = d.intro_done
	story_step = d.story_step
	incursion_enemy = d.incursion.enemy
	incursion_done = d.incursion.done
	first_creature_fight_done = d.incursion.first_creature_fight_done
	acquaintance = d.acquaintance
	start_date = d.start_date
	npc_known = d.npc_known
	outings = d.outings
	feuds = d.feuds
	gates = d.gates
	affairs = d.affairs
	scene_cast = d.get("scene_cast", scene_cast)
	scene_absent = d.get("scene_absent", scene_absent)
	changed.emit()


## La partida como diccionario (lo que se guarda en la ranura).
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"region": region_name, "date": date, "time_slot": time_slot, "money": money,
		"location": location_id, "inventory": inventory, "messages": messages, "dungeons": dungeons,
		"levels": levels, "stat_bonus": stat_bonus, "expedition": expedition, "weapons": weapons, "shop_stock": shop_stock, "ren_plans": ren_plans,
		"capturer": capturer, "captured": captured, "bestiary": bestiary,
		"expedition_creatures": expedition_creatures,
		"relations": relations, "moods": moods,
		"phase": phase, "flags": flags, "partners": partners, "secrets": secrets, "events": events.to_dict(), "intro_done": intro_done,
		"story_step": story_step,
		"incursion": {"enemy": incursion_enemy, "done": incursion_done,
			"first_creature_fight_done": first_creature_fight_done},
		"acquaintance": acquaintance,
		"start_date": start_date,
		"npc_known": npc_known, "outings": outings, "feuds": feuds,
		"gates": gates, "affairs": affairs,
	}


## Carga la partida de `slot` (0 = la ranura en uso), que pasa a ser la ranura en uso.
func load_game(slot: int = 0) -> bool:
	Schedule.reset()
	if slot > 0:
		save_slot = slot
	if not has_save():
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path()))
	if not data is Dictionary:
		push_error("Partida guardada ilegible: %s" % save_path())
		return false
	new_game()
	# JSON devuelve todos los números como float: se convierten a int.
	region_name = data.get("region", START_REGION)
	date = _ints(data.get("date", START_DATE))
	time_slot = int(data.get("time_slot", 0))
	money = int(data.get("money", START_MONEY))
	location_id = data.get("location", LocationDB.HOME)
	if LocationDB.get_location(location_id).is_empty():
		location_id = LocationDB.HOME   # ubicación borrada o renombrada en el editor del mapa
	relations = data.get("relations", relations)
	moods = data.get("moods", moods)
	inventory = _ints(data.get("inventory", START_INVENTORY))
	inventory.erase("resonador")   # partidas de antes del escáner (fase 6): se consigue en la grieta
	messages = data.get("messages", {})
	dungeons = data.get("dungeons", {})
	levels = {}
	for id: String in data.get("levels", {}):
		var v: Dictionary = data.levels[id]
		levels[id] = {"level": int(v.get("level", 1)), "xp": int(v.get("xp", 0)), "gains": _ints(v.get("gains", {}))}
	stat_bonus = {}
	for id: String in data.get("stat_bonus", {}):
		stat_bonus[id] = _ints(data.stat_bonus[id])
	expedition = data.get("expedition", [])
	expedition_creatures = data.get("expedition_creatures", [])
	weapons = data.get("weapons", {})
	shop_stock = {}
	for shop_id: String in data.get("shop_stock", {}):
		shop_stock[shop_id] = _ints(data.shop_stock[shop_id])
	ren_plans = {}
	var rp: Dictionary = data.get("ren_plans", {})
	for id: String in rp:
		var p: Dictionary = rp[id]
		ren_plans[id] = {"activity": p.activity, "day": int(p.day), "slot": p.slot, "guests": p.get("guests", {})}
	var cap: Dictionary = data.get("capturer", {})
	capturer = {"charged": cap.get("charged", false), "ready_day": int(cap.get("ready_day", 0)), "by": cap.get("by", "")}
	captured = []
	for c: Dictionary in data.get("captured", []):
		captured.append({"id": c.get("id", ""), "day": int(c.get("day", 0))})
	bestiary = {}
	var bd: Dictionary = data.get("bestiary", {})
	for id: String in bd:
		bestiary[id] = {"defeated": bool(bd[id].get("defeated", false)), "revealed": (bd[id].get("revealed", []) as Array).duplicate()}
	phase = data.get("phase", PHASES[0])
	flags = data.get("flags", {})
	partners = data.get("partners", partners)
	secrets = data.get("secrets", [])
	events = EventLog.from_dict(data.get("events", {}))
	intro_done = data.get("intro_done", false)
	story_step = data.get("story_step", "")
	var inc: Dictionary = data.get("incursion", {})
	incursion_enemy = inc.get("enemy", incursion_enemy)
	incursion_done = inc.get("done", false)
	first_creature_fight_done = inc.get("first_creature_fight_done", false)
	acquaintance = data.get("acquaintance", {})
	start_date = _ints(data.get("start_date", START_DATE))
	npc_known = data.get("npc_known", npc_known)
	outings = data.get("outings", [])
	for o: Dictionary in outings:
		o.day = int(o.day)
	feuds = data.get("feuds", {})
	gates = data.get("gates", {})
	affairs = data.get("affairs", [])
	for a: Dictionary in affairs:
		a.day = int(a.day)
	if int(data.get("version", 1)) < 2:
		_migrate_v1()
	if int(data.get("version", 1)) < 3:
		_migrate_v2()
	changed.emit()
	return true


## Partida de antes de la semana de la vuelta a clase: sus días pasan a contar
## desde una semana antes (su primer día es ahora el 8) y lo que guarda números de
## día se corre 7. Yuna ya era amiga y todos se conocían entre ellos.
func _migrate_v1() -> void:
	const SHIFT := 7
	start_date = V1_START_DATE.duplicate()
	for key: String in flags.keys():
		if key.begins_with(PHASE_DAY) or key.begins_with(ChapterDB.PLAN_DAY) or key == Bonds.DONE_FLAG:
			flags[key] = int(flags[key]) + SHIFT
		elif key.begins_with(Training.WEEK):
			flags[key] = int(flags[key]) + 1
		elif key.begins_with(Romance.PROPOSAL_FLAG) and key.substr(Romance.PROPOSAL_FLAG.length()).is_valid_int():
			flags[Romance.PROPOSAL_FLAG + str(int(key.substr(Romance.PROPOSAL_FLAG.length())) + SHIFT)] = flags[key]
			flags.erase(key)
	var captive: Variant = flags.get(Capture.CAPTIVE_FLAG)
	if captive is Dictionary and captive.has("day"):
		captive.day = int(captive.day) + SHIFT
	if int(capturer.ready_day) > 0:
		capturer.ready_day += SHIFT
	for c: Dictionary in captured:
		c.day += SHIFT
	for id: String in ren_plans:
		ren_plans[id].day += SHIFT
	for ev: Dictionary in events.events:
		if ev.kind == "grudge" and ev.data.has("day"):
			ev.data.day = int(ev.data.day) + SHIFT
	acquaintance["yuna"] = Acquaintance.FRIEND
	flags[Tagalong.GROUP_FLAG + "yuna"] = true   # ya iba con el grupo
	for id: String in NpcLife.cast():
		for other: String in NpcLife.cast():
			if id < other:
				npc_known[NpcLife.key(id, other)] = 1


## Partida de antes de que las escenas, pasos y planes se llamaran por su día real
## (`diaN_<qué>`, ver Chapter1Renames): se cambian los nombres guardados en los
## indicadores, el paso en curso y el registro de acontecimientos. Todo de una vez,
## porque los nombres viejos y los nuevos se solapan.
func _migrate_v2() -> void:
	const CUES := Chapter1Renames.CUES
	const STEPS := Chapter1Renames.STEPS
	const PLANS := Chapter1Renames.PLANS
	const OLD_FLAGS := Chapter1Renames.FLAGS
	const PLAN_KEYS: Array[String] = [Invites.SAID_YES, Invites.SAID_NO, Invites.SAID_OTHER,
		Invites.PENDING, Invites.MISSED, Invites.REPROACH,
		ChapterDB.PLAN_DONE, ChapterDB.PLAN_INVITED, ChapterDB.PLAN_DAY]
	var renamed := {}
	for key: String in flags:
		var value: Variant = flags[key]
		var new_key := key
		if key.begins_with(Story.SEEN_PREFIX):
			var cue := key.substr(Story.SEEN_PREFIX.length())
			new_key = Story.SEEN_PREFIX + CUES.get(cue, cue)
		elif OLD_FLAGS.has(key):
			new_key = OLD_FLAGS[key]
		else:
			for prefix: String in PLAN_KEYS:
				if key.begins_with(prefix):
					var rest := key.substr(prefix.length())
					var at := rest.find("@")
					var id := rest if at < 0 else rest.substr(0, at)
					new_key = prefix + PLANS.get(id, id) + ("" if at < 0 else rest.substr(at))
					break
		if key.begins_with(Invites.SAID_OTHER) and value is String:
			value = PLANS.get(value, value)
		renamed[new_key] = value
	flags = renamed
	story_step = STEPS.get(story_step, story_step)
	for ev: Dictionary in events.events:
		if ev.kind == "plan":
			ev.witnesses = ev.witnesses.map(func(w: String) -> String: return PLANS.get(w, w) if w == ev.target else w)
			ev.target = PLANS.get(ev.target, ev.target)
		elif ev.data.has("plan") and ev.data.plan is String:
			ev.data.plan = PLANS.get(ev.data.plan, ev.data.plan)


static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = int(d[k])
	return out


func set_region(new_region: String) -> void:
	region_name = new_region
	changed.emit()


func advance_days(days: int = 1) -> void:
	var unix := _date_to_unix(date) + days * 86400
	var d := Time.get_datetime_dict_from_unix_time(unix)
	date = {"year": d.year, "month": d.month, "day": d.day}
	changed.emit()


# --- Franjas del día -------------------------------------------------------------------

func slot_id() -> String:
	return TIME_SLOTS[time_slot].id


func slot_name() -> String:
	return TIME_SLOTS[time_slot].name


func slot_hour() -> float:
	return TIME_SLOTS[time_slot].hour


## Pasa a la franja siguiente. Si era de noche, empieza la mañana del día
## siguiente: devuelve true en ese caso (para mostrar el cambio de día).
func advance_slot() -> bool:
	if time_slot == TIME_SLOTS.size() - 1:
		wake_up_next_day()
		return true
	time_slot += 1
	changed.emit()
	return false


## Mañana del día siguiente, sea la franja que sea.
func wake_up_next_day() -> void:
	time_slot = 0
	advance_days(1)


func weekday_long() -> String:
	var d := Time.get_datetime_dict_from_unix_time(_date_to_unix(date))
	return WEEKDAYS_LONG[d.weekday]


func weekday_short() -> String:
	var d := Time.get_datetime_dict_from_unix_time(_date_to_unix(date))
	return WEEKDAYS_SHORT[d.weekday]


func month_short() -> String:
	return MONTHS_SHORT[int(date.month) - 1]


func _date_to_unix(d: Dictionary) -> int:
	# Mediodía para evitar sorpresas en los límites del día.
	return Time.get_unix_time_from_datetime_dict({
		"year": d.year, "month": d.month, "day": d.day,
		"hour": 12, "minute": 0, "second": 0,
	})
