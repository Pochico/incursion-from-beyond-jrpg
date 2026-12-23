class_name Chapter1Plans
extends RefCounted
## Planes del capítulo 1: los que propone alguien (PLANS) y los que puede proponer Ren (REN_ACTIVITIES, REN_MISSED_TEXT). Ver ChapterDB e Invites.
## Lo lee ChapterDB (src/data/tablas/chapter_db.gd), que es la puerta de entrada: usa
## ChapterDB.PLANS y sus funciones, no esta clase directamente.

# --- Planes (no obligatorios) ------------------------------------------------------------
#
# Fuera de los días con guion (1 y 8, ChapterDB.GUIDED_DAYS) el juego es libre. Cada día hay planes que alguien propone
# (mensaje al móvil por la mañana y aviso «Planes de hoy»). Ninguno es
# obligatorio: si Ren va a `target` en una de las franjas `slots` (sin `slots`,
# cualquiera menos la noche) el día `day` (sin `day`, cualquiera), se juegan sus
# escenas, como en los pasos del guion. Cada plan se hace una vez.
#   phase / before_phase  solo desde esa fase / antes de esa fase
#   min_day               solo desde ese día (los planes sin `day`)
#   days_after_phase      solo al menos N días después de empezar `phase`
#   there_anyway          de `cast`, quien está ahí por su cuenta aunque aún no sea del
#                         grupo (Yuna en Mates, con la clase de Kenji, o en el bar de sus
#                         padres): Kenji no tiene que preguntar si viene (Tagalong)
#   after_plan            solo si ya se hizo ese plan, y desde el día siguiente
#                         (los segundos momentos con cada personaje van tras el primero)
#   Un plan con `invite` de alguien que aún no es amigo de Ren (Acquaintance) no sale.
#   invite                quién lo propone y cómo (ver Invites):
#                           from, text  mensaje que lo propone
#                           via         "mensaje" (por defecto) o "persona": te lo
#                                       propone al hablar con él o en otra escena
#                           at          franja en la que llega el mensaje (sin `at`, por
#                                       la mañana); en persona, la última para proponerlo
#                                       en persona (sin `at`, la franja del plan)
#                           text_late   mensaje si iba a decírtelo en persona y no os visteis
#   missed_text           mensaje de quien invitó si Ren dijo que sí y no fue
#   cast                  quién está en la escena (reaccionan a las opciones)
#   advance_time          al terminar pasa a la franja siguiente (es una actividad)
#   sets_phase            al terminar, la historia avanza a esa fase

