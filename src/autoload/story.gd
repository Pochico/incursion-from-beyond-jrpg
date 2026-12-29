extends Node
## Puente entre los diálogos (.dialogue, Dialogue Manager) y el estado del juego.
##
## 1. Funciones para usar dentro de los diálogos, en condiciones y mutaciones:
##      if Story.tier("rika") == "cercana"
##      $> Story.tell("shiori", "incursion_1")
## 2. Selector de conversaciones: elige qué cue suena para un personaje y un
##    momento ("hablar", "ligar"...) según las reglas escritas en los propios
##    .dialogue, justo debajo de cada cue:
##
##      ~ rika_hablar_tras_incursion
##      # cuando: hablar, fase >= incursion_1, sabe incursion_1, una vez
##
##    Gana la regla que cumple más condiciones (la más específica). «una vez»
##    pesa 3 y el ánimo 2 (ver CRITERION_WEIGHTS). Si empatan varias, una al azar. Criterios: ver docs/diseno/personajes_y_relaciones.md.
##    El selector en sí (leer las reglas y puntuarlas) está en StoryRules
##    (src/systems/story_rules.gd); aquí quedan sus constantes, que lee el editor web.

const DIALOGUE_DIR := "res://src/dialogue/"
const GENERAL := "general"
const TIERS: Array[String] = ["hostil", "fria", "neutral", "cercana", "intima"]
const SEEN_PREFIX := "visto:"
## Peso de cada condición al comparar reglas. Las escenas únicas («una vez»)
## ganan a las variantes de ánimo, y estas a las conversaciones genéricas.
const CRITERION_WEIGHTS := {"once": 3, "mood": 2}

## Acción del menú -> momento del selector.
const ACTION_MOMENTS := {"talk": "hablar", "flirt": "ligar", "fight": "luchar", "message": "movil", "date": "cita"}
## Nombre del interlocutor actual, para las frases genéricas de general.dialogue:
##   {{Story.speaker}}: Ahora no me apetece hablar.
var speaker := ""
## Persona elegida en la última opción «por persona» ([#persona], ver Social).
## En los diálogos: {persona} en el texto, o if Story.persona == "rika".
var persona := ""

var _resources := {}     ## archivo -> DialogueResource
var _rules := StoryRules.new()   ## reglas «# cuando:» de los .dialogue (el selector)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_rules.load_dir(DIALOGUE_DIR)


# --- Consultas para los diálogos ---------------------------------------------------------

## Tramo de lo que `who` siente por Ren.
func tier(who: String) -> String:
	return Social.tier(who, CharacterDB.PROTAGONIST)


func mood(who: String) -> String:
	return Social.mood(who).id


func knows(who: String, event_id: String) -> bool:
	return GameState.events.knows(who, event_id)


## Ren le cuenta a `who` un acontecimiento.
func tell(who: String, event_id: String) -> void:
	GameState.events.tell(who, event_id)


func phase(id: String) -> bool:
	return GameState.phase_at_least(id)


func flag(id: String) -> bool:
	# Los indicadores pueden guardar números o ids (Bonds: celoso_kenji = "yuna").
	var v: Variant = GameState.get_flag(id)
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return v != ""
	return v != null


func set_flag(id: String, value: Variant = true) -> void:
	GameState.set_flag(id, value)


## Contador guardado como indicador (p. ej. cuánto lo ha pasado bien alguien en una escena):
## $> Story.add("haruto_disfrute", 2) y luego if Story.count("haruto_disfrute") >= 4.
func add(id: String, amount: int = 1) -> void:
	GameState.set_flag(id, count(id) + amount)


func count(id: String) -> int:
	var v: Variant = GameState.get_flag(id, 0)
	return int(v) if (v is int or v is float) else (1 if v else 0)


## Quita un indicador: $> Story.clear_flag("pareja_nueva:rika")
func clear_flag(id: String) -> void:
	GameState.flags.erase(id)


