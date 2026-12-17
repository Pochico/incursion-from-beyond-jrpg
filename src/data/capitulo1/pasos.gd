class_name Chapter1Steps
extends RefCounted
## Pasos de los días con guion (ChapterDB.GUIDED_DAYS): el día 1, la vuelta a clase
## tras el verano (`dia1_*`), y el día 8, el lunes en que Kenji le presenta a Yuna
## (`dia8_*`). Objetivo, destino y escenas de cada uno.
## Lo lee ChapterDB (src/data/tablas/chapter_db.gd), que es la puerta de entrada: usa
## ChapterDB.STEPS y sus funciones, no esta clase directamente.

const STEPS := {
	# --- Día 1 (lunes 7 de septiembre): vuelta a clase ---
	"dia1_instituto": {
		"objective": "Ve al instituto: primer día de curso",
		"target": "instituto",
		"cast": ["rika", "shiori", "kenji"],
		"scenes": [
			{"cue": "dia1_clase", "npc": "rika"},
			{"cue": "dia1_clase_fundido", "black": true},
			{"cue": "dia1_salida", "npc": "kenji"},
		],
		"next": "dia1_casa",
		"advance_time": true,   # clase: mañana → día
	},
	"dia1_casa": {
		"objective": "Vuelve a casa",
		"target": "casa",
		"cast": ["madre_ren"],
		"scenes": [
			{"cue": "dia1_casa", "npc": "madre_ren"},
		],
		"next": "",
		"end_day": true,
	},
	# --- Día 8 (lunes 14 de septiembre): Kenji le presenta a Yuna ---
	"dia8_instituto": {
		"objective": "Ve al instituto",
		"target": "instituto",
		"cast": ["kenji", "yuna", "rika", "shiori"],
		"scenes": [
			{"cue": "dia8_clase", "npc": "kenji"},
			{"cue": "dia8_clase_fundido", "black": true},
			{"cue": "dia8_clase_salida", "npc": "rika"},
		],
		"next": "dia8_parquesur",
		"advance_time": true,   # clase: mañana → día
	},
	"dia8_parquesur": {
		"objective": "Ve a Westfield Parquesur con el grupo",
		"target": "galeria",
		"cast": ["kenji", "yuna", "rika", "shiori"],
		"scenes": [
			{"cue": "dia8_camas", "npc": "kenji"},
			{"cue": "dia8_camas_fundido", "black": true},
			{"cue": "dia8_despedida", "npc": "kenji"},
		],
		"next": "dia8_casa",
		"advance_time": true,   # camas elásticas: día → tarde
	},
	"dia8_casa": {
		"objective": "Vuelve a casa",
		"target": "casa",
		"cast": ["madre_ren"],
		"scenes": [
			{"cue": "dia8_casa", "npc": ""},
		],
		"next": "",
		"end_day": true,
	},
}