const PLANS := {
	# --- Semana de la vuelta a clase (días 2 a 7). Yuna aún no sale: Ren la conoce el día 8. ---
	"dia2_libros": {
		"title": "Comprar los libros con Rika", "day": 2, "slots": ["tarde"], "target": "galeria",
		"cast": ["rika"],
		"scenes": [{"cue": "dia2_libros", "npc": "rika"}],
		"invite": {"from": "rika", "text": "¿Vamos esta tarde a Parquesur a por los libros? Si voy sola me compro unas botas en vez de libros."},
		"missed_text": "Me dijiste que venías... Al final me he comprado las botas. Y ningún libro.",
		"advance_time": true,
	},
	"dia3_biblioteca": {
		"title": "Sacarse el carnet de la biblioteca con Shiori", "day": 3, "slots": ["dia"], "target": "campus",
		"cast": ["shiori"],
		"scenes": [{"cue": "dia3_biblioteca", "npc": "shiori"}],
		"invite": {"from": "shiori", "text": "Hoy a mediodía voy a hacerme el carnet de la biblioteca de Egaleo. Este año vas a tener que estudiar. Deberías tener uno."},
		"missed_text": "Te he esperado en la puerta diez minutos. Me lo he hecho sola. Eran dos minutos de trámite.",
		"advance_time": true,
	},
	"dia3_bases": {
		"title": "Escuchar lo que ha grabado Kenji en verano", "day": 3, "slots": ["tarde"], "target": "parque",
		"cast": ["kenji"],
		"scenes": [{"cue": "dia3_bases", "npc": "kenji"}],
		"invite": {"from": "kenji", "text": "Esta tarde en la Ribera. Traigo el altavoz y lo que grabé en verano. No acepto un no."},
		"missed_text": "Te he esperado en la Ribera una hora, loco. Me he puesto las bases yo solo.",
		"advance_time": true,
	},
	"dia4_historia": {
		"title": "Historia a primera hora", "day": 4, "slots": ["manana"], "target": "instituto",
		"cast": ["rika", "shiori"],
		"scenes": [{"cue": "dia4_historia", "npc": "rika"}],
		"invite": {"from": "rika", "text": "Hoy Historia a primera. ¿Me guardas sitio? Que llego justa."},
		"missed_text": "Me has dejado sola en Historia. Con Shiori. Que hoy está de un borde...",
		"advance_time": true,
	},
	"dia5_colinas": {
		"title": "Pipas en Colinas", "day": 5, "slots": ["tarde"], "target": "plaza",
		"cast": ["kenji", "rika", "shiori"],
		"scenes": [{"cue": "dia5_colinas", "npc": "kenji"}],
		"invite": {"from": "kenji", "text": "Viernes, loco. Esta tarde pipas en Colinas. Vienen Rika y Shiori."},
		"missed_text": "¿Dónde te has metido? Nos hemos comido las pipas sin ti. Todas.",
		"advance_time": true,
	},
	"dia6_comida": {
		"title": "Comer con mamá, que libra", "day": 6, "slots": ["dia"], "target": "casa",
		"cast": ["madre_ren"],
		"scenes": [{"cue": "dia6_comida", "npc": "madre_ren"}],
		"invite": {"from": "madre_ren", "text": "Hoy libro, cariño. ¿Comemos juntos? Hago macarrones con chorizo."},
		"missed_text": "Me he comido los macarrones sola. Bueno, la mitad. La otra mitad está en la nevera.",
		"advance_time": true,
	},
	"dia7_recreativas": {
		"title": "Recreativas con Kenji y Rika", "day": 7, "slots": ["tarde"], "target": "galeria",
		"cast": ["kenji", "rika"],
		"scenes": [{"cue": "dia7_recreativas", "npc": "rika"}],
		"invite": {"from": "rika", "text": "¿Recreativas esta tarde? Kenji dice que me gana al de baile. Necesito testigos."},
		"missed_text": "Le he ganado a Kenji al de baile y no estabas para verlo. Nadie me cree.",
		"advance_time": true,
	},
	# --- Día 9 (martes) ---
	"dia9_clase": {
		"title": "Matemáticas II", "day": 9, "slots": ["manana"], "target": "instituto",
		"cast": ["kenji", "yuna", "rika", "shiori"], "there_anyway": ["yuna"],
		"scenes": [
			{"cue": "dia9_clase", "npc": "rika"},
			{"cue": "dia9_clase_fundido", "black": true},
		],
		"invite": {"from": "rika", "text": "¿Vienes a mates? Necesito que alguien me sople lo de las derivadas. Del uno al quince, Ren. DEL UNO AL QUINCE."},
		"missed_text": "¿Me dices que vienes y no vienes? Me ha sacado a la pizarra, Ren. A MÍ. Delante de todos.",
		"advance_time": true,
	},
	"dia9_charla": {
		"title": "Charla de leyendas urbanas", "day": 9, "slots": ["dia"], "target": "campus",
		"cast": ["shiori"],
		"scenes": [{"cue": "dia9_charla", "npc": "shiori"}],
		"invite": {"from": "shiori", "text": "Hoy a mediodía hay una charla en Egaleo: «Leyendas del sur de Madrid». Quedan sillas libres. No es una invitación. Es información."},
		"missed_text": "Dijiste que vendrías. He guardado la silla de al lado hasta que empezó. Luego se ha sentado un señor que olía a sopa.",
		"advance_time": true,
	},
	"dia9_bowls": {
		"title": "Patinar en Bowls", "day": 9, "slots": ["tarde"], "target": "parque",
		"cast": ["kenji", "yuna", "akane"],
		"scenes": [{"cue": "dia9_bowls", "npc": "kenji"}],
		"invite": {"from": "kenji", "text": "Esta tarde, Bowls. Traigo el patín y el altavoz. Viene Yuna. No acepto un no por respuesta."},
		"missed_text": "Loco, ¿dónde estás? Te hemos guardado un bocadillo. Bueno, ya no. Pero te lo guardamos.",
		"advance_time": true,
	},
	# --- Día 10 (miércoles) ---
	"dia10_clase": {
		"title": "Clase (dicen que hay examen sorpresa)", "day": 10, "slots": ["manana"], "target": "instituto",
		"cast": ["kenji", "yuna", "rika", "shiori"], "there_anyway": ["yuna"],
		"scenes": [{"cue": "dia10_clase", "npc": "shiori"}],
		"invite": {"from": "shiori", "text": "Hoy hay examen sorpresa en mates. Lo sé porque la profesora lleva dos días sin sonreír. Tú verás."},
		"missed_text": "El examen no contaba, pero tu silla vacía sí la ha visto todo el mundo. Te dije que había examen.",
		"advance_time": true,
	},
	"dia10_voley": {
		"title": "Vóley en Colinas", "day": 10, "slots": ["dia"], "target": "plaza",
		"cast": ["rika", "yuna", "kenji"],
		"scenes": [{"cue": "dia10_voley", "npc": "rika"}],
		"invite": {"from": "rika", "text": "Vóley en Colinas a la hora de comer. Nos falta uno. Adivina quién es ese uno."},
		"missed_text": "Hemos jugado dos contra uno. Ha ganado Kenji. KENJI, Ren. No te lo perdono en la vida. Bueno, hasta el viernes.",
		"advance_time": true,
	},
	"dia10_recreativas": {
		"title": "Recreativas con Akane", "day": 10, "slots": ["tarde"], "target": "galeria",
		"cast": ["akane"],
		"scenes": [{"cue": "dia10_recreativas", "npc": "akane"}],
		"invite": {"from": "akane", "text": "Esta tarde estoy en las recres. Si vienes, la primera partida va por mí. Las demás no."},
		"missed_text": "La ficha sigue en el mostrador. Tú no has venido. Vale.",
		"advance_time": true,
	},
	# --- Día 11 (jueves): hay que elegir. A mediodía, por la tarde y por la noche
	# coinciden dos planes; se puede decir que sí a los dos, pero solo se va a uno.
	"dia11_clase": {
		"title": "Clase de Historia", "day": 11, "slots": ["manana"], "target": "instituto",
		"cast": ["kenji", "yuna", "rika", "shiori"], "there_anyway": ["yuna"],
		"scenes": [
			{"cue": "dia11_clase", "npc": "shiori"},
			{"cue": "dia11_clase_fundido", "black": true},
		],
		"invite": {"from": "rika", "text": "Hoy Historia a primera. Si no vienes, me toca sentarme con Shiori y me corrige hasta cómo cojo el boli."},
		"missed_text": "Me he sentado con Shiori. Me ha corregido cómo cojo el boli. Esto es culpa tuya, cielo.",
		"advance_time": true,
	},
	"dia11_hemeroteca": {
		"title": "Hemeroteca con Shiori", "day": 11, "slots": ["dia"], "target": "campus",
		"cast": ["shiori"],
		"scenes": [{"cue": "dia11_hemeroteca", "npc": "shiori"}],
		"invite": {"from": "shiori", "via": "persona",
			"text": "A mediodía estoy en la hemeroteca del campus. Hay algo que quiero enseñarte. A ti.",
			"text_late": "Iba a decírtelo en clase, pero no has venido. A mediodía estoy en la hemeroteca del campus. Quiero enseñarte una cosa. A ti, concretamente."},
		"missed_text": "Te he guardado sitio hasta las dos y cuarto. Luego he dejado de guardarlo. Lo he apuntado.",
		"advance_time": true,
	},
	"dia11_lago": {
		"title": "Comer en Westlake con Yuna", "day": 11, "slots": ["dia"], "target": "lago",
		"cast": ["yuna"],
		"scenes": [{"cue": "dia11_lago", "npc": "yuna"}],
		"invite": {"from": "yuna", "text": "¿Comemos hoy en Westlake? He hecho tortilla para dos y Kenji está con su abuela. Quiero hablar contigo de una cosa. Nada malo."},
		"missed_text": "Me he comido la tortilla entera. Sola. Mirando el lago. No pasa nada. Bueno, un poco sí.",
		"advance_time": true,
	},
	"dia11_parque": {
		"title": "Parque sin móvil con Kenji", "day": 11, "slots": ["tarde"], "target": "parque",
		"cast": ["kenji"],
		"scenes": [{"cue": "dia11_parque", "npc": "kenji"}],
		"invite": {"from": "kenji", "via": "persona", "at": "dia",
			"text": "Esta tarde, parque de la Ribera. Sin móviles. Como cuando éramos críos.",
			"text_late": "Socio, te lo iba a decir en clase. Esta tarde, parque de la Ribera. Sin móviles, como cuando éramos críos. Ven, que hace falta."},
		"missed_text": "Te he esperado en el parque. Sin móvil, como dijimos. Por eso no te escribo hasta ahora. Hora y media, Ren.",
		"advance_time": true,
	},
	"dia11_tiendas": {
		"title": "Tarde de tiendas con Rika", "day": 11, "slots": ["tarde"], "target": "galeria",
		"cast": ["rika"],
		"scenes": [{"cue": "dia11_tiendas", "npc": "rika"}],
		"invite": {"from": "rika", "at": "dia", "text": "EMERGENCIA. Necesito una opinión sincera sobre un vestido. Esta tarde, Parquesur. Tú eres sincero. Demasiado a veces. Perfecto."},
		"missed_text": "Me he comprado el vestido sin opinión sincera. Si es horroroso, la culpa es tuya. Y te he esperado en la puerta como una tonta.",
		"advance_time": true,
	},
	"dia11_concierto": {
		"title": "Concierto de Akane", "day": 11, "slots": ["noche"], "target": "estacion",
		"cast": ["akane"],
		"scenes": [{"cue": "dia11_concierto", "npc": "akane"}],
		"invite": {"from": "akane", "via": "persona", "at": "tarde",
			"text": "Esta noche tocamos en el garito de debajo de la estación de Zarzaquemada.",
			"text_late": "Esta noche tocamos en el garito de debajo de la estación. A las diez. No te estoy invitando. Te estoy informando."},
		"missed_text": "Te he buscado entre la gente. Tres canciones. Luego he dejado de buscar.",
	},
	"dia11_cena": {
		"title": "Cena con mamá", "day": 11, "slots": ["noche"], "target": "casa",
		"cast": ["madre_ren"],
		"scenes": [{"cue": "dia11_cena", "npc": "madre_ren"}],
		# Por mensaje: Mamá no está en la habitación esperando a que le hables.
		"invite": {"from": "madre_ren", "via": "mensaje", "at": "tarde",
			"text": "Cariño, esta noche cenamos juntos, ¿te parece? Hago la tortilla de papá. La de cebolla."},
		"missed_text": "Te he dejado la tortilla tapada en la nevera. Ya la cenamos otro día, cariño. No pasa nada.",
	},
	# --- Día 12 (viernes) ---
	"dia12_clase": {
		"title": "Clase del viernes", "day": 12, "slots": ["manana"], "target": "instituto",
		"cast": ["kenji", "yuna", "rika", "shiori"], "there_anyway": ["yuna"],
		"scenes": [{"cue": "dia12_clase", "npc": "kenji"}],
		"invite": {"from": "kenji", "text": "Viernes, socio. Último esfuerzo. Ven a clase, que tengo planes para el finde y te los quiero contar en persona."},
		"missed_text": "Te iba a contar los planes del finde en persona. Pues nada, te los cuento por aquí. Mañana partido del Lega en el bar de los padres de Yuna. Tú verás.",
		"advance_time": true,
	},
	"dia12_pizza_cloacas": {
		"title": "Pizza en las Cloacas", "day": 12, "slots": ["tarde"], "target": "cloacas",
		"phase": "reunion",
		"cast": ["kenji", "yuna", "rika", "shiori", "akane"],
		"scenes": [{"cue": "dia12_pizza", "npc": "rika"}],
		"invite": {"from": "rika", "at": "dia", "text": "Regla número cinco: los viernes hay pizza. Esta tarde, Cloacas. He pedido una con piña para molestar a Kenji."},
		"missed_text": "Te hemos guardado un trozo. Con piña. Para que aprendas.",
		"advance_time": true,
	},
	"dia12_pizza_lago": {
		"title": "Pizza en Westlake", "day": 12, "slots": ["tarde"], "target": "lago",
		"before_phase": "reunion",
		"cast": ["kenji", "yuna", "rika"],
		"scenes": [{"cue": "dia12_pizza", "npc": "rika"}],
		"invite": {"from": "rika", "at": "dia", "text": "Viernes = pizza. Esta tarde en Westlake. Viene Kenji, viene Yuna. Vienes tú. No era una pregunta, cielo."},
		"missed_text": "Te hemos guardado un trozo. Kenji se lo ha comido. Bueno, te hemos guardado la intención.",
		"advance_time": true,
	},
	# --- Día 13 (sábado): sin clase ---
	"dia13_tortilla": {
		"title": "Hacer la tortilla con mamá", "day": 13, "slots": ["dia"], "target": "casa",
		"cast": ["madre_ren"],
		"scenes": [{"cue": "dia13_tortilla", "npc": "madre_ren"}],
		"invite": {"from": "madre_ren", "via": "persona", "at": "manana",
			"text": "A mediodía, tortilla. Tú pelas, yo mando.",
			"text_late": "Cariño, a mediodía hacemos la tortilla juntos, ¿vale? Tú pelas, yo mando. Ven con hambre."},
		"missed_text": "He hecho la tortilla yo sola. Me ha salido bien, que conste. Pero no era el plan.",
		"advance_time": true,
	},
	"dia13_haruto": {
		"title": "Cuidar de Haruto con Yuna", "day": 13, "after_plan": "yuna_bar", "slots": ["dia"], "target": "plaza",
		"cast": ["yuna"],
		"scenes": [{"cue": "dia13_haruto", "npc": "yuna"}],
		"invite": {"from": "yuna", "text": "¿Sigue en pie lo de Haruto? Estaremos a mediodía en los columpios de Colinas. Trae paciencia. Mucha."},
		"missed_text": "Haruto ha preguntado por ti once veces. He contado. Le he dicho que te había comido un dinosaurio.",
		"advance_time": true,
	},
	"dia13_partido": {
		"title": "Partido del Lega en el bar", "day": 13, "slots": ["tarde"], "target": "estacion",
		"cast": ["kenji", "yuna"], "there_anyway": ["yuna"],
		"scenes": [{"cue": "dia13_partido", "npc": "kenji"}],
		"invite": {"from": "kenji", "via": "persona", "at": "manana",
			"text": "Mañana juega el Lega. Lo vemos en el bar de los padres de Yuna, en Zarza.",
			"text_late": "Hoy juega el Lega, socio. Lo vemos en el bar de los padres de Yuna, en Zarza, a las cinco. Tráete la gorra."},
		"missed_text": "Hemos ganado. Uno a cero. Y tú sin verlo. El padre de Yuna te había guardado sitio en la barra.",
		"advance_time": true,
	},
	"dia13_fiesta": {
		"title": "Fiesta en Westlake", "day": 13, "slots": ["noche"], "target": "lago",
		"cast": ["rika", "akane"],
		"scenes": [{"cue": "dia13_fiesta", "npc": "rika"}],
		"invite": {"from": "rika", "via": "persona", "at": "tarde",
			"text": "Mañana por la noche, fiesta de una de mi grupo en la terraza de Westlake. Vienes.",
			"text_late": "Esta noche fiesta en la terraza de Westlake. Te lo iba a decir en persona, pero me has hecho ghosting. Vienes igual."},
		"missed_text": "La fiesta ha estado bien. He bailado con Akane. AKANE, Ren. Te lo has perdido."},
	# --- Día 14 (domingo) ---
	"dia14_abuelo": {
		"title": "Visitar al abuelo de Shiori", "day": 14, "after_plan": "shiori_fotos_abuelo", "slots": ["manana"], "target": "parque",
		"cast": ["shiori", "rika"],
		"scenes": [{"cue": "dia14_abuelo", "npc": "shiori"}],
		"invite": {"from": "shiori", "text": "Los domingos mi abuelo está más lúcido. Voy a la residencia de la Ribera a las once. Si vienes, le sacamos al jardín."},
		"missed_text": "Mi abuelo ha preguntado quién era «el chico de la foto». No he sabido qué decirle.",
		"advance_time": true,
	},
	"dia14_cocido": {
		"title": "Cocido en casa de la abuela de Akane", "day": 14, "after_plan": "akane_turno", "slots": ["dia"], "target": "estacion",
		"cast": ["akane"],
		"scenes": [{"cue": "dia14_cocido", "npc": "akane"}],
		"invite": {"from": "akane", "text": "Mi abuela hace cocido. Encima de la estación, el tercero. A la una. No traigas postre, que se ofende."},
		"missed_text": "Mi abuela ha puesto un plato de más. Lo ha quitado a las dos y media sin decir nada. Eso es peor que si gritara.",
		"advance_time": true,
	},
	"dia14_serie": {
		"title": "Serie y manta con mamá", "day": 14, "slots": ["noche"], "target": "casa",
		"cast": ["madre_ren"],
		"scenes": [{"cue": "dia14_serie", "npc": "madre_ren"}],
		"invite": {"from": "madre_ren", "via": "persona", "at": "tarde",
			"text": "Esta noche, serie de médicos y manta. Tú pones las palomitas.",
			"text_late": "Esta noche serie de médicos y manta, ¿te apuntas? Tú pones las palomitas."},
		"missed_text": "He visto el capítulo sola. Se ha muerto uno. No te digo cuál.",
	},
	# --- Segundos momentos con cada uno (capitulo1_amistad.dialogue) ---
	# Desde el viernes (día 12) y al menos un día después del primero (el del jueves). Sin
	# día fijo: si Ren dice que sí, el plan sigue en pie hasta que vaya.
	"shiori_fotos_abuelo": {
		"title": "La foto del abuelo de Shiori", "min_day": 12, "after_plan": "dia11_hemeroteca",
		"slots": ["dia"], "target": "campus",
		"cast": ["shiori"],
		"scenes": [{"cue": "shiori_fotos_abuelo", "npc": "shiori"}],
		"invite": {"from": "shiori", "text": "He mirado el tomo de los setenta. No hay cocodrilos. Hay otra cosa. A mediodía, hemeroteca. Misma mesa."},
		"advance_time": true,
	},
	"yuna_bar": {
		"title": "Comer en el bar de los padres de Yuna", "min_day": 12, "after_plan": "dia11_lago",
		"slots": ["dia"], "target": "estacion",
		"cast": ["yuna"],
		"scenes": [{"cue": "yuna_bar", "npc": "yuna"}],
		"invite": {"from": "yuna", "text": "Hoy me toca echar una mano en el bar de mis padres, en Zarza. Ven a comer, que hay croquetas. Invita la casa. Bueno, invito yo, que soy la casa."},
		"advance_time": true,
	},
	"kenji_pipas": {
		"title": "Pipas en Colinas con Kenji", "min_day": 12, "after_plan": "dia11_parque",
		"slots": ["tarde"], "target": "plaza",
		"cast": ["kenji"],
		"scenes": [{"cue": "kenji_pipas", "npc": "kenji"}],
		"invite": {"from": "kenji", "text": "Socio. Esta tarde, el muro de detrás de las pistas de Colinas. Llevo pipas. Las tuyas con sal, ya lo sé."},
		"advance_time": true,
	},
	"rika_bubbletea": {
		"title": "Bubble tea con Rika", "min_day": 12, "after_plan": "dia11_tiendas",
		"slots": ["dia", "tarde"], "target": "galeria",
		"cast": ["rika"],
		"scenes": [{"cue": "rika_bubbletea", "npc": "rika"}],
		"invite": {"from": "rika", "text": "Te debo un bubble tea y Rika paga sus deudas. Parquesur, el puesto de la planta baja. Ya he elegido el tuyo."},
		"advance_time": true,
	},
	"akane_turno": {
		"title": "Hacer compañía a Akane en las recres", "min_day": 12, "after_plan": "dia11_concierto",
		"slots": ["noche"], "target": "galeria",
		"cast": ["akane"],
		"scenes": [{"cue": "akane_turno", "npc": "akane"}],
		"invite": {"from": "akane", "text": "Esta noche curro en las recres de Parquesur. Es un muermo. Si te aburres, pásate. Si no, también."},
	},
	# --- Si la primera incursión no ha saltado (ver BEATS) ---
	"kenji_a_solas": {
		"title": "Escuchar la base nueva de Kenji", "min_day": 17, "slots": ["tarde"], "target": "parque",
		"before_phase": "incursion_1",
		"cast": ["kenji"],
		"scenes": [{"cue": "kenji_a_solas", "npc": "kenji"}],
		"invite": {"from": "kenji", "text": "Loco, tengo la base terminada. Esta tarde en Bowls, tú y yo, que quiero que la oigas antes que nadie."},
		"missed_text": "Te he esperado una hora en Bowls. Ya te la pasaré por aquí.",
	},
	# --- Tras la primera incursión (cualquier día) ---
	"reunion_cloacas": {
		"title": "Reunión en las Cloacas", "target": "cloacas",
		"phase": "incursion_1", "before_phase": "reunion",
		"cast": ["kenji", "yuna", "rika", "shiori", "akane"],
		"scenes": [
			{"cue": "reunion_cloacas", "npc": "kenji"},
			{"cue": "reunion_cloacas_fin", "black": true},
		],
		"invite": {"from": "kenji", "text": "Reunión. En las Cloacas, donde la cascada. Rika está avisando a todo el mundo. Ven cuando puedas, pero ven."},
		"advance_time": true,
		"sets_phase": "reunion",
	},
	# Fase 4: tras la incursión 3, Shiori junta las pistas (el barro, las marcas)
	# y quedan en Colinas. Encuentran la grieta, se asoman y salen corriendo.
	# Como la reunión, no caduca: cualquier día desde el siguiente, menos de noche.
	"investigacion_colinas": {
		"title": "Buscar en Colinas", "target": "plaza",
		"phase": "incursion_3", "before_phase": "grieta", "days_after_phase": 1,
		"cast": ["shiori", "kenji", "rika", "yuna", "akane"],
		"scenes": [
			{"cue": "investigacion_colinas", "npc": "shiori"},
			{"cue": "grieta_aparece", "npc": "kenji"},
			{"cue": "grieta_asomarse", "npc": "kenji"},
			{"cue": "grieta_fin", "black": true},
		],
		"invite": {"from": "shiori", "text": "Lo he mirado bien. El barro, las marcas, todo da a Colinas, a la parte de atrás, pasadas las pistas. Os espero allí. Cuando podáis, pero hoy mejor que mañana."},
		"advance_time": true,
		"sets_phase": "grieta",
	},
}


