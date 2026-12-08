class_name LocationDB
extends RefCounted
## Catálogo de ubicaciones.
##
## `pos` es la posición normalizada en el mapa; `sky_*`, `trees` y `water`
## alimentan el fondo provisional generado por código.
## `props` = objetos examinables encajados sobre el fondo, en orden de dibujo.
## Su posición y tamaño se ajustan a mano en la escena `layout` (ver RoomLayout).
## `cast` = personajes que pueden estar en la ubicación. `capacity` = cuántos
## puede haber a la vez como mucho (por defecto DEFAULT_CAPACITY; se cambia en el
## editor del mapa). Si el `cast` tiene más, cada franja del día se eligen
## `capacity` (siempre los mismos durante esa franja). Sin nadie no pasa nada:
## en el capítulo 1 no hay combates al azar fuera de la mazmorra, solo los del
## guion (`ChapterDB.BEATS`), que no saltan en los lugares seguros (`safe`) ni en casa.
## `cast_phase` = el `cast` solo aparece desde esa fase de la historia;
## `friends_only` = solo salen los que ya son amigos de Ren, ver Acquaintance.
## Además (ver `cast`): quien ha quedado con otros sin Ren (NpcLife) está en el
## sitio del plan y no en el suyo; dos peleados no coinciden; y quien tiene
## `from_day` en CharacterDB no sale antes de ese día. Quien no tiene retrato todavía
## no sale. `cast_when.<id>.weekdays` = solo de lunes a viernes; `after_class` = solo
## al mediodía de un día de clase (School.staying; entonces no está
## en ningún otro sitio).
## Mazmorras (hoy solo la grieta de Colinas: `dungeon_map` = mapa de
## src/data/contenido/mazmorras/;
## `battle_background` = fondo de los combates dentro de la mazmorra).
## `shop` = tienda del sitio (ShopDB; acción «Comprar», tecla C). `unlock_phase` =
## no sale en el mapa hasta esa fase de la historia (el Pidl, con el escáner).
## El fondo real, si existe, es assets/backgrounds/<id>.png.
##
## Poses: si existe `assets/poses/<id>/<personaje>.png` y la escena `layout`
## tiene un nodo con el id del personaje, ese personaje aparece integrado en el
## fondo con esa pose, en su sitio (ver `pose`). Si no, sale su retrato de pie.

const HOME := "casa"
## Personajes a la vez en una ubicación si no se dice otra cosa.
const DEFAULT_CAPACITY := 3
## Máximo que admite el editor (y que cabe en el escenario).
const MAX_CAPACITY := 6