## Nombre del personaje cuyo id guarda un indicador (Bonds: `celoso_kenji` = "yuna"):
## {{Story.flag_name("ruptura_nueva:rika")}}
func flag_name(id: String) -> String:
	return CharacterDB.display_name(str(GameState.get_flag(id, "")))


## Al traer a alguien a un plan (Tagalong): a quién, quién se opone ("" si nadie)
## y cuántas veces seguidas ha venido ya.
func tagalong_name() -> String:
	return CharacterDB.display_name(Tagalong.current)


func tagalong_objector() -> String:
	return Tagalong.objector


func tagalong_objector_name() -> String:
	return CharacterDB.display_name(Tagalong.objector)


func tagalong_times() -> int:
	return int(GameState.get_flag(Tagalong.COUNT_FLAG + Tagalong.current, 0))


func present(who: String) -> bool:
	return who in Social.present()


## Interacciones aceptadas hoy con `who`, incluida la que está en curso.
func today(who: String) -> int:
	return Social.interactions_today(who)


func value(who: String, dim: String) -> float:
	return Social.value(who, CharacterDB.PROTAGONIST, dim)


## Cambio de guion en lo que `who` siente por Ren: $> Story.change("rika", "confianza", 3)
func change(who: String, dim: String, amount: float) -> void:
	Social.change(who, CharacterDB.PROTAGONIST, {dim: amount}, 1.0, "guion")


func set_mood(who: String, mood_id: String, intensity: float = 50.0) -> void:
	Social.set_mood(who, mood_id, intensity)


## Mensaje de `who` en el móvil de Ren (aparece en Mensajes).
func text(who: String, message: String) -> void:
	GameState.add_message(who, who, message)


func persona_name() -> String:
	return CharacterDB.display_name(persona) if persona != "" else ""


## Quien entrena con Ren ahora ("" si va solo; ver Training). En los diálogos:
## if Story.companion != "" y {{Story.companion_name()}}: … para que hable.
var companion := ""


func companion_name() -> String:
	return CharacterDB.display_name(companion) if companion != "" else ""


## Días desde que encontraron la grieta (-1 si aún no; ver Pressure).
func days_since_rift() -> int:
	return Pressure.days_since()


## Dónde fue la primera incursión («Colinas», «Bowls»...), para los diálogos.
func incursion_place() -> String:
	return Idioma.t(str(GameState.get_flag("lugar_incursion", "la calle")))


## Día de la partida (1 = el primer lunes).
## Sitio de la cita en curso (o de la última pedida): «Westfield Parquesur».
func date_place() -> String:
	return LocationDB.display_name(String(GameState.get_flag(Romance.PLACE_FLAG, "")))


## Cuánto le gusta a `who` el sitio de la cita (> 0 le gusta, < 0 no).
func date_taste(who: String) -> float:
	return Romance.place_taste(who, String(GameState.get_flag(Romance.PLACE_FLAG, "")))


## Sitio que más le gusta a `who` para una cita (nombre para mostrar).
func favourite_place(who: String) -> String:
	return LocationDB.display_name(Romance.favourite_place(who))


## Por qué ha dejado la pareja a Ren: "descuido", "infiel" o "frio".
func dump_reason() -> String:
	return String(GameState.get_flag("deja_a_ren_motivo", ""))


## Resultado de la última mentira de Ren ([#miente=tema], ver Lies):
## "delatado", "cubierto" o "creido".
func lie_result() -> String:
	return Lies.last.get("result", "")


## Quien acaba de delatar o cubrir a Ren (nombre, para «{{Story.lie_witness()}}: ...»).
func lie_witness() -> String:
	return CharacterDB.display_name(Lies.last.get("witness", ""))


## ¿Es `who` quien acaba de delatar o cubrir a Ren?
func lie_witness_is(who: String) -> bool:
	return Lies.last.get("witness", "") == who


## ¿Lo último que descubrió `who` (por un chivato) era una mentira de Ren?
func lied_to(who: String) -> bool:
	return bool(GameState.get_flag("pillado_mentira_" + who))


