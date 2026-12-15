class_name SfxDB
## Recetas de los efectos de sonido. No hay archivos: `Sfx` los sintetiza al vuelo
## (estilo retro, como sfxr) y los guarda en memoria. Cada sonido es una lista de
## capas que se suman; cada capa:
##   w    onda: "sq" (cuadrada), "saw" (sierra), "sin", "tri" (triángulo), "noi" (ruido)
##   f    [frecuencia inicial, final] en Hz (barrido exponencial); en "noi", el
##        tono del ruido (cuántas veces por segundo cambia de valor)
##   d    duración en segundos          at  retraso desde el inicio
##   a    ataque (segundos hasta el máximo; después cae hasta 0)
##   v    volumen (0–1)                 duty  ancho del pulso de "sq" (0.5 = cuadrada)
##   vib  [veces por segundo, profundidad 0–1] (vibrato)
##   arp  [[segundo, multiplicador], ...]: saltos de tono (arpegios)
##   lp   filtro paso bajo (0–1; 1 = sin filtrar), para quitar aspereza
##   dec  forma de la caída (1 = recta, 2 = rápida al principio; por defecto 2)
## Si existe `res://assets/sfx/<id>.ogg|.wav|.mp3`, suena ese archivo en su lugar:
## así se puede cambiar cualquiera por uno de una librería sin tocar código.

