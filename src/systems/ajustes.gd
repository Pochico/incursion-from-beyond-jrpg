class_name Ajustes
extends RefCounted
## Opciones del juego (menú de inicio → Opciones y, en la partida, Móvil → Ajustes).
## Se guardan en `user://ajustes.cfg` (sección «opciones»; el idioma va en
## «juego», ver Idioma) y se aplican al arrancar (App) y al cambiarlas.
##
## Cada opción es de un tipo:
##   "nivel"  volumen de 0 a 10 (izquierda/derecha bajan y suben)
##   "lista"  uno de `valores` (izquierda/derecha pasan al anterior o al siguiente)
## Las dos pantallas leen OPCIONES y llaman a `cambiar(id, paso)`: para añadir una
## opción basta con meterla aquí, darle valor por defecto y aplicarla en `_aplicar`.

const SECCION := "opciones"
const BUS_MUSICA := "Musica"
const BUS_EFECTOS := "Efectos"

const OPCIONES := [
	{"id": "volumen_general", "tipo": "nivel", "label": "Volumen general", "desc": "El volumen de todo el juego."},
	{"id": "volumen_musica", "tipo": "nivel", "label": "Música", "desc": "El volumen de la música."},
	{"id": "volumen_efectos", "tipo": "nivel", "label": "Efectos de sonido", "desc": "El volumen de los efectos (golpes, menús, pasos...)."},
	{"id": "visualizacion", "tipo": "lista", "label": "Visualización", "desc": "Estilo de la vista 3D de las mazmorras: normal, como en PS2 o como en PS1.",
		"valores": ["normal", "ps2", "ps1"], "nombres": {"normal": "Normal", "ps2": "PS2", "ps1": "PS1"}},
	{"id": "velocidad_texto", "tipo": "lista", "label": "Velocidad del texto", "desc": "Lo rápido que se escriben las frases de las conversaciones.",
		"valores": ["lenta", "normal", "rapida", "instantanea"],
		"nombres": {"lenta": "Lenta", "normal": "Normal", "rapida": "Rápida", "instantanea": "Al momento"}},
	{"id": "temblor", "tipo": "lista", "label": "Temblores de pantalla", "desc": "Que la pantalla tiemble con los golpes y los terremotos.",
		"valores": ["si", "no"], "nombres": {"si": "Sí", "no": "No"}},
	{"id": "vibracion", "tipo": "lista", "label": "Vibración", "desc": "Que el móvil vibre al recibir golpes en combate.",
		"valores": ["si", "no"], "nombres": {"si": "Sí", "no": "No"}, "solo_tactil": true},
	{"id": "pantalla_completa", "tipo": "lista", "label": "Pantalla completa", "desc": "Ventana o pantalla completa (también con F11).",
		"valores": ["no", "si"], "nombres": {"si": "Sí", "no": "No"}, "solo_escritorio": true},
	{"id": "ayudas", "tipo": "lista", "label": "Ayudas", "desc": "Fichas que explican cada cosa la primera vez que sale. Se pueden releer en Móvil → Guía.",
		"valores": ["si", "no"], "nombres": {"si": "Sí", "no": "No"}},
	{"id": "idioma", "tipo": "lista", "label": "Idioma", "desc": "El idioma de los textos del juego."},
]

const POR_DEFECTO := {
	"volumen_general": 8, "volumen_musica": 8, "volumen_efectos": 8,
	"visualizacion": "normal", "velocidad_texto": "normal", "temblor": "si",
	"vibracion": "si", "pantalla_completa": "no", "ayudas": "si",
}
## Letras por segundo de cada velocidad del texto (0 = de golpe).
const LETRAS_POR_SEGUNDO := {"lenta": 28.0, "normal": 48.0, "rapida": 90.0, "instantanea": 0.0}

static var _valores := {}
static var _cargado := false


## Al arrancar (App._ready): lee el archivo y lo aplica todo.
static func aplicar_guardado() -> void:
	_cargar()
	_crear_buses()
	for o: Dictionary in OPCIONES:
		_aplicar(o.id)


