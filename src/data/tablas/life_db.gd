class_name LifeDB
extends RefCounted
## Datos de la vida de los demás sin Ren (NpcLife): quién se conoce al empezar,
## qué planes hacen entre ellos, cómo hablan según su carácter y cuándo se pelean.
## Valores PROVISIONALES (sin simular).

## Los de la edad de Ren que hacen planes entre ellos (sin las madres).
const CAST: Array[String] = ["kenji", "yuna", "rika", "shiori", "akane"]
## Amigos de sus amigos que Ren no conoce y que no salen por el mapa (CharacterDB
## `offscreen`): entran en los planes de su amigo y en las relaciones (Bonds).
const OFFSCREEN: Array[String] = ["daichi", "nanami", "sora", "takumi", "hana"]

## Quién se conoce al empezar la partida. Yuna es nueva en el instituto: solo
## conoce a Kenji (y a Hana, del taekwondo). Los demás la van conociendo.
const KNOWN_AT_START := [
	["kenji", "rika"], ["kenji", "shiori"], ["kenji", "akane"], ["kenji", "yuna"],
	["rika", "shiori"], ["rika", "akane"], ["shiori", "akane"],
	["akane", "daichi"], ["rika", "nanami"], ["shiori", "sora"], ["kenji", "takumi"], ["yuna", "hana"],
]

# --- Planes sin Ren ------------------------------------------------------------------

## Cuántos planes hacen al día (entre semana / fin de semana) y de cuántos.
const OUTINGS_WEEKDAY := Vector2i(1, 2)
const OUTINGS_WEEKEND := Vector2i(2, 3)
const GROUP_SIZE := Vector2i(2, 4)
## Quien organiza se trae a alguien que el resto no conoce (si tiene a quién).
const BRING_STRANGER_CHANCE := 0.35
## Entre semana por la mañana hay clase: no hay planes.
const WEEKDAY_SLOTS: Array[String] = ["dia", "tarde", "noche"]
const WEEKEND_SLOTS: Array[String] = ["manana", "dia", "tarde", "noche"]
## Los días del guion (pasos con Ren) solo quedan por la noche.
const GUIDED_DAY_SLOTS: Array[String] = ["noche"]

## Planes que hacen: dónde y cuándo, y qué gustos de la ficha (`likes`) encajan
## (basta con que una palabra de `likes` aparezca en uno de sus gustos).
const ACTIVITIES := {
	"recreativas": {"name": "las recreativas", "place": "galeria", "slots": ["tarde", "noche"], "likes": ["recreativas", "videojuegos", "juegos"]},
	"tiendas": {"name": "de tiendas", "place": "galeria", "slots": ["manana", "dia", "tarde"], "likes": ["moda", "accesorios", "ropa"]},
	"westlake": {"name": "algo en Westlake", "place": "lago", "slots": ["dia", "tarde", "noche"], "likes": ["planes", "comer"]},
	"bowls": {"name": "patinar en Bowls", "place": "parque", "slots": ["dia", "tarde"], "likes": ["patinar", "deporte", "skate"]},
	"voley": {"name": "vóley en Colinas", "place": "plaza", "slots": ["manana", "dia", "tarde"], "likes": ["deporte", "vóley", "taekwondo"]},
	"biblioteca": {"name": "estudiar en Egaleo", "place": "campus", "slots": ["manana", "dia", "tarde"], "likes": ["libros", "leyendas", "historia", "leer"]},
	"musica": {"name": "un concierto en Zarzaquemada", "place": "estacion", "slots": ["noche"], "likes": ["música", "punk", "rap", "batería", "metal"]},
	# Solo para los planes fijos (sin franjas: no sale al azar).
	"optativa": {"name": "Psicología, la optativa", "place": "", "slots": [], "likes": []},
}

## Planes fijos (los manda el guion, no el azar). Yuna es nueva y está en 2.º A con
## Kenji; el jueves de la vuelta a clase coincide con Rika y Shiori en la optativa
## (Ren hace otra): el lunes siguiente, cuando Ren la conoce, ellas ya la conocen.
## No se pueden anular (Ren no los ve: `place` vacío = no es un sitio del mapa).
const FIXED := [
	{"day": 4, "slot": "manana", "activity": "optativa", "who": ["yuna", "rika", "shiori"]},
]

# --- Cómo hablan ---------------------------------------------------------------------