const ALL := {
	"casa": {
		"name": "Casa", "desc": "Tu habitación. Mamá entra y sale según el turno.",
		"on_map": true, "pos": Vector2(0.08, 0.52),
		# Mamá está en casa por la mañana y por la noche desde el segundo jueves (día 11).
		"cast": ["madre_ren"], "cast_when": {"madre_ren": {"slots": ["manana", "noche"], "from_day": 11}},
		"layout": "res://src/rooms/casa_layout.tscn",
		"props": [
			{"id": "pantalla", "name": "Pantalla", "texture": "res://assets/props/pantalla.png"},
			{"id": "estanteria", "name": "Estantería", "texture": "res://assets/props/estanteria.png"},
			# Después de la estantería: la tapa por abajo, como en el fondo.
			{"id": "cama", "name": "Cama", "texture": "res://assets/props/cama.png"},
		],
	},
	"plaza": {
		"name": "Plaza Mayor", "desc": "Centro del distrito. Siempre hay alguien con quien hablar.",
		"on_map": true, "pos": Vector2(0.46, 0.46), "cast": ["kenji", "rika", "yuna"],
		# La grieta (fase 4): fondo propio cuando exista la imagen (plaza_grieta[_franja]).
		"from_phase": {"grieta": {"desc": "Pasadas las pistas, entre dos pinos, el aire está rajado.",
				"backdrop": "plaza_grieta", "rift": true, "dungeon_map": "grieta",
				"battle_background": "res://assets/backgrounds/grieta_combate.png"}},
		"sky_top": Color("15112a"), "sky_bottom": Color("7a64b4"), "trees": true,
	},
	"pidl": {
		"name": "Pidl", "desc": "El supermercado del barrio. Chocopolvos, Pochicola, tiritas y pilas.",
		"on_map": true, "pos": Vector2(0.56, 0.38), "safe": true, "shop": "pidl", "unlock_phase": "escaner",
		"cast": ["dependiente_pidl"],
		"sky_top": Color("10131f"), "sky_bottom": Color("3f6a7a"),
	},
	"estacion": {
		"name": "Estación de Zarzaquemada", "desc": "Cercanías y metro.",
		"on_map": true, "pos": Vector2(0.24, 0.30),
		"sky_top": Color("0f1424"), "sky_bottom": Color("4f6a9a"),
	},
	"instituto": {
		"name": "Instituto", "desc": "Donde estudian Ren, Rika y Shiori. Fuera de horario, el aula se queda vacía.",
		"on_map": true, "pos": Vector2(0.50, 0.08), "safe": true,
		# Los de clase de Ren se quedan al mediodía después de la clase (School):
		# al llegar por la mañana empieza la clase y pasa la franja; luego se les habla.
		"cast": ["rika", "shiori", "kaito", "emi"], "capacity": 4,
		"cast_when": {"rika": {"after_class": true}, "shiori": {"after_class": true},
				"kaito": {"after_class": true}, "emi": {"after_class": true}},
		"sky_top": Color("1a1430"), "sky_bottom": Color("c08aa8"), "trees": true,
	},
	"parque": {
		"name": "Parque de la Ribera", "desc": "Zona verde junto al río.",
		"on_map": true, "pos": Vector2(0.20, 0.72),
		"sky_top": Color("1a1026"), "sky_bottom": Color("a0628e"), "trees": true, "water": true,
	},
	"campus": {
		"name": "Campus", "desc": "Facultades, laboratorios y la hemeroteca.",
		"on_map": true, "pos": Vector2(0.70, 0.24), "cast": ["shiori"],
		"sky_top": Color("111a1c"), "sky_bottom": Color("4f8a86"), "trees": true,
	},
	"galeria": {
		"name": "Westfield Parquesur", "desc": "Centro comercial: tiendas, recreativas, cine y camas elásticas.",
		"on_map": true, "pos": Vector2(0.66, 0.66), "cast": ["akane"],
		"sky_top": Color("1d0f22"), "sky_bottom": Color("b04f86"),
	},
	"cloacas": {
		"name": "Cloacas", "desc": "Un canal bajo la ciudad con una cascada en escalones. Por las rejillas entra la luz de la calle.",
		"on_map": true, "pos": Vector2(0.36, 0.60), "capacity": 5, "safe": true,
		"cast": ["kenji", "shiori", "rika", "akane", "yuna"], "cast_phase": "incursion_1",
		"friends_only": true,   # el sitio del grupo: quien Ren no conoce no está
		"layout": "res://src/rooms/cloacas_layout.tscn",
		"sky_top": Color("120d0a"), "sky_bottom": Color("6a4a2e"), "water": true,
	},
	"lago": {
		"name": "Westlake", "desc": "La terraza junto al lago del Parquesur: tarima, barandilla de cristal y las terrazas al otro lado del agua.",
		"on_map": true, "pos": Vector2(0.72, 0.74), "safe": true,
		"cast": ["kenji", "shiori", "rika", "akane", "yuna"],
		"layout": "res://src/rooms/lago_layout.tscn",
		"sky_top": Color("1f4f9a"), "sky_bottom": Color("8fc4e8"), "trees": true, "water": true,
	},
}


## Datos de la ubicación, con el nombre y la descripción cambiados en el editor
## del mapa (MapConfig) y también las ubicaciones nuevas creadas allí.
static func get_location(id: String) -> Dictionary:
	var cfg := MapConfig.current()
	var loc: Dictionary
	if ALL.has(id):
		loc = (ALL[id] as Dictionary).duplicate()
	elif id in cfg.custom:
		loc = {"name": id, "desc": "", "on_map": true, "pos": Vector2(0.5, 0.5)}
	else:
		return {}
	if cfg.names.has(id):
		loc.name = cfg.names[id]
	if cfg.descs.has(id):
		loc.desc = cfg.descs[id]
	if cfg.get("capacity", {}).has(id):
		loc.capacity = int(cfg.capacity[id])
	# Cambios por fase de la historia (`from_phase`: {fase: {clave: valor}}), los
	# últimos: p. ej. Colinas con la grieta (descripción, fondo `backdrop`, `rift`).
	var by_phase: Dictionary = loc.get("from_phase", {})
	for phase: String in by_phase:
		if GameState.phase_at_least(phase):
			loc.merge(by_phase[phase], true)
	return loc


static func display_name(id: String) -> String:
	return get_location(id).get("name", id)