## Planes que propone Ren (Invites.ren_invite): a quién quiera, desde su menú
## («Quedar») o desde el móvil («Proponer plan»). `slots`: cuándo se puede.
## La escena: `quedada_<id>` (general.dialogue) y luego `<invitado>_quedada`
## de cada uno que haya dicho que sí.
const REN_ACTIVITIES := {
	"cine": {"title": "Ir al cine", "target": "galeria", "slots": ["tarde", "noche"]},
	"recreativas": {"title": "Echar unas partidas en las recres", "target": "galeria", "slots": ["dia", "tarde"]},
	"westlake": {"title": "Tomar algo en Westlake", "target": "lago", "slots": ["dia", "tarde", "noche"]},
	"bowls": {"title": "Patinar en Bowls", "target": "parque", "slots": ["dia", "tarde"]},
	"voley": {"title": "Jugar al vóley en Colinas", "target": "plaza", "slots": ["manana", "dia", "tarde"]},
	"biblioteca": {"title": "Estudiar en la biblioteca", "target": "campus", "slots": ["manana", "dia", "tarde"]},
}


## Lo que escribe cada uno si Ren le propone un plan, dice que sí y Ren no
## aparece (%s = el plan, en minúscula).
const REN_MISSED_TEXT := {
	"kenji": "Loco, ¿dónde estás? Que me has invitado TÚ a %s. Estoy aquí como un pasmarote.",
	"rika": "Cielo. Me invitas a %s y no vienes. Me he arreglado y todo. Para nada.",
	"shiori": "Me propusiste %s. He venido. Tú no. Lo apunto.",
	"akane": "Me has invitado a %s y me has dejado tirada. No me vuelvas a invitar a nada.",
	"yuna": "He ido a %s, como dijiste. No estabas. ¿Va todo bien?",
	"madre_ren": "Cariño, ¿no íbamos a %s? Estoy aquí esperándote. Escríbeme, que me preocupo.",
}
