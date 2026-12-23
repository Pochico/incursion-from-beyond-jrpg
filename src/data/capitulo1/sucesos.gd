class_name Chapter1Beats
extends RefCounted
## Sucesos de guion del capítulo 1 (StoryBeats): saltan solos cuando se cumplen sus condiciones.
## Lo lee ChapterDB (src/data/tablas/chapter_db.gd), que es la puerta de entrada: usa
## ChapterDB.BEATS y sus funciones, no esta clase directamente.

## Sucesos de guion (StoryBeats): saltan solos cuando se cumplen sus condiciones.
## Qué pasa en cada uno lo decide WorldIncursions.run_beat.
const BEATS := {
	# Primera incursión: desde el día 15 (tercer lunes), cuando Ren está a solas con uno de su
	# grupo (hablando con él en un sitio donde no hay nadie más, o al terminar un
	# plan con él solo). Si el día 17 aún no ha pasado, Kenji le cita a solas.
	"incursion_1": {
		"phase": "rutina", "before_phase": "incursion_1", "min_day": 15,
		"on": ["talk", "plan_end"], "alone": true,
		"with": ["kenji", "rika", "shiori", "yuna"],
	},
	# Segunda y tercera: en la calle, al llegar a un sitio con alguien del grupo,
	# al menos un día después de la anterior. Criaturas provisionales (el usuario
	# decidirá cuáles salen). Escenas: <cue>_aparece y <cue>_despues.
	"incursion_2": {
		"phase": "reunion", "before_phase": "incursion_2", "days_after_phase": 1,
		"on": ["arrive"], "with": ["kenji", "rika", "shiori", "yuna"],
		"enemies": ["engendro"], "cue": "incursion_2", "sets_phase": "incursion_2",
	},
	"incursion_3": {
		"phase": "incursion_2", "before_phase": "incursion_3", "days_after_phase": 1,
		"on": ["arrive"], "with": ["kenji", "rika", "shiori", "yuna"],
		"enemies": ["imp", "imp"], "cue": "incursion_3", "sets_phase": "incursion_3",
	},
}