## Objetos examinables con su `rect` (píxeles del fondo) leído de la escena `layout`.
static func props(id: String) -> Array:
	var rects := RoomLayout.load_rects(get_location(id).get("layout", ""))
	var out := []
	for prop: Dictionary in get_location(id).get("props", []):
		if rects.has(prop.id):
			var p := prop.duplicate()
			p["rect"] = rects[prop.id]
			out.append(p)
		else:
			push_warning("LocationDB: «%s» no está en la escena de %s" % [prop.id, id])
	return out


## Cuántos personajes puede haber a la vez en `id`.
static func capacity(id: String) -> int:
	return clampi(int(get_location(id).get("capacity", DEFAULT_CAPACITY)), 0, MAX_CAPACITY)


## Personajes que hay ahora en `id`: nunca más que su `capacity`. Si caben
## todos, todos; si no, una selección estable durante la franja del día actual,
## en el orden de `cast`.
const POSE_DIR := "res://assets/poses/"


## Pose de `character` en la ubicación `id`: {texture, rect} (rect en píxeles del
## fondo, de la escena `layout`), o {} si no tiene.
static func pose(id: String, character: String) -> Dictionary:
	var path := "%s%s/%s.png" % [POSE_DIR, id, character]
	if not ResourceLoader.exists(path):
		return {}
	var rects := RoomLayout.load_rects(get_location(id).get("layout", ""))
	if not rects.has(character):
		push_warning("LocationDB: la pose de «%s» no está en la escena de %s" % [character, id])
		return {}
	return {"texture": load(path), "rect": rects[character]}


static func cast(id: String) -> Array:
	var loc := get_location(id)
	if loc.has("cast_phase") and not GameState.phase_at_least(loc.cast_phase):
		return []
	var when: Dictionary = loc.get("cast_when", {})
	var friends_only: bool = loc.get("friends_only", false)
	var all: Array = loc.get("cast", []).filter(func(c: String) -> bool:
		if friends_only and not Acquaintance.is_friend(c):
			return false
		# Quien está en un plan con otros (NpcLife) está allí, no aquí.
		if not NpcLife.outing_now(c).is_empty():
			return false
		# Después de clase, los de clase están en el instituto y no en su sitio.
		if id != School.PLACE and School.staying(c):
			return false
		if not when.has(c):
			return true
		var w: Dictionary = when[c]
		if w.get("after_class", false):
			return School.staying(c)
		if w.get("weekdays", false) and (GameState.day_number() - 1) % 7 >= 5:
			return false
		return GameState.day_number() >= int(w.get("from_day", 0)) and GameState.slot_id() in w.get("slots", [GameState.slot_id()]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%d" % [id, str(GameState.date), GameState.time_slot])
	# Los que han quedado aquí entre ellos (NpcLife) van primero y siempre están.
	var fixed: Array = NpcLife.here_now(id).filter(func(c: String) -> bool:
		return not (friends_only and not Acquaintance.is_friend(c)))
	all = all.filter(func(c: String) -> bool: return not c in fixed)
	_shuffle(all, rng)
	var out: Array = []
	for c: String in fixed + all:
		if out.size() >= capacity(id) and not c in fixed:
			break
		# Personajes que aún no salen (CharacterDB `from_day`: Yuna hasta que Ren la
		# conoce) o que aún no tienen retrato (los compañeros de clase nuevos).
		if GameState.day_number() < int(CharacterDB.get_character(c).get("from_day", 0)) \
				or not CharacterDB.has_portrait(c):
			continue
		# Dos peleados no están en el mismo sitio: se queda el primero.
		if NpcLife.feuds_with_any(c, out):
			continue
		out.append(c)
	# En el orden de la ubicación (los de los planes, al final).
	var order: Array = loc.get("cast", [])
	out.sort_custom(func(a: String, b: String) -> bool:
		var ia := order.find(a)
		var ib := order.find(b)
		return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99))
	return out


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


static func is_dungeon(id: String) -> bool:
	return get_location(id).get("dungeon", false)


## Ubicaciones visibles en el mapa, en orden de navegación.
static func map_ids() -> Array[String]:
	var ids: Array[String] = []
	var cfg := MapConfig.current()
	for id: String in ALL:
		if ALL[id].get("on_map", false) and not (id in cfg.hidden) \
				and GameState.phase_at_least(ALL[id].get("unlock_phase", GameState.PHASES[0])):
			ids.append(id)
	for id: String in cfg.custom:
		ids.append(id)
	return ids


## Ubicaciones que no se pueden borrar del mapa: casa y los destinos de la historia.
static func required_ids() -> Array[String]:
	var ids: Array[String] = [HOME]
	for step: Dictionary in ChapterDB.STEPS.values():
		if step.get("target", "") != "" and not ids.has(step.target):
			ids.append(step.target)
	return ids
