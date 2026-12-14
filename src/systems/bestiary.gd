class_name Bestiary
## Lo que Ren sabe de cada criatura (app «Criaturas» del móvil y placas del combate).
##
## Cada criatura tiene piezas que se descubren: «pv», «pm», «nature», cada
## atributo («stat:FUE»...) y cada habilidad («skill:<id>»).
##  - Solo sale en la app si se ha derrotado (victoria; huir o perder no cuenta).
##    La primera victoria descubre una habilidad al azar (`on_defeated`).
##  - El escáner (Analizar en combate, o la habilidad que revela) descubre una pieza
##    al azar por uso (`scan`). Lo escaneado se guarda aunque aún no se haya
##    derrotado, pero no se ve hasta derrotarla.
##  - Capturada: se sabe todo (`is_captured`).
## Estado en GameState.bestiary: id -> {defeated: bool, revealed: [piezas]}.

const STATS: Array[String] = ["FUE", "TEC", "INT", "VOL", "RES", "AGI"]


## Criaturas del juego, en el orden de sus fichas.
static func all() -> Array[String]:
	var out: Array[String] = []
	for id: String in CharacterDB.ALL:
		if CharacterDB.is_enemy(id):
			out.append(id)
	return out


## Todas las piezas que se pueden descubrir de `id`.
static func pieces(id: String) -> Array[String]:
	var out: Array[String] = ["pv", "pm", "nature"]
	for s in STATS:
		out.append("stat:" + s)
	for sk: String in CharacterDB.get_character(id).get("combat", {}).get("skills", []):
		out.append("skill:" + sk)
	return out


static func _entry(id: String) -> Dictionary:
	if not GameState.bestiary.has(id):
		GameState.bestiary[id] = {"defeated": false, "revealed": []}
	return GameState.bestiary[id]


static func is_captured(id: String) -> bool:
	return GameState.captured.any(func(c: Dictionary) -> bool: return c.id == id)


static func is_defeated(id: String) -> bool:
	return GameState.bestiary.get(id, {}).get("defeated", false)


## ¿Sale en la app? (derrotada o capturada)
static func is_listed(id: String) -> bool:
	return is_defeated(id) or is_captured(id)


## ¿Se sabe esta pieza? (capturada = todas)
static func knows(id: String, piece: String) -> bool:
	return is_captured(id) or piece in GameState.bestiary.get(id, {}).get("revealed", [])


static func unknown(id: String) -> Array[String]:
	return pieces(id).filter(func(p: String) -> bool: return not knows(id, p))


## Descubre una pieza al azar de `id` (de entre `only`, si se da). Devuelve cuál ("" si ya se sabía todo).
static func reveal_random(id: String, only: Array[String] = [], rng: RandomNumberGenerator = null) -> String:
	var left := unknown(id)
	if not only.is_empty():
		left = left.filter(func(p: String) -> bool: return p in only)
	if left.is_empty():
		return ""
	var piece: String = left[(rng.randi() if rng else randi()) % left.size()]
	(_entry(id).revealed as Array).append(piece)
	return piece


## Escáner: una pieza al azar.
static func scan(id: String, rng: RandomNumberGenerator = null) -> String:
	return reveal_random(id, [], rng)


## Victoria contra `id`. La primera vez queda registrada y descubre una habilidad
## al azar (si no le queda ninguna por saber, otra pieza). Devuelve la pieza ("" si nada).
static func on_defeated(id: String, rng: RandomNumberGenerator = null) -> String:
	if not CharacterDB.is_enemy(id) or is_defeated(id):
		return ""
	_entry(id).defeated = true
	var skills := unknown(id).filter(func(p: String) -> bool: return p.begins_with("skill:"))
	return reveal_random(id, skills, rng) if not skills.is_empty() else reveal_random(id, [], rng)


## Lo que dice el escáner de la pieza `piece` del luchador `f` («34 / 34 PV»…).
static func describe(f: Dictionary, piece: String) -> String:
	if piece.begins_with("skill:"):
		return Idioma.f("habilidad %s", SkillDB.display_name(piece.substr(6)))
	if piece.begins_with("stat:"):
		var stat := piece.substr(5)
		return "%s %d" % [stat, int(f.stats.get(stat, 0))]
	match piece:
		"pv":
			return Idioma.f("%d / %d PV", [f.pv, f.pv_max])
		"pm":
			return Idioma.f("%d / %d PM", [f.pm, f.pm_max])
		"nature":
			return Idioma.f("naturaleza: %s", SkillDB.NATURE_NAMES.get(f.nature, "ninguna"))
	return piece


## Cuántas salen en la app y cuántas hay.
static func progress() -> Vector2i:
	var all_ids := all()
	return Vector2i(all_ids.filter(Bestiary.is_listed).size(), all_ids.size())