## Ren confiesa a `who` todo lo que le ocultaba.
func confess(who: String) -> void:
	Lies.confess(who)


## Quién le contó a `who` lo que Ren ocultaba (nombre).
func snitch(who: String) -> String:
	return CharacterDB.display_name(String(GameState.get_flag("chivato_" + who, "")))


## Pareja de `who` ("" si no tiene). En los diálogos: if Story.partner("yuna") == "ren".
func partner(who: String) -> String:
	return Romance.partner_of(who)


## Nombre de la pareja de `who` ("" si no tiene): {{Story.partner_name("rika")}}
func partner_name(who: String) -> String:
	var p := Romance.partner_of(who)
	return CharacterDB.display_name(p) if p != "" else ""


## ¿Aceptaría `who` salir en serio con Ren ahora? (al final de una cita)
func can_be_partner(who: String) -> bool:
	return Romance.can_be_partner(who)


func become_partner(who: String) -> void:
	Romance.become_partner(who)


## Ren deja a su pareja.
func break_up_with(who: String) -> void:
	if Romance.ren_partner() == who:
		Romance.break_up(CharacterDB.PROTAGONIST, who, "ren_deja", Social.present())



## ¿Pueden volver Ren y su ex? (los dos sin pareja)
func can_get_back(who: String) -> bool:
	return Romance.can_get_back(who)


## Vuelven: $> Story.get_back("emi")
func get_back(who: String) -> void:
	Romance.get_back(who)


# --- Desamor y despecho (Heartbreak) ---
# En las reglas: `flag despecho_<id>` (Ren le dejó hace poco; vale su carácter),
# `flag despecho_visto_<id>`, `flag vuelve_<id>` (pide volver), `flag rebote_<id>`.

## Cómo se lo toma `who`: dependiente, toxico, agresivo, frio u orgulloso. Si está
## en despecho, el de cuando le dejaron; si no, el de su ánimo de ahora.
func heartbreak(who: String) -> String:
	return Heartbreak.current(who)


## Días desde que Ren le dejó.
func ex_days(who: String) -> int:
	return Heartbreak.days_since(who)


## Con quién se ha liado por despecho ("" si con nadie o ya no siguen).
func rebound_name(who: String) -> String:
	var other := String(GameState.get_flag(Heartbreak.REBOUND_FLAG + who, ""))
	return CharacterDB.display_name(other) if other != "" and Romance.partner_of(who) == other else ""


# --- Celos al ver ligar (Jealousy) ---
# En las reglas: `flag le_contaron_ligar_<id>` (= con quién ligó Ren; quién se lo
# contó, en `le_contaron_quien_<id>`).

## Cómo lleva los celos `who`: territorial, yandere, inseguro, competitivo, frio,
## controlador o expone.
func jealousy_kind(who: String = "") -> String:
	var r: Dictionary = Jealousy.reaction(who)
	return String(r.kind) if not r.is_empty() else Jealousy.kind(who if who != "" else Jealousy.current)


## Lo que acaba de ver `who`: "aviso" (primera vez hoy) o "descarado".
func jealousy_level(who: String = "") -> String:
	return String(Jealousy.reaction(who).get("level", "aviso"))


## En `<id>_ve_ligar`: ¿la persona con la que ligaba Ren le seguía el rollo?
func flirt_follows(who: String = "") -> bool:
	return bool(Jealousy.reaction(who).get("follows", false))


## En `<id>_ligar_delante`: ¿`who` le sigue el rollo a Ren aunque esté su pareja?
func goes_along(who: String = "") -> bool:
	return Jealousy.follows(who if who != "" else Jealousy.current)


## Con quién ha ligado Ren delante de `who`.
func flirt_target_name(who: String = "") -> String:
	return CharacterDB.display_name(String(Jealousy.reaction(who).get("target", "")))


## ¿`who` acaba de dejar a su pareja por lo que ha visto?
func flirt_broke_up(who: String = "") -> bool:
	return bool(Jealousy.reaction(who).get("broke_up", false))


