class_name TutorialDB
extends RefCounted
## Fichas de ayuda (Tutorial): título, zona y unas líneas cortas. Salen la primera
## vez que pasa lo que explican (ver `Tutorial.world_next`, `combat_next` y
## `dungeon_next`) y se pueden releer en Móvil → Guía. El orden de `ORDER` es el
## de la Guía y el de prioridad cuando hay varias pendientes (sale solo una).
##
## Para añadir una: métela aquí y dale su condición en Tutorial.

const AREAS := {"mundo": "Día a día", "gente": "Relaciones", "combate": "Combate", "mazmorra": "Mazmorra"}

const CARDS := {
	# --- Día a día -----------------------------------------------------------------------
	"mundo": {"area": "mundo", "title": "Leganés, sitio a sitio", "lines": [
		"Estás en un sitio. Quien esté aquí se puede elegir (clic, toque o flechas) para hablar o hacer algo con él.",
		"Abajo tienes los atajos: [T] móvil, [M] mapa, [P] esperar.",
		"Cuando hay un objetivo, un aviso te dice adónde ir.",
	]},
	"mapa": {"area": "mundo", "title": "El mapa", "lines": [
		"Elige un sitio para ir. Ir de un lado a otro no gasta tiempo.",
		"Lo que pasa el tiempo son las clases, los planes, entrenar y esperar.",
		"Cada uno está en un sitio según la hora y el día: si no ves a alguien, estará en otro.",
	]},
	"conversacion": {"area": "mundo", "title": "Hablar y elegir", "lines": [
		"[Saltar] corre hasta la siguiente elección y [Auto] pasa las frases solo.",
		"Cuando eliges qué decir, cuenta el tono: bromista, franco, cortante… Cada uno se lo toma a su manera.",
		"Los que están delante también lo oyen y reaccionan.",
	]},
	"tiempo": {"area": "mundo", "title": "Las franjas del día", "lines": [
		"El día va por franjas: mañana, día, tarde y noche.",
		"[P] Esperar pasa a la siguiente. De noche, Ren vuelve a casa y duerme hasta mañana.",
		"En casa, la cama sirve para echarse una siesta (pasa la franja) o dormir.",
	]},
	"movil": {"area": "mundo", "title": "El móvil", "lines": [
		"[T] lo abre. El número sobre el botón son los mensajes sin leer.",
		"Mensajes: contesta a lo que te escriben. Contactos: escribe tú a quien tengas el número.",
		"Agenda y Misiones: lo que tienes hoy y los próximos días. Guía: estas fichas, para releerlas.",
	]},
	"clases": {"area": "mundo", "title": "Las clases", "lines": [
		"De lunes a viernes por la mañana hay clase en el instituto.",
		"Ir a clase ocupa la mañana. Por la tarde tienes el resto del día libre.",
	]},
	"planes": {"area": "mundo", "title": "Planes", "lines": [
		"Te proponen planes en persona o por el móvil, para una franja y un sitio. Contesta sí o no.",
		"Si dices que sí, el plan empieza al llegar al sitio a esa hora. Si dices que sí y no vas, te lo echarán en cara.",
		"Tú también puedes proponer: en el menú de alguien, «Quedar». A veces coinciden dos planes y toca elegir.",
	]},
	"grieta": {"area": "mundo", "title": "La grieta", "lines": [
		"Antes de entrar, avisa por el móvil a quien quieras que venga.",
		"Después, aquí mismo, pulsa [G] La grieta. Al salir habrá pasado una franja.",
	]},
	# --- Relaciones ----------------------------------------------------------------------
	"relaciones": {"area": "gente", "title": "Cómo te ven", "lines": [
		"Cada uno tiene su afecto, su confianza y su respeto hacia Ren, y su ánimo del día.",
		"Suben y bajan con lo que dices y haces, y con lo que hacen los demás.",
		"Móvil → Relaciones: cómo está cada uno contigo.",
	]},
	"contactos": {"area": "gente", "title": "Conocer a alguien", "lines": [
		"Conocer a alguien no es tener su número. Primero, preséntate.",
		"Cuando haya algo de confianza, pídeselo. Puede decirte que no.",
		"Solo puedes escribir por el móvil a quien está en Contactos.",
	]},
	# --- Combate -------------------------------------------------------------------------
	"combate": {"area": "combate", "title": "Combate por turnos", "lines": [
		"Cada uno elige qué hace en su turno. Arriba eliges el comando y abajo, cómo.",
		"Atacar: un golpe con lo que tengas a mano. Defender: te cubres y el siguiente golpe hace menos daño. Huir: abandonar.",
		"Arriba, los PV de los rivales; a la derecha, tu grupo. [Tab] o un clic en una ficha: su estado.",
	]},
	"habilidades": {"area": "combate", "title": "Habilidades y PM", "lines": [
		"Habilidad: las técnicas de quien tiene el turno. Gastan PM, y algunas tardan unos turnos en recargarse.",
		"La descripción dice qué hace y a quién afecta: no todas sirven contra todo.",
	]},
	"objetos": {"area": "combate", "title": "Objetos", "lines": [
		"Objeto: lo que llevas en el inventario, como las curas. Eliges el objeto y sobre quién.",
		"Lo que gastes en combate se pierde: guárdalo para cuando haga falta.",
	]},
	"estados": {"area": "combate", "title": "Estados", "lines": [
		"Algunas habilidades dejan estados, buenos o malos. Salen como marcas en las fichas y duran unos turnos.",
		"En la ficha de cada uno ([Tab]) ves qué hace cada estado.",
	]},
	"emboscada": {"area": "combate", "title": "Emboscada", "lines": [
		"Te han pillado por la espalda: los rivales atacan primero.",
		"Si chocas tú con ellos, o te alcanzan de frente o de lado, empiezas tú.",
	]},
	"analizar": {"area": "combate", "title": "Analizar", "lines": [
		"Con el escáner, Analizar descubre algo de un rival al azar. No gasta el turno (una vez por turno).",
		"Lo que sabes de cada criatura queda en Móvil → Criaturas.",
	]},
	"capturar": {"area": "combate", "title": "Capturar", "lines": [
		"Con el capturador cargado, Capturar intenta encerrar a una criatura. Cuanto más débil esté, más fácil.",
		"Gasta la carga salga bien o mal. Se recarga en casa ([R]) o pidiéndoselo a alguien del grupo.",
	]},
	# --- Mazmorra ------------------------------------------------------------------------
	"mazmorra": {"area": "mazmorra", "title": "Moverse por la mazmorra", "lines": [
		"Se anda por casillas. [W]/[S] o ↑/↓: avanzar y retroceder. [A]/[D] o ←/→: girar. [Q]/[E]: paso de lado.",
		"En el móvil, la cruceta. [M]: mapa de la planta. [Tab]: estado del grupo.",
	]},
	"usar": {"area": "mazmorra", "title": "Lo que tienes delante", "lines": [
		"Lo que está justo delante se marca con un recuadro. [Espacio] (o tocarlo) lo usa.",
		"Así se abren puertas, se cogen objetos, se accionan palancas y se lucha. Algunas puertas piden tarjeta.",
	]},
	"criaturas": {"area": "mazmorra", "title": "Criaturas a la vista", "lines": [
		"Las criaturas se ven antes de luchar. Algunas patrullan: dan un paso cada vez que das uno tú.",
		"Si una te alcanza por la espalda, te embosca y ataca primero. Vigila los pasillos.",
	]},
	"guardado": {"area": "mazmorra", "title": "Terminales", "lines": [
		"Las terminales son puntos de guardado: al usarlas se guarda la partida y lo que llevas queda a salvo.",
	]},
	"salir": {"area": "mazmorra", "title": "Salir", "lines": [
		"Desde una zona de extracción (el círculo cian) sales con todo lo conseguido.",
		"Si sales desde otro sitio, pierdes lo que hayas ganado desde la última terminal. Salir pasa una franja.",
	]},
	"escaner": {"area": "mazmorra", "title": "El escáner", "lines": [
		"[F] lanza un pulso que recorre los pasillos y marca lo que hay cerca. Con una criatura delante, la analiza.",
		"Tiene cargas para cada incursión. Las baterías (salen en las cajas) le dan más.",
	]},
}

const ORDER := ["mundo", "mapa", "conversacion", "tiempo", "movil", "clases", "planes", "relaciones", "contactos",
	"grieta", "combate", "habilidades", "objetos", "estados", "emboscada", "analizar", "capturar",
	"mazmorra", "usar", "criaturas", "guardado", "salir", "escaner"]


## Textos cambiados sobre la marcha (DialogueEdit, solo en pruebas): "id/title" o "id/<n>" → texto.
static var edits := {}


static func card(id: String) -> Dictionary:
	if not CARDS.has(id):
		return {}
	var c: Dictionary = CARDS[id].duplicate(true)
	if edits.has(id + "/title"):
		c.title = edits[id + "/title"]
	for i in (c.lines as Array).size():
		if edits.has("%s/%d" % [id, i]):
			c.lines[i] = edits["%s/%d" % [id, i]]
	return c
