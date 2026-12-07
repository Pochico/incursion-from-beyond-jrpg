class_name Chapter1Steps
extends RefCounted
## Pasos del guion de los días con guion (ChapterDB.GUIDED_DAYS): el día 1, la vuelta
## a clase tras el verano (`vuelta_*`), y el día 8, el lunes en que Kenji le presenta a
## Yuna (`dia1_*`, que se llaman así de antes). Objetivo, destino y escenas de cada uno.
## Lo lee ChapterDB (src/data/tablas/chapter_db.gd), que es la puerta de entrada: usa
## ChapterDB.STEPS y sus funciones, no esta clase directamente.

const STEPS := {
	# --- Día 1 (lunes 7 de septiembre): vuelta a clase ---
	"vuelta_instituto": {
		"objective": "Ve al instituto: primer día de curso",
		"target": "instituto",
		"cast": ["rika", "shiori", "kenji"],
		"scenes": [
			{"cue": "vuelta_clase", "npc": "rika"},
			{"cue": "vuelta_clase_fundido", "black": true},
			{"cue": "vuelta_salida", "npc": "kenji"},
		],
		"next": "vuelta_casa",
		"advance_time": true,   # clase: mañana → día
	},
	"vuelta_casa": {
		"objective": "Vuelve a casa",
		"target": "casa",
		"cast": ["madre_ren"],
		"scenes": [
			{"cue": "vuelta_casa", "npc": "madre_ren"},
		],
		"next": "",
		"end_day": true,
	},
	# --- Día 8 (lunes 14 de septiembre): Kenji le presenta a Yuna ---
	"dia1_instituto": {
		"objective": "Ve al instituto",
		"target": "instituto",
		"cast": ["kenji", "yuna", "rika", "shiori"],
		"scenes": [
			{"cue": "dia1_clase", "npc": "kenji"},
			{"cue": "dia1_clase_fundido", "black": true},
			{"cue": "dia1_clase_salida", "npc": "rika"},
		],
		"next": "dia1_parquesur",
		"advance_time": true,   # clase: mañana → día
	},
	"dia1_parquesur": {
		"objective": "Ve a Westfield Parquesur con el grupo",
		"target": "galeria",
		"cast": ["kenji", "yuna", "rika", "shiori"],
		"scenes": [
			{"cue": "dia1_camas", "npc": "kenji"},
			{"cue": "dia1_camas_fundido", "black": true},
			{"cue": "dia1_despedida", "npc": "kenji"},
		],
		"next": "dia1_casa",
		"advance_time": true,   # camas elásticas: día → tarde
	},
	"dia1_casa": {
		"objective": "Vuelve a casa",
		"target": "casa",
		"cast": ["madre_ren"],
		"scenes": [
			{"cue": "dia1_casa", "npc": ""},
		],
		"next": "",
		"end_day": true,
	},
}
