class_name Tutorial
extends RefCounted
## Ayudas para aprender a jugar (fichas de TutorialDB). Sale cada una la primera vez
## que pasa lo que explica, nunca dos seguidas: cada pantalla pregunta en sus
## momentos tranquilos qué ficha toca (`world_next`, `combat_next`,
## `dungeon_next`) y la enseña con `show` (TutorialCard). Lo visto se guarda en la
## partida (flag `tuto:<id>`) y se puede releer en Móvil → Guía. Con la opción
## «Ayudas» en No, no sale ninguna (la Guía sigue ahí).
##
## Además de las fichas, el primer combate y la primera vez en la mazmorra van
## guiados paso a paso (CombatView y DungeonScreen, con CoachLine).

const SEEN := "tuto:"
## Opción de Ajustes que las enciende o apaga.
const OPTION := "ayudas"

## Hay una ficha abierta (para no abrir otra encima).
static var showing := false
## Las pruebas las apagan (tests/ejecutar.gd): una ficha esperaría a que alguien la cerrase.
static var on := true


static func enabled() -> bool:
	return on and Ajustes.activo(OPTION)


static func seen(id: String) -> bool:
	return bool(GameState.get_flag(SEEN + id, false))


## Está por enseñar (y las ayudas están encendidas).
static func pending(id: String) -> bool:
	return enabled() and TutorialDB.CARDS.has(id) and not seen(id)


static func mark_seen(id: String) -> void:
	GameState.set_flag(SEEN + id)


## Las vistas, en el orden de la Guía.
static func seen_list() -> Array[String]:
	var out: Array[String] = []
	for id: String in TutorialDB.ORDER:
		if seen(id):
			out.append(id)
	return out


## Olvida todas las vistas (vuelven a salir).
static func reset() -> void:
	for id: String in TutorialDB.CARDS:
		GameState.flags.erase(SEEN + id)


## Enseña la ficha `id` si está pendiente y no hay otra abierta. Espera a que se cierre.
## Devuelve si ha salido.
static func show(parent: Node, id: String) -> bool:
	if showing or not pending(id):
		return false
	showing = true
	mark_seen(id)
	Bitacora.nota("Ayudas", "Sale la ficha «%s»." % TutorialDB.card(id).title)
	await TutorialCard.open(parent, id)
	showing = false
	return true


## La primera pendiente de `ids` que cumple su condición (`ready[id]` = true), o "".
static func first(ids: Array, ready: Dictionary) -> String:
	for id: String in ids:
		if ready.get(id, false) and pending(id):
			return id
	return ""


## Qué ficha toca al volver a explorar por la ciudad. `ctx`: `strangers` (hay aquí
## alguien a quien Ren no ha pedido el número) y `rift` (se puede entrar en la grieta).
static func world_next(ctx: Dictionary = {}) -> String:
	var day := GameState.day_number()
	var plans := not Quests.plans().is_empty()
	for who: String in GameState.conversations():
		if not Invites.pending_question(who).is_empty():
			plans = true
	return first(["mundo", "conversacion", "tiempo", "movil", "clases", "planes", "relaciones", "contactos", "grieta"], {
		"mundo": true,
		# Después de la primera escena con elecciones (la clase del día 1).
		"conversacion": GameState.story_step != ChapterDB.FIRST_STEP or day > 1,
		"tiempo": GameState.time_slot > 0 or day > 1,
		"movil": not GameState.conversations().is_empty(),
		"clases": School.pending(),
		"planes": plans,
		"relaciones": day > 1,
		"contactos": ctx.get("strangers", false),
		"grieta": ctx.get("rift", false),
	})


## Qué ficha toca al empezar el turno de alguien del grupo. `ctx`: `skills`,
## `items`, `analyze`, `capture` (el comando se puede usar), `statuses` (alguien
## tiene un estado) y `ambush` (el combate empezó con emboscada).
static func combat_next(ctx: Dictionary) -> String:
	return first(["combate", "emboscada", "habilidades", "objetos", "estados", "analizar", "capturar"], {
		"combate": true,
		"emboscada": ctx.get("ambush", false),
		"habilidades": ctx.get("skills", false),
		"objetos": ctx.get("items", false),
		"estados": ctx.get("statuses", false),
		"analizar": ctx.get("analyze", false),
		"capturar": ctx.get("capture", false),
	})


## Qué ficha toca en la mazmorra al moverse. `ctx`: `front` (lo que hay delante:
## "", "door", "item", "enemy", "save"…), `extraction` (en una zona de extracción) y
## `scanner` (lleva escáner).
static func dungeon_next(ctx: Dictionary) -> String:
	var front: String = ctx.get("front", "")
	return first(["mazmorra", "criaturas", "usar", "guardado", "salir", "escaner"], {
		"mazmorra": true,
		"criaturas": front == "enemy",
		"usar": front != "",
		"guardado": front == "save",
		"salir": ctx.get("extraction", false),
		"escaner": ctx.get("scanner", false),
	})