## Quién ligaba delante de `who` (Ren o, con Flirting, cualquiera).
func flirt_from_name(who: String = "") -> String:
	return CharacterDB.display_name(String(Jealousy.reaction(who).get("from", "ren")))


## ¿Quien ligaba delante de `who` era su propia pareja?
func flirt_by_partner(who: String = "") -> bool:
	return bool(Jealousy.reaction(who).get("partner_is_flirter", false))


# --- Tirarse los tejos por su cuenta (Flirting) ---
# Escenas: `<id>_tejos_ren` (a Ren; Ren contesta con `Story.flirt_back`), `<id>_tejos`
# o `generico_tejos` (a otra persona), `generico_tejos_responde`, `generico_ve_tejos`
# (la pareja que lo ve) y `ren_ve_tejos` (Ren, si va con su pareja).

## Palabra según el género de `who` (ficha `identity.gender`): `g(id, "roja", "rojo")`.
func g(who: String, fem: String, masc: String) -> String:
	return fem if CharacterDB.profile(who).get("identity", {}).get("gender", "") == "mujer" else masc


## Lo mismo para quien habla en las frases genéricas (`{{Story.speaker}}`).
func speaker_g(fem: String, masc: String) -> String:
	return g(CharacterDB.id_from_name(speaker), fem, masc)


## Id de quien ligaba delante de `who` (en `generico_ve_tejos`).
func flirt_from(who: String = "") -> String:
	return String(Jealousy.reaction(who).get("from", "ren"))


## «pareja» (a su pareja), «descarado» o «sutil».
func tejos_tone() -> String:
	return String(Flirting.last.get("tone", "sutil"))


## Ids de quien se lanza y de quien lo recibe (para `Story.change(Story.tejos_from(), ...)`).
func tejos_from() -> String:
	return String(Flirting.last.get("from", ""))


func tejos_to() -> String:
	return String(Flirting.last.get("to", ""))


## ¿Los tejos iban para Ren?
func tejos_about_ren() -> bool:
	return Flirting.last.get("to", "") == "ren"


# --- Anécdotas de las quedadas sin Ren (Anecdotes, anecdotas.dialogue) ---------------
## Papeles: "a" (quien la lía, liga, se aburre…), "b" (a quien se la lía), "c" (la
## pareja que lo ve, en celos y ruptura), "teller" (quien lo cuenta), "second" (quien
## lo contó primero, en la otra versión), "insult" (a quien le suelta algo).

func anec(k: String) -> String:
	return CharacterDB.display_name(Anecdotes.id_of(k))


func anec_id(k: String) -> String:
	return Anecdotes.id_of(k)


## Concordancia con el papel `k`: `{{Story.anec_g("a", "pesada", "pesado")}}`.
func anec_g(k: String, fem: String, masc: String) -> String:
	return g(Anecdotes.id_of(k), fem, masc)


## Papel de quien lo cuenta: "a", "b", "c" o "testigo".
func anec_role() -> String:
	return String(Anecdotes.current.get("role", "testigo"))


func anec_type() -> String:
	return String(Anecdotes.current.get("type", ""))


## Estilo de la frase que sentó mal (roce, discusión, pelea): cortante, sarcástico…
func anec_style() -> String:
	return String(Anecdotes.current.get("style", "cortante"))


## Conocer: si le cayó bien.
func anec_good() -> bool:
	return bool(Anecdotes.current.get("good", true))


## Celos y ruptura: si a quien tiraban los tejos le siguió el rollo.
func anec_follows() -> bool:
	return bool(Anecdotes.current.get("follows", false))


## Celos y ruptura: la pareja que lo vio («c») es la de quien ligaba («a»).
func anec_by_partner() -> bool:
	return bool(Anecdotes.current.get("by_partner", false))


## El otro de los dos (a o b) visto desde quien lo cuenta.
func anec_other() -> String:
	var t := Anecdotes.id_of("teller")
	return CharacterDB.display_name(Anecdotes.id_of("a") if t == Anecdotes.id_of("b") else Anecdotes.id_of("b"))


