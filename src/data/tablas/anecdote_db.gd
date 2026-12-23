class_name AnecdoteDB
extends RefCounted
## Anécdotas de las quedadas sin Ren (ver Anecdotes): qué cuenta como algo que
## contar, cuánto pesa, quién lo cuenta, cuándo y qué le pregunta a Ren. Valores
## provisionales. Los textos están en src/dialogue/anecdotas.dialogue (y la voz de
## cada uno en su `<id>_anecdota_entrada` / `<id>_anecdota_respuesta`).

## Lo que puede pasar en una quedada. `sev` = lo gordo que es (0 una tontería, 3
## algo muy gordo); `ask` = qué le preguntan a Ren («bando»: con quién va,
## «pareja»: si los ve juntos, «invita»: si se viene la próxima, "" nada);
## `ask_chance` = cuántas veces lo preguntan.
const KINDS := {
	"suceso": {"sev": 0, "ask": "", "ask_chance": 0.0},
	"bien": {"sev": 0, "ask": "invita", "ask_chance": 0.35},
	"risas": {"sev": 0, "ask": "invita", "ask_chance": 0.25},
	"aburrido": {"sev": 0, "ask": "", "ask_chance": 0.0},
	"conocer": {"sev": 1, "ask": "", "ask_chance": 0.0},
	"chispa": {"sev": 1, "ask": "pareja", "ask_chance": 0.6},
	"roce": {"sev": 1, "ask": "bando", "ask_chance": 0.35},
	"paces": {"sev": 1, "ask": "", "ask_chance": 0.0},
	"tejos_corte": {"sev": 1, "ask": "", "ask_chance": 0.0},
	"tejos_sigue": {"sev": 2, "ask": "pareja", "ask_chance": 0.6},
	"discusion": {"sev": 2, "ask": "bando", "ask_chance": 0.7},
	"pelea": {"sev": 3, "ask": "bando", "ask_chance": 0.85},
	"celos": {"sev": 3, "ask": "bando", "ask_chance": 0.7},
	"ruptura": {"sev": 3, "ask": "bando", "ask_chance": 0.6},
}

## Probabilidad de que se lo cuenten a Ren según lo gordo que es (antes de lo
## charlatán que sea quien lo cuenta).
const TELL_CHANCE := [0.15, 0.4, 0.7, 0.95]
## Lo charlatán: 0.5 + extroversión/100 + afecto por Ren/200 (más o menos 0.5..1.6).
const CHATTY_BASE := 0.5
## Peso de cada papel al elegir quién lo cuenta: quien lo ha sufrido se desahoga,
## quien la ha liado lo cuenta menos, los demás lo cotillean.
const ROLE_WEIGHT := {"a": 0.6, "b": 1.4, "c": 1.2, "testigo": 1.0}
## Cuántas historias le llegan a Ren al día como mucho (las más gordas primero) y
## si algo es muy gordo (sev 3), también la otra versión (otra persona implicada).
const MAX_PER_DAY := 3
const SECOND_VERSION_SEV := 3
## Con algo gordo (sev >= 2), quien lo cuenta abre con su `<id>_anecdota_entrada`.
const OPENER_SEV := 2
## Si quien lo cuenta tiene mala sangre con el culpable, le suelta algo (insulto):
## probabilidad base por gravedad, más con franqueza e impulsividad.
const INSULT_CHANCE := [0.0, 0.35, 0.6, 0.85]
## Algo sin más (sev 0) de una quedada solo si de esa no se cuenta nada más.
## Una de cada tantas quedadas pasa algo tonto que contar (un suceso).
const SUCESO_CHANCE := 0.45

## Cuándo lo cuentan: lo gordo, nada más levantarse; lo demás, en una franja al
## azar del día (índices de GameState.TIME_SLOTS: 0 mañana … 3 noche).
const SLOT_BY_SEV := [[0, 1, 2, 3], [0, 1, 2], [0, 1], [0]]

## Detección en la quedada (cambios que devuelve Social.on_line hacia quien habla).
const CLASH_STYLES: Array[String] = ["cortante", "sarcástico", "provocador", "dominante", "franco"]
const FUN_STYLES: Array[String] = ["bromista", "desenfadado"]
const CLASH_MIN := 1.0      ## lo que le tiene que sentar mal a alguien para que sea un roce
const CLASH_BIG := 2.5      ## o, de una vez o en dos roces, una discusión
const LAUGH_MIN := 1.5      ## lo que tiene que gustar una broma para contarla

## La pregunta sin contestar caduca a la mañana siguiente. Si era algo gordo y
## Ren le deja en visto, sienta un poco mal.
const SEEN_COST := {"afecto": -1.0}
## Efectos de lo que contesta Ren (provisionales).
## bando: con quien cuenta la historia («a_favor» = le da la razón a su lado).
const ANSWER := {
	"a_favor": {"afecto": 2.0, "confianza": 2.0},
	"en_contra": {"afecto": -2.0, "confianza": -1.0, "respeto": 1.0},
	"neutral": {},
}
## A quien Ren le da la razón (o se la quita), si no es quien lo cuenta, se
## puede enterar.
const SIDE_GETS_BACK := 0.35
const SIDE_WITH := {"afecto": 2.0}
const SIDE_AGAINST := {"afecto": -2.0, "resentimiento": 1.0}
## pareja: lo que Ren opina se cuela (anima o desanima un poco).
const MATCH_YES := {"atraccion": 2.0}
const MATCH_NO := {"atraccion": -2.0}

## Cómo se dice cada plan en una frase («ayer, en las recreativas»).
const ACTIVITY_PHRASE := {
	"recreativas": "en las recreativas",
	"tiendas": "de tiendas",
	"westlake": "en Westlake",
	"bowls": "patinando en Bowls",
	"voley": "jugando al vóley en Colinas",
	"biblioteca": "estudiando en Egaleo",
	"musica": "en el concierto",
	"optativa": "en Psicología",
}


static func kind(id: String) -> Dictionary:
	return KINDS.get(id, KINDS.suceso)


static func sev(id: String) -> int:
	return int(kind(id).sev)