## Las opciones que se ven en esta plataforma (vibración solo en táctil,
## pantalla completa solo en escritorio, idioma si hay más de uno).
static func visibles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in OPCIONES:
		if o.get("solo_tactil", false) and not App.is_touch():
			continue
		if o.get("solo_escritorio", false) and (OS.has_feature("mobile") or OS.has_feature("web")):
			continue
		if o.id == "idioma" and Idioma.disponibles().size() < 2:
			continue
		out.append(o)
	return out


static func opcion(id: String) -> Dictionary:
	for o: Dictionary in OPCIONES:
		if o.id == id:
			return o
	return {}


static func valor(id: String) -> Variant:
	if id == "idioma":
		return Idioma.actual()
	_cargar()
	return _valores.get(id, POR_DEFECTO.get(id))


static func nivel(id: String) -> int:
	return clampi(int(valor(id)), 0, 10)


static func activo(id: String) -> bool:
	return str(valor(id)) == "si"


## El valor tal y como se enseña («8», «PS2», «Rápida», «English»), ya traducido.
static func texto_valor(id: String) -> String:
	var o := opcion(id)
	if o.get("tipo") == "nivel":
		return str(nivel(id))
	if id == "idioma":
		return Idioma.nombre(Idioma.actual())
	return Idioma.t(String(o.get("nombres", {}).get(str(valor(id)), str(valor(id)))))


static func _valores_de(o: Dictionary) -> Array:
	return Idioma.disponibles() if o.id == "idioma" else o.get("valores", [])


## Sube o baja un nivel, o pasa al valor anterior o siguiente (dando la vuelta).
static func cambiar(id: String, paso: int) -> void:
	var o := opcion(id)
	if o.is_empty():
		return
	if o.tipo == "nivel":
		establecer(id, clampi(nivel(id) + paso, 0, 10))
	else:
		var lista := _valores_de(o)
		if lista.is_empty():
			return
		establecer(id, lista[posmod(lista.find(valor(id)) + paso, lista.size())])


static func establecer(id: String, v: Variant) -> void:
	if id == "idioma":
		Idioma.cambiar(str(v))
		return
	_cargar()
	_valores[id] = v
	var cfg := ConfigFile.new()
	cfg.load(Idioma.AJUSTES)
	cfg.set_value(SECCION, id, v)
	cfg.save(Idioma.AJUSTES)
	_aplicar(id)


## Letras por segundo al escribir los diálogos (0 = todo de golpe).
static func letras_por_segundo() -> float:
	return LETRAS_POR_SEGUNDO.get(str(valor("velocidad_texto")), 48.0)


## Vibra el móvil (si está activado y se juega en táctil).
static func vibrar(ms: int = 80) -> void:
	if activo("vibracion") and App.is_touch():
		Input.vibrate_handheld(ms)


## Volumen de 0 a 10 → decibelios (0 = silencio).
static func decibelios(n: int) -> float:
	return -80.0 if n <= 0 else linear_to_db(pow(n / 10.0, 2.0))


static func _cargar() -> void:
	if _cargado:
		return
	_cargado = true
	_valores = POR_DEFECTO.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(Idioma.AJUSTES) != OK:
		return
	for id: String in POR_DEFECTO:
		_valores[id] = cfg.get_value(SECCION, id, POR_DEFECTO[id])


## Buses de música y de efectos (hijos del general) si el proyecto no los trae.
static func _crear_buses() -> void:
	for bus: String in [BUS_MUSICA, BUS_EFECTOS]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


static func _aplicar(id: String) -> void:
	match id:
		"volumen_general":
			_volumen("Master", nivel(id))
		"volumen_musica":
			_volumen(BUS_MUSICA, nivel(id))
		"volumen_efectos":
			_volumen(BUS_EFECTOS, nivel(id))
		"visualizacion":
			DungeonLook.current = str(valor(id)) if DungeonLook.PRESETS.has(str(valor(id))) else "normal"
		"pantalla_completa":
			if OS.has_feature("mobile") or OS.has_feature("web") or DisplayServer.get_name() == "headless":
				return
			var win := (Engine.get_main_loop() as SceneTree).root
			var full := win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
			if activo(id) != full:
				win.mode = Window.MODE_FULLSCREEN if activo(id) else Window.MODE_WINDOWED


static func _volumen(bus: String, n: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_volume_db(i, decibelios(n))
	AudioServer.set_bus_mute(i, n <= 0)