## Dónde: «en las recreativas», «de tiendas»… ("" si no fue en un plan).
func anec_place() -> String:
	return Idioma.t(String(AnecdoteDB.ACTIVITY_PHRASE.get(String(Anecdotes.current.get("activity", "")), "")))


func anec_activity() -> String:
	return String(Anecdotes.current.get("activity", ""))


## Los demás que estaban («Kenji, Rika y Hana»).
func anec_others() -> String:
	return Anecdotes.others_names()


## ¿Es algo gordo? (gravedad 2 o más)
func anec_big() -> bool:
	return int(Anecdotes.current.get("sev", 0)) >= 2


## Lo cuenta de oídas (no estaba).
func anec_heard() -> bool:
	return bool(Anecdotes.current.get("heard", false))


## Qué pregunta: "bando", "pareja", "invita" o "".
func anec_ask() -> String:
	return String(Anecdotes.current.get("ask", ""))


## Lo que ha contestado Ren: "a_favor", "en_contra" o "neutral" (respecto a quien
## lo cuenta); y la opción: "bando", "pareja_si", "pareja_no", "invita_si", "neutral".
func anec_verdict() -> String:
	return String(Anecdotes.current.get("verdict", "neutral"))


func anec_answer() -> String:
	return String(Anecdotes.current.get("answer", "neutral"))


## A quién le ha dado la razón Ren (nombre).
func anec_side() -> String:
	return CharacterDB.display_name(String(Anecdotes.current.get("side", "")))


func tejos_from_name() -> String:
	return CharacterDB.display_name(String(Flirting.last.get("from", "")))


func tejos_to_name() -> String:
	return CharacterDB.display_name(String(Flirting.last.get("to", "")))


## ¿Quien recibe los tejos le sigue el rollo?
func tejos_follows() -> bool:
	return bool(Flirting.last.get("follows", false))


## ¿Está delante la pareja de quien recibe los tejos? (y no es quien se lanza)
func tejos_to_partner_here() -> bool:
	var p := Romance.partner_of(String(Flirting.last.get("to", "")))
	return p != "" and p != Flirting.last.get("from", "") and p in Social.present()


func tejos_to_partner_name() -> String:
	return CharacterDB.display_name(Romance.partner_of(String(Flirting.last.get("to", ""))))


## ¿Está delante la pareja de Ren? (cuando le tiran los tejos a Ren)
func tejos_ren_partner_here() -> bool:
	var p := Romance.ren_partner()
	return p != "" and p != Flirting.last.get("from", "") and p in Social.present()


## Ren contesta a los tejos: le sigue el rollo o no.
func flirt_back(follows: bool) -> void:
	Flirting.answer(follows)


## En `ren_ve_tejos`: "a_tu_pareja" (se los tiran a tu pareja) o "tu_pareja" (tu pareja a otra persona).
func tejos_ren_sees() -> String:
	return Flirting.ren_sees()


# --- Sucesos de relación (RelationEvents) ---
# En las reglas: `sabe ruptura_kenji_yuna`, `sabe pareja_ren_yuna`, `sabe enfado_yuna_ren`,
# `flag enfadado_yuna` (enfado grave con Ren que sigue en pie).

## ¿Sigue `who` enfadado de verdad con Ren (o con `to`)?
func angry(who: String, to: String = CharacterDB.PROTAGONIST) -> bool:
	return RelationEvents.angry(who, to)


## Qué provocó el enfado que sigue en pie ("" si no hay): infiel, mentira_delatada...
func grudge_cause(who: String, to: String = CharacterDB.PROTAGONIST) -> String:
	return str(RelationEvents.grudge(who, to).get("data", {}).get("cause", ""))


## Hacen las paces: $> Story.reconcile("yuna")
func reconcile(who: String, to: String = CharacterDB.PROTAGONIST) -> void:
	RelationEvents.reconcile(who, to)