## En cada plan hay entre estas intervenciones; en cada una alguien dice algo con
## un estilo y los demás reaccionan según su ficha (Social.on_line), a medias.
const EXCHANGES := Vector2i(3, 6)
const LINE_WEIGHT := 0.5
## Probabilidad de cada estilo según el carácter (`traits`, 0..100): peso · rasgo,
## o, con peso negativo, |peso| · (100 − rasgo). Más una base para todos.
const LINE_STYLES := {
	"bromista": {"humor": 1.0},
	"desenfadado": {"extroversion": 0.6, "humor": 0.4},
	"cariñoso": {"empatia": 1.0},
	"franco": {"franqueza": 1.0},
	"cortante": {"franqueza": 0.4, "orgullo": 0.4, "paciencia": -0.6},
	"sarcástico": {"humor": 0.4, "orgullo": 0.4, "empatia": -0.3},
	"provocador": {"impulsividad": 0.6, "orgullo": 0.4},
	"reservado": {"extroversion": -0.8},
	"curioso": {"curiosidad": 1.0},
	"dominante": {"orgullo": 0.6, "empatia": -0.5},
}
const STYLE_BASE := 10.0
## El ánimo cambia cómo hablan (multiplica el peso del estilo).
const MOOD_STYLES := {
	"irritado": {"cortante": 2.5, "sarcástico": 1.5, "provocador": 1.8, "cariñoso": 0.4},
	"alegre": {"bromista": 1.5, "desenfadado": 1.5, "cariñoso": 1.3, "cortante": 0.5},
	"triste": {"reservado": 2.0, "cortante": 1.3, "bromista": 0.5},
	"ansioso": {"reservado": 1.5, "cortante": 1.3},
}

## Afinidad de carácter (`likes_in_people` de la ficha: rasgo -> peso): cuánto le
## gusta a alguien cómo es otro. Al conocerse cuenta entera (primera impresión,
## hasta ±FIRST_IMPRESSION_MAX de afecto); en cada plan, a esta fracción.
const FIRST_IMPRESSION_MAX := 8.0
const AFFINITY_PER_OUTING := 0.25
## Pasarlo bien (la actividad le gusta) o mal (la odia): afecto hacia los demás.
const FUN_AFFECTION := 1.0
## Chispa en un plan: con afecto de esto o más y si le atrae ese género.
const SPARK_AFFECTION := 30.0
const SPARK_CHANCE := 0.25
const SPARK_AMOUNT := Vector2i(1, 3)

# --- Peleas --------------------------------------------------------------------------

## Se pelean si uno siente esto por el otro (resentimiento o afecto).
const FEUD_RESENTMENT := 30.0
const FEUD_AFFECTION := -25.0
## Cada noche se les pasa un poco (resentimiento de los dos lados).
const FEUD_COOLDOWN := 1.0
## Hacen las paces cuando los dos bajan de esto (y el afecto no es negativo).
const PEACE_RESENTMENT := 12.0

# --- Mensajes a Ren ------------------------------------------------------------------

## Uno de los que fue le cuenta el plan de ayer (a veces), si es amigo de Ren.
const TELL_CHANCE := 0.35
const OUTING_GOOD: Array[String] = [
	"Ayer fui a %s con %s. Muy bien, la verdad. La próxima te vienes.",
	"Plan de ayer: %s con %s. Top.",
	"Ayer, %s con %s. Me lo pasé genial, que lo sepas.",
]
const OUTING_BAD: Array[String] = [
	"Ayer fui a %s con %s. Mejor no te cuento.",
	"Lo de ayer, %s con %s... Regular. Por no decir otra cosa.",
]
## Ayer conoció a alguien (`%s` = su nombre, quién es).
const MET_GOOD: Array[String] = [
	"Ayer conocí a %s (%s). Me cayó muy bien.",
	"Por cierto, ayer conocí a %s (%s). Majísimo todo.",
]
const MET_BAD: Array[String] = [
	"Ayer conocí a %s (%s). No sé, no me terminó de cuadrar.",
]
## Un tercero le cuenta a Ren que dos se han peleado o que ya se hablan.
const FEUD_NEWS: Array[String] = [
	"Oye, %s y %s se han peleado. No se pueden ni ver. Ojo con juntarlos.",
	"Mal rollo: %s y %s no se hablan. No preguntes. Bueno, pregunta, pero no por aquí.",
]
const PEACE_NEWS: Array[String] = [
	"%s y %s ya se vuelven a hablar. Menos mal, loco.",
	"Buenas noticias: %s y %s han hecho las paces.",
]
