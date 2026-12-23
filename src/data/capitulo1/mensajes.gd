class_name Chapter1Messages
extends RefCounted
## Mañanas con Mamá (MORNINGS) y mensajes sueltos por día y franja (MESSAGES) del capítulo 1.
## Lo lee ChapterDB (src/data/tablas/chapter_db.gd), que es la puerta de entrada: usa
## ChapterDB.MORNINGS y sus funciones, no esta clase directamente.

## Escena extra de la mañana de algunos días, después del despertar (`intro`).
const MORNINGS := {
	11: {"cue": "dia11_desayuno", "npc": "madre_ren"},
	13: {"cue": "dia13_desayuno", "npc": "madre_ren"},
	14: {"cue": "dia14_desayuno", "npc": "madre_ren"},
}


## Mensajes sueltos que llegan un día a una franja (una vez). `if` / `unless`:
## solo si ese flag está (o no está) puesto. Lo ya entregado se guarda por posición
## en la lista: los nuevos, siempre al final.
const MESSAGES := [
	{"day": 11, "slot": "dia", "from": "madre_ren",
		"text": "¿Has comido? Y no me digas que un Chocopolvo, que la madre de Kenji ya me ha contado lo de su hijo."},
	{"day": 11, "slot": "tarde", "from": "madre_ren", "if": "plan_si:dia11_cena",
		"text": "Si llegas antes que yo, pela tres patatas. Tres, Ren. No una y media."},
	{"day": 11, "slot": "tarde", "from": "madre_ren", "unless": "plan_si:dia11_cena",
		"text": "Pásalo bien esta noche, cariño. Yo me pongo la serie de los médicos y me quedo frita en el sofá. Lo normal."},
	{"day": 12, "slot": "manana", "from": "madre_ren",
		"text": "Turno de mañana. Te he dejado dinero en la entrada para el finde. Para el finde, Ren, no para hoy."},
	{"day": 12, "slot": "noche", "from": "akane",
		"text": "El batería ha vuelto con su novia. Otra vez. Mañana me toca ir a Fuenlabrada. Odio Fuenlabrada. Solo quería decírselo a alguien."},
	{"day": 13, "slot": "noche", "from": "kenji",
		"text": "Tío. Mi padre me ha escrito. Ha escuchado las canciones. Dice que la tercera le ha gustado. LA TERCERA, REN."},
	{"day": 14, "slot": "tarde", "from": "rika",
		"text": "Domingo de bajón. ¿Por qué los domingos por la tarde son tan tristes? Mándame un meme o algo, cielo."},
	# Tras la grieta (fase 5): `phase_day` = días después de encontrarla. Presión del grupo.
	{"phase": "grieta", "phase_day": 1, "slot": "manana", "from": "shiori",
		"text": "He apuntado todo lo que vimos. Si alguien se acuerda de algo más, que me lo diga. Lo que sea."},
	{"phase": "grieta", "phase_day": 2, "slot": "tarde", "from": "kenji",
		"text": "¿Y si entramos ya? Con palos, linternas y lo que sea. Lo digo en serio, loco."},
	{"phase": "grieta", "phase_day": 3, "slot": "noche", "from": "rika",
		"text": "No puedo dormir. Cada vez que cierro los ojos veo esos ojos rojos. ¿Tú duermes?"},
	{"phase": "grieta", "phase_day": 4, "slot": "dia", "from": "akane",
		"text": "Estoy harta de esperar. O entramos o lo dejo. Bueno, no lo dejo. Pero entramos."},
	{"phase": "grieta", "phase_day": 5, "slot": "tarde", "from": "yuna",
		"text": "Kenji quiere entrar ya. Yo no sé. Ren, ¿tú qué piensas? Dímelo a mí, no al grupo."},
	{"phase": "grieta", "phase_day": 6, "slot": "noche", "from": "shiori",
		"text": "Mañana se cumple una semana. Kenji y Akane van a ir sí o sí. Mejor ir juntos y preparados. Descansa."},
	# Semana de la vuelta a clase (días 1 a 7).
	{"day": 4, "slot": "noche", "from": "madre_ren",
		"text": "Turno de noche. En el congelador hay croquetas de la madre de Kenji. Las buenas, no las de bolsa."},
	{"day": 7, "slot": "noche", "from": "kenji",
		"text": "Mañana en mates juntan las clases. Por fin te presento a Yuna, loco."},
]