## ¿Sabe `who` que `a` y `b` lo han dejado (lo último entre ellos)?
func knows_breakup(who: String, a: String, b: String) -> bool:
	return RelationEvents.knows_last(who, "breakup", a, b)


## ¿Sabe `who` que `a` y `b` salen juntos (lo último entre ellos)?
func knows_couple(who: String, a: String, b: String) -> bool:
	return RelationEvents.knows_last(who, "couple", a, b)


## Ren se presenta a alguien que no conocía (Acquaintance): desde ya sale su nombre.
func introduce(who: String) -> void:
	Acquaintance.introduce(who)


## Ren y `who` se dan el número: ya sale en el móvil (Acquaintance).
func befriend(who: String) -> void:
	Acquaintance.befriend(who)


## ¿Tiene Ren el número de `who`? (los de siempre, sí)
func is_friend(who: String) -> bool:
	return Acquaintance.is_friend(who)


## Con quién estaba Ren en la incursión `n` (id; "" si no ha pasado).
func incursion_with(n: int = 1) -> String:
	return String(GameState.get_flag("con_incursion_%d" % n, ""))


## Su nombre, para los diálogos: «{{Story.incursion_with_name()}}: Yo lo vi».
func incursion_with_name(n: int = 1) -> String:
	return CharacterDB.display_name(incursion_with(n))


## Encuentro con un plan de los demás (WorldOutings.meet_outing): qué hacían
## (id de LifeDB.ACTIVITIES) y quién le presenta a Ren a cada extra.
var outing := ""
var introducer := ""


## Nombre de quien presenta, para los diálogos: «{{Story.introducer_name()}}: Ren, este es Daichi.»
func introducer_name() -> String:
	return CharacterDB.display_name(introducer)


## Lo que hacían, para los diálogos: «las recreativas», «patinar en Bowls»…
func outing_name() -> String:
	return Idioma.t(LifeDB.ACTIVITIES.get(outing, {}).get("name", ""))


## Por qué no puede venir a la grieta el último avisado (Schedule: "plan", "salida",
## "clase"; "" si viene).
func rift_busy() -> String:
	return RiftCall.busy_reason


## ¿Ha avisado Ren por el móvil a alguien para entrar en la grieta? (RiftCall)
func rift_called() -> bool:
	return not RiftCall.called().is_empty()


## A quién ha avisado: «Kenji y Rika».
func rift_team() -> String:
	return RiftCall.team_names()


# --- Puesta en escena ------------------------------------------------------------------------
# Comandos de escena que se escriben en los .dialogue como `$> Story.efecto("temblor")`:
# Dialogue Manager espera a que terminen antes de seguir. Los ejecuta quien muestra la
# conversación (`stage`: WorldScreen, que se registra al abrirse); sin él no hacen nada.
# El editor de escenas web los muestra como bloques (Entra, Sale, Efecto, Fondo, Esperar).

## Efectos de `efecto`.
const SCENE_EFFECTS: Array[String] = ["temblor", "destello", "negro", "vuelve"]

var stage: Object = null


## Cambia el fondo al de otra ubicación (id de LocationDB) mientras dura la
## conversación; "" vuelve al de la ubicación actual.
func fondo(location_id: String = "") -> void:
	if stage:
		await stage.scene_background(location_id)


## Entra un personaje en la conversación (su retrato, a la derecha).
func entra(id: String) -> void:
	if stage:
		await stage.scene_enter(id)


## Sale el personaje del retrato de la derecha.
func sale(id: String) -> void:
	if stage:
		await stage.scene_leave(id)


## temblor (la pantalla tiembla), destello, negro (fundido a negro) o vuelve (de negro).
func efecto(name: String) -> void:
	if stage:
		await stage.scene_effect(name)