const SOUNDS := {
	# ── Interfaz ────────────────────────────────────────────────────────────────
	"ui_mover": [
		{"w": "sq", "f": [880, 880], "d": 0.045, "v": 0.22, "duty": 0.25, "lp": 0.5},
	],
	"ui_aceptar": [
		{"w": "sq", "f": [660, 660], "d": 0.1, "v": 0.25, "duty": 0.25, "lp": 0.5,
				"arp": [[0.045, 1.5]]},
	],
	"ui_atras": [
		{"w": "sq", "f": [620, 420], "d": 0.09, "v": 0.22, "duty": 0.25, "lp": 0.45},
	],
	"ui_error": [
		{"w": "saw", "f": [150, 140], "d": 0.18, "v": 0.3, "lp": 0.35, "arp": [[0.09, 0.85]]},
	],
	# ── Móvil ───────────────────────────────────────────────────────────────────
	"movil_abrir": [
		{"w": "sin", "f": [520, 1040], "d": 0.16, "a": 0.02, "v": 0.3},
		{"w": "tri", "f": [1560, 1560], "d": 0.12, "at": 0.08, "v": 0.15},
	],
	"movil_mensaje": [   # el «din-don» de un mensaje que llega
		{"w": "sin", "f": [1318, 1318], "d": 0.22, "v": 0.32, "dec": 1.5},
		{"w": "sin", "f": [1760, 1760], "d": 0.3, "at": 0.11, "v": 0.3, "dec": 1.5},
	],
	"movil_enviar": [    # el «fiu» de un mensaje que sale
		{"w": "sin", "f": [700, 1800], "d": 0.14, "a": 0.01, "v": 0.26},
		{"w": "noi", "f": [9000, 4000], "d": 0.1, "v": 0.06, "lp": 0.6},
	],
	# ── Combate ─────────────────────────────────────────────────────────────────
	"combate_inicio": [  # golpe grave, barrido hacia arriba y acorde que avisa
		{"w": "noi", "f": [3000, 300], "d": 0.45, "v": 0.35, "lp": 0.4},
		{"w": "sq", "f": [110, 110], "d": 0.5, "v": 0.22, "lp": 0.5, "arp": [[0.12, 1.5], [0.24, 2.0]]},
		{"w": "saw", "f": [220, 880], "d": 0.35, "at": 0.05, "v": 0.18, "lp": 0.5},
		{"w": "sq", "f": [440, 440], "d": 0.35, "at": 0.36, "v": 0.18, "duty": 0.3, "lp": 0.5, "vib": [12, 0.02]},
	],
	"ataque_fisico": [   # puñetazo: chasquido seco + golpe grave
		{"w": "noi", "f": [6000, 800], "d": 0.12, "v": 0.5, "lp": 0.55},
		{"w": "sin", "f": [180, 50], "d": 0.16, "v": 0.6},
	],
	"ataque_mechanical": [   # metal: impacto y resonancia de chapa
		{"w": "noi", "f": [8000, 2500], "d": 0.08, "v": 0.4, "lp": 0.7},
		{"w": "sq", "f": [320, 300], "d": 0.3, "v": 0.2, "duty": 0.15, "lp": 0.6, "vib": [38, 0.03]},
		{"w": "sq", "f": [523, 515], "d": 0.25, "at": 0.02, "v": 0.12, "duty": 0.1, "lp": 0.7},
		{"w": "sin", "f": [140, 60], "d": 0.15, "v": 0.4},
	],
	"ataque_digital": [  # chirridos de bits: arpegio rápido y glitch
		{"w": "sq", "f": [880, 880], "d": 0.26, "v": 0.22, "duty": 0.5, "lp": 0.7,
				"arp": [[0.03, 2.0], [0.06, 0.75], [0.09, 3.0], [0.12, 1.25], [0.15, 4.0], [0.18, 0.5]]},
		{"w": "noi", "f": [12000, 12000], "d": 0.2, "at": 0.04, "v": 0.08, "lp": 0.9},
		{"w": "sq", "f": [2400, 300], "d": 0.12, "at": 0.14, "v": 0.14, "duty": 0.125},
	],
	"ataque_psychic": [  # onda que vibra y se aleja
		{"w": "sin", "f": [300, 900], "d": 0.45, "a": 0.08, "v": 0.32, "vib": [9, 0.12]},
		{"w": "tri", "f": [604, 1806], "d": 0.45, "a": 0.1, "v": 0.18, "vib": [7, 0.15]},
		{"w": "sin", "f": [1200, 400], "d": 0.3, "at": 0.15, "a": 0.05, "v": 0.12, "vib": [14, 0.08]},
	],
	"ataque_biological": [   # algo húmedo: chapoteo grave y siseo
		{"w": "noi", "f": [1800, 400], "d": 0.25, "v": 0.38, "lp": 0.3, "vib": [18, 0.5]},
		{"w": "sin", "f": [220, 70], "d": 0.22, "v": 0.45, "vib": [22, 0.2]},
		{"w": "noi", "f": [7000, 5000], "d": 0.18, "at": 0.06, "v": 0.08, "lp": 0.8},
	],
	"ataque_mystic": [   # campanas y brillo
		{"w": "sin", "f": [1046, 1046], "d": 0.6, "v": 0.22, "dec": 1.4},
		{"w": "sin", "f": [1568, 1568], "d": 0.55, "at": 0.06, "v": 0.18, "dec": 1.4},
		{"w": "sin", "f": [2093, 2093], "d": 0.5, "at": 0.12, "v": 0.15, "dec": 1.4, "vib": [6, 0.01]},
		{"w": "noi", "f": [3000, 200], "d": 0.15, "v": 0.2, "lp": 0.35},
	],
	"explosion": [
		{"w": "noi", "f": [2200, 120], "d": 0.75, "a": 0.005, "v": 0.6, "lp": 0.45, "dec": 1.6},
		{"w": "sin", "f": [90, 30], "d": 0.5, "v": 0.6},
		{"w": "noi", "f": [600, 80], "d": 0.9, "at": 0.08, "v": 0.3, "lp": 0.2, "dec": 1.4},
	],
	"curacion": [    # arpegio ascendente y suave
		{"w": "tri", "f": [523, 523], "d": 0.5, "a": 0.02, "v": 0.26, "dec": 1.3,
				"arp": [[0.08, 1.26], [0.16, 1.5], [0.24, 2.0]]},
		{"w": "sin", "f": [1046, 1046], "d": 0.5, "at": 0.04, "a": 0.03, "v": 0.12, "dec": 1.3,
				"arp": [[0.08, 1.26], [0.16, 1.5], [0.24, 2.0]], "vib": [6, 0.01]},
	],
	"estado_bueno": [
		{"w": "sq", "f": [392, 784], "d": 0.25, "v": 0.18, "duty": 0.3, "lp": 0.5, "arp": [[0.12, 1.5]]},
	],
	"estado_malo": [
		{"w": "sq", "f": [440, 220], "d": 0.32, "v": 0.2, "duty": 0.3, "lp": 0.45, "vib": [10, 0.05]},
		{"w": "saw", "f": [233, 110], "d": 0.32, "v": 0.1, "lp": 0.35},
	],
	"fallo": [   # el golpe corta el aire
		{"w": "noi", "f": [2500, 6000], "d": 0.2, "a": 0.08, "v": 0.22, "lp": 0.4, "dec": 1.2},
	],
	"defensa": [
		{"w": "sq", "f": [200, 200], "d": 0.2, "v": 0.2, "duty": 0.2, "lp": 0.4, "arp": [[0.06, 1.5]]},
		{"w": "noi", "f": [5000, 3000], "d": 0.06, "v": 0.15, "lp": 0.7},
	],
	"escaner": [
		{"w": "sin", "f": [1400, 1400], "d": 0.08, "v": 0.22},
		{"w": "sin", "f": [1400, 1400], "d": 0.08, "at": 0.12, "v": 0.22},
		{"w": "sq", "f": [600, 2400], "d": 0.25, "at": 0.24, "v": 0.12, "duty": 0.25, "lp": 0.6},
	],
	"captura": [
		{"w": "sq", "f": [300, 1200], "d": 0.35, "v": 0.18, "duty": 0.25, "lp": 0.5, "vib": [16, 0.04]},
		{"w": "noi", "f": [4000, 600], "d": 0.15, "at": 0.35, "v": 0.3, "lp": 0.5},
		{"w": "sin", "f": [160, 80], "d": 0.15, "at": 0.35, "v": 0.4},
	],
	"huida": [
		{"w": "noi", "f": [1500, 6000], "d": 0.35, "a": 0.05, "v": 0.2, "lp": 0.5},
		{"w": "sq", "f": [700, 260], "d": 0.3, "v": 0.14, "duty": 0.25, "lp": 0.5},
	],
	"victoria": [    # fanfarria corta
		{"w": "sq", "f": [523, 523], "d": 0.75, "v": 0.2, "duty": 0.3, "lp": 0.55, "dec": 1.2,
				"arp": [[0.1, 1.26], [0.2, 1.5], [0.32, 2.0]]},
		{"w": "tri", "f": [262, 262], "d": 0.75, "v": 0.25, "dec": 1.2, "arp": [[0.32, 1.5]]},
	],
	"derrota": [
		{"w": "tri", "f": [392, 392], "d": 0.9, "v": 0.28, "dec": 1.2, "arp": [[0.25, 0.94], [0.5, 0.75]]},
		{"w": "sq", "f": [196, 196], "d": 0.9, "v": 0.12, "duty": 0.3, "lp": 0.4, "dec": 1.2,
				"arp": [[0.25, 0.94], [0.5, 0.75]], "vib": [5, 0.02]},
	],
	"subir_nivel": [
		{"w": "sq", "f": [392, 392], "d": 0.6, "v": 0.2, "duty": 0.25, "lp": 0.6, "dec": 1.2,
				"arp": [[0.07, 1.26], [0.14, 1.5], [0.21, 2.0], [0.28, 2.52], [0.35, 3.0]]},
		{"w": "sin", "f": [1568, 1568], "d": 0.4, "at": 0.35, "v": 0.18, "vib": [8, 0.01]},
	],
	# ── Mazmorra ────────────────────────────────────────────────────────────────
	"paso": [
		{"w": "noi", "f": [900, 300], "d": 0.07, "v": 0.12, "lp": 0.25},
	],
	"puerta_abrir": [    # neumática: siseo y golpe al final
		{"w": "noi", "f": [3500, 1500], "d": 0.45, "a": 0.04, "v": 0.25, "lp": 0.45, "dec": 1.3},
		{"w": "saw", "f": [90, 140], "d": 0.4, "v": 0.14, "lp": 0.25},
		{"w": "sin", "f": [120, 60], "d": 0.12, "at": 0.4, "v": 0.35},
	],
	"puerta_cerrada": [
		{"w": "sq", "f": [180, 180], "d": 0.1, "v": 0.22, "duty": 0.3, "lp": 0.4},
		{"w": "sq", "f": [140, 140], "d": 0.16, "at": 0.12, "v": 0.22, "duty": 0.3, "lp": 0.4},
	],
	"palanca": [
		{"w": "noi", "f": [5000, 1500], "d": 0.05, "v": 0.35, "lp": 0.6},
		{"w": "sq", "f": [240, 160], "d": 0.12, "v": 0.18, "duty": 0.2, "lp": 0.4},
		{"w": "noi", "f": [4000, 2000], "d": 0.05, "at": 0.14, "v": 0.3, "lp": 0.6},
	],
	"ascensor": [
		{"w": "saw", "f": [70, 90], "d": 0.9, "a": 0.15, "v": 0.18, "lp": 0.2, "dec": 1.0, "vib": [9, 0.05]},
		{"w": "sin", "f": [880, 880], "d": 0.3, "at": 0.65, "v": 0.2, "dec": 1.4},
	],
	"objeto": [
		{"w": "sq", "f": [988, 988], "d": 0.2, "v": 0.2, "duty": 0.25, "lp": 0.6, "arp": [[0.07, 1.335]]},
	],
	"guardar": [
		{"w": "sin", "f": [660, 660], "d": 0.5, "a": 0.03, "v": 0.25, "dec": 1.3,
				"arp": [[0.12, 1.335], [0.24, 1.5]], "vib": [6, 0.01]},
		{"w": "tri", "f": [330, 330], "d": 0.5, "v": 0.18, "dec": 1.3},
	],
	"pulso": [   # sónar del capturador
		{"w": "sin", "f": [700, 500], "d": 0.7, "a": 0.01, "v": 0.3, "dec": 1.6, "vib": [3, 0.02]},
		{"w": "sin", "f": [1400, 1000], "d": 0.4, "at": 0.02, "v": 0.08},
	],
	"pared_secreta": [
		{"w": "noi", "f": [700, 200], "d": 0.7, "a": 0.08, "v": 0.32, "lp": 0.25, "dec": 1.1, "vib": [14, 0.4]},
		{"w": "sin", "f": [80, 50], "d": 0.6, "a": 0.05, "v": 0.3},
	],
}


## Volumen final de cada sonido (pico, 0–1): la síntesis normaliza todos al mismo
## nivel y luego aplica esto, para que la interfaz no tape a los golpes.
const LEVEL := {
	"ui_mover": 0.3, "ui_aceptar": 0.38, "ui_atras": 0.35, "ui_error": 0.45,
	"movil_abrir": 0.5, "movil_mensaje": 0.55, "movil_enviar": 0.45,
	"paso": 0.22, "objeto": 0.5, "estado_bueno": 0.5, "estado_malo": 0.55,
	"fallo": 0.5, "escaner": 0.5, "ascensor": 0.6,
	"explosion": 0.95, "combate_inicio": 0.85,
}
const DEFAULT_LEVEL := 0.75


static func level_of(id: String) -> float:
	return LEVEL.get(id, DEFAULT_LEVEL)


static func has(id: String) -> bool:
	return SOUNDS.has(id)


static func ids() -> Array:
	return SOUNDS.keys()
