class_name Team
## Quién va y quién lucha en las mazmorras. El equipo es Ren, las personas que le
## acompañan (GameState.expedition o, sin expedición, un compañero al azar) y hasta
## TeamDB.MAX_CREATURES criaturas capturadas (GameState.expedition_creatures),
## TeamDB.MAX_TEAM en total. Luchan a la vez TeamDB.MAX_FIGHTERS (Ren y tres); el
## resto espera y se cambia fuera del combate (DungeonScreen, «Equipo»).
##
## Cada uno puede no querer entrar (`wants_to_enter`) o no querer pelear en un
## combate (`wants_to_fight`): las criaturas, según el nivel de Ren; las personas,
## según su confianza con Ren. Probabilidades en TeamDB.
##
## Lo que pasa al entrar (quién no ha querido) se apunta en `entry_notes` y lo
## cuenta la mazmorra en su registro al empezar (no se guarda).

static var entry_notes: Array[String] = []


## Criaturas capturadas que pueden ir (sin repetir especie: una de cada).
static func creature_candidates() -> Array:
	var out: Array = []
	for c: Dictionary in GameState.captured:
		if not c.id in out:
			out.append(c.id)
	return out


static func _chance(t: Dictionary, x: float) -> float:
	return clampf(float(t.base) + float(t.step) * x, float(t.min), float(t.max))


## Probabilidad de que `who` quiera entrar en la mazmorra.
static func enter_chance(who: String) -> float:
	if CharacterDB.is_enemy(who):
		return _chance(TeamDB.CREATURE_ENTER, _level_gap(who))
	return _chance(TeamDB.HUMAN_ENTER, Social.value(who, CharacterDB.PROTAGONIST, "confianza"))


## Probabilidad de que `who` quiera pelear en un combate.
static func fight_chance(who: String) -> float:
	if CharacterDB.is_enemy(who):
		return _chance(TeamDB.CREATURE_FIGHT, _level_gap(who))
	return _chance(TeamDB.HUMAN_FIGHT, Social.value(who, CharacterDB.PROTAGONIST, "confianza"))


static func _level_gap(creature: String) -> float:
	var lv := maxi(int(CharacterDB.get_character(creature).get("combat", {}).get("level", 1)), 1)
	return float(GameState.level_of(CharacterDB.PROTAGONIST) - lv)


static func wants_to_enter(who: String, rng: RandomNumberGenerator = null) -> bool:
	return (rng.randf() if rng else randf()) < enter_chance(who)


static func wants_to_fight(who: String, rng: RandomNumberGenerator = null) -> bool:
	return (rng.randf() if rng else randf()) < fight_chance(who)


## Separa `who` en los que entran y los que no: {ok: [...], no: [...]}.
static func roll_enter(who: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var res := {"ok": [], "no": []}
	for w: String in who:
		(res.ok if wants_to_enter(w, rng) else res.no).append(w)
	return res


## De los que luchan ahora (sin Ren), los que pelean este combate: {ok, no}.
static func roll_fight(active: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var res := {"ok": [], "no": []}
	for w: String in active:
		(res.ok if wants_to_fight(w, rng) else res.no).append(w)
	return res


## Los que luchan de inicio (sin Ren): los primeros MAX_FIGHTERS - 1, personas antes.
static func default_active(members: Array) -> Array:
	return members.slice(0, TeamDB.MAX_FIGHTERS - 1)


## «Kenji», «Kenji y el Imp»… (los nombres de `ids` unidos).
static func names(ids: Array) -> String:
	var n: Array = ids.map(func(w: String) -> String: return CharacterDB.display_name(w))
	if n.size() <= 1:
		return "".join(n)
	return ", ".join(n.slice(0, n.size() - 1)) + " y " + n[-1]