## Pausa de `seconds` segundos.
func esperar(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func day() -> int:
	return GameState.day_number()


## Franja del día: "manana", "dia", "tarde" o "noche".
func franja() -> String:
	return GameState.slot_id()


func enemy_name() -> String:
	return CharacterDB.display_name(GameState.incursion_enemy)


func seen(cue: String) -> bool:
	return bool(GameState.get_flag(SEEN_PREFIX + cue))


# --- Planes e invitaciones (Invites) ------------------------------------------------------
# En una invitación en persona:
#   - Me apunto. [#cariñoso]
#   	$> Story.plan_answer("dia11_lago", "si")
#   - Ya he quedado para {{Story.conflict_title("dia11_lago")}}. [if Story.has_conflict("dia11_lago") /]
#   	$> Story.plan_answer("dia11_lago", "otro")
# En las respuestas del móvil (`<id>_movil_plan`, `_movil_plantado`):
#   if Story.plan_reply() == "si"   /   {{Story.plan_title()}}   /   {{Story.other_plan_title()}}

func plan_answer(plan_id: String, kind: String) -> void:
	var conflicts := Invites.conflicts(plan_id)
	Invites.answer(plan_id, kind, conflicts[0] if kind == "otro" and not conflicts.is_empty() else "")


## ¿Ha aceptado Ren otro plan que coincide de hora con `plan_id`?
func has_conflict(plan_id: String) -> bool:
	return not Invites.conflicts(plan_id).is_empty()


func conflict_title(plan_id: String) -> String:
	var c := Invites.conflicts(plan_id)
	return lower_first(Idioma.t(ChapterDB.plan(c[0]).title)) if not c.is_empty() else ""



## Veces que Ren ha dejado plantado a `who` (para reproches que van a más):
## if Story.stood_up("kenji") >= 3
func stood_up(who: String) -> int:
	return Invites.stood_up(who)

func said_yes(plan_id: String) -> bool:
	return Invites.said_yes(plan_id)


## Respuesta que se está contando en el móvil ("si", "no", "otro", "perdon", "olvido").
func plan_reply() -> String:
	return Invites.current_reply


## Plan de la respuesta en curso (o `plan_id`), en minúscula para meterlo en una frase.
func plan_title(plan_id: String = "") -> String:
	var id := plan_id if plan_id != "" else Invites.current_plan
	return lower_first(Idioma.t(ChapterDB.plan(id).get("title", "")))


## Con quién está peleado quien ha dicho «pelea» a un plan de Ren (su nombre).
func feud_name() -> String:
	return CharacterDB.display_name(Invites.feud_with)


## Con quién está peleado `who` ahora ("" si con nadie; el último si son varios).
func feud_of(who: String) -> String:
	var list := NpcLife.feuds_of(who)
	return CharacterDB.display_name(list.back()) if not list.is_empty() else ""


## ¿Se conocen `a` y `b`? (los demás también conocen a gente sin Ren, NpcLife)
func know_each_other(a: String, b: String) -> bool:
	return NpcLife.knows(a, b)


func other_plan_title() -> String:
	return lower_first(Idioma.t(ChapterDB.plan(Invites.other_plan).get("title", "")))


## ¿Hizo Ren otro plan a la misma hora que `plan_id`? (para el reproche en persona)
func went_instead(plan_id: String) -> String:
	var id := Invites.done_instead(plan_id)
	return lower_first(Idioma.t(ChapterDB.plan(id).get("title", ""))) if id != "" else ""


## «Comer en Westlake con Yuna» → «comer en Westlake con Yuna» (para meterlo en una frase).
## Si empieza por un nombre se queda igual (en inglés: «Akane's gig», «Lega match»).
func lower_first(text: String) -> String:
	var first := text.get_slice(" ", 0).get_slice("'", 0)
	if first in PROPER_STARTS or CharacterDB.id_from_name(first) != "":
		return text
	return text.left(1).to_lower() + text.substr(1)


const PROPER_STARTS := ["Lega", "Westlake", "Bowls", "Colinas", "Egaleo", "Pidl"]


## Planes que propone Ren (Invites.ren_invite), en `<id>_quedar` y `<id>_quedada`:
##   if Story.plan_reply() == "si"  ("si" | "no" | "ocupado" | "ya" | "pelea": va alguien
##   con quien está peleado, Story.feud_name())
##   ¿Te vienes a {{Story.plan_title()}} {{Story.plan_when()}}?
func plan_when() -> String:
	var p := ChapterDB.plan(Invites.current_plan)
	if p.is_empty() or p.slots.is_empty():
		return ""
	return Invites.when_phrase(int(p.day), p.slots[0])


## Actividad del plan de Ren en curso ("cine", "westlake"...), o "".
func activity() -> String:
	return ChapterDB.plan(Invites.current_plan).get("activity", "")


## Quién más ha dicho que sí al plan de Ren en curso («Kenji y Rika»), sin contar a `who`.
func other_guests(who: String = "") -> String:
	var names: Array = ChapterDB.plan(Invites.current_plan).get("cast", []).filter(func(w: String) -> bool: return w != who) \
			.map(func(w: String) -> String: return CharacterDB.display_name(w))
	return Idioma.lista(names)


## ¿El plan en curso lo propuso Ren? (para el reproche: «¡Me invitaste tú!»)
func plan_is_ren() -> bool:
	return Invites.is_ren(Invites.current_plan)


# --- Selector ---------------------------------------------------------------------------

## Momento del selector para una acción del menú y el resultado de Social.
func moment_for(action: String, result: String = Social.OK) -> String:
	var base: String = ACTION_MOMENTS.get(action, action)
	if result == Social.REFUSED:
		return "no_quiere"
	if result == Social.TIRED:
		return "harto_" + base
	return base


## Elige el cue de `who` para `moment`. Devuelve {resource, cue} o {} si no hay.
## `context` añade datos del momento (p. ej. {"resultado": "gana"}).
func pick(who: String, moment: String, context: Dictionary = {}) -> Dictionary:
	var best: Array[Dictionary] = []
	for c: Dictionary in candidates(who, moment, context):
		if c.best:
			best.append(c.rule)
	if best.is_empty():
		return {}
	var chosen: Dictionary = best[_rng.randi_range(0, best.size() - 1)]
	speaker = CharacterDB.display_name(who)
	return {"resource": resource(chosen.file), "cue": chosen.cue}


## Todas las reglas que se consideran para `who` y `moment`, con su puntuación:
## [{rule, score, best}] (ver StoryRules.candidates). `state` permite evaluar con un
## estado simulado (pruebas, editor de diálogos); por defecto, la partida actual.
func candidates(who: String, moment: String, context: Dictionary = {}, state: Object = null) -> Array[Dictionary]:
	return _rules.candidates(who, moment, context, state if state != null else self)


## Índice de la fase actual en GameState.PHASES (para comparar fases).
func phase_index() -> int:
	return GameState.PHASES.find(GameState.phase)


## Recurso de un cue concreto (para escenas de guion que no pasan por el selector).
func has_cue(cue_name: String) -> bool:
	return _rules.cue_files.has(cue_name)


func cue(cue_name: String) -> Dictionary:
	if not _rules.cue_files.has(cue_name):
		push_error("Story: cue desconocido '%s'" % cue_name)
		return {}
	return {"resource": resource(_rules.cue_files[cue_name]), "cue": cue_name}


func mark_seen(cue_name: String) -> void:
	GameState.set_flag(SEEN_PREFIX + cue_name)


## Cambia el recurso de un archivo por uno recompilado (DialogueEdit).
func replace_resource(file: String, res: DialogueResource) -> void:
	_resources[file] = res


func resource(file: String) -> DialogueResource:
	if not _resources.has(file):
		_resources[file] = load(DIALOGUE_DIR + file + ".dialogue")
	return _resources[file]


## Veces que Ren ha hecho hoy con `who` la acción de este momento (incluida la actual).
func times_today(who: String, moment: String) -> int:
	var action := ""
	for a: String in ACTION_MOMENTS:
		if moment.ends_with(ACTION_MOMENTS[a]):
			action = a
	if action == "":
		return 0
	return GameState.events.count({"kind": action, "actor": CharacterDB.PROTAGONIST,
			"target": who, "date": GameState.date})
