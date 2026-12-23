extends Node
## Música de fondo (autoload `Music`). Tres listas, por carpeta:
##   assets/music/world/    de día, en el mundo y la mazmorra: una al azar tras otra
##   assets/music/night/    en la franja de noche, siempre esa (en bucle)
##   assets/music/combat/   mientras hay un combate a la vista: una al azar, en bucle
## Para añadir una canción, basta con dejar el .mp3/.ogg en su carpeta.
## Cambia de lista con un fundido. Los combates se detectan por el grupo
## COMBAT_GROUP (CombatView se mete en él), sin que nadie tenga que avisar.
## La app Música del móvil puede fijar una canción (`pin`): suena en bucle fuera
## de los combates hasta que se quite (`pin("")`). No se guarda en la partida.

const DIR := "res://assets/music/"
const COMBAT_GROUP := "combate"
const VOLUME_DB := -8.0
const FADE := 1.2         ## Segundos del fundido entre canciones.
const CHECK_EVERY := 0.5  ## Cada cuánto mira si toca otra lista.

var _lists := {}          # "world" | "night" | "combat" -> Array[String]
var _players: Array[AudioStreamPlayer] = []
var _current := 0         # índice del reproductor que suena
var _mode := ""
var _track := ""
var _wait := 0.0
## Canción elegida en la app Música ("" = la de cada momento).
var pinned := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for list in ["world", "night", "combat"]:
		_lists[list] = _songs(DIR + list)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		p.bus = Ajustes.BUS_MUSICA   # su volumen, en Opciones
		p.finished.connect(_on_finished.bind(p))
		add_child(p)
		_players.append(p)
	_update()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = CHECK_EVERY
		_update()


## Lista que toca ahora.
func wanted_mode() -> String:
	for node in get_tree().get_nodes_in_group(COMBAT_GROUP):
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			return "combat"
	if pinned != "":
		return "pinned"
	return "night" if GameState.slot_id() == "noche" else "world"


func _update() -> void:
	var mode := wanted_mode()
	if mode != _mode:
		_mode = mode
		_play(_pick(mode))


func _pick(mode: String) -> String:
	if mode == "pinned":
		return pinned
	var songs: Array = _lists.get(mode, [])
	if songs.is_empty():
		return ""
	if songs.size() == 1:
		return songs[0]
	var options := songs.filter(func(s): return s != _track)
	return options[randi() % options.size()]


func _play(path: String) -> void:
	var old := _players[_current]
	if old.playing:
		create_tween().tween_property(old, "volume_db", -80.0, FADE).finished.connect(old.stop)
	if path == "":
		_track = ""
		return
	_track = path
	_current = 1 - _current
	var p := _players[_current]
	var stream: AudioStream = load(path)
	if "loop" in stream:
		stream.set("loop", _mode != "world")   # el mundo encadena canciones
	p.stream = stream
	p.volume_db = -80.0
	p.play()
	create_tween().tween_property(p, "volume_db", VOLUME_DB, FADE)


## Fija la canción `path` (de songs()) o, con "", vuelve a la de cada momento.
func pin(path: String) -> void:
	pinned = path
	_mode = ""
	_update()


## Lo que está sonando ("" si nada).
func current_track() -> String:
	return _track


## Todas las canciones, por lista: [{path, list}].
func songs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for list: String in ["world", "night", "combat"]:
		for path: String in _lists.get(list, []):
			out.append({"path": path, "list": list})
	return out


## «aqua_motif.mp3» → «Aqua Motif».
static func title_of(path: String) -> String:
	return path.get_file().get_basename().replace("_", " ").capitalize()


## Se acabó una canción del mundo: otra al azar.
func _on_finished(player: AudioStreamPlayer) -> void:
	if player == _players[_current] and _mode == "world":
		_play(_pick("world"))


static func _songs(dir: String) -> Array:
	var out: Array = []
	for file in ResourceLoader.list_directory(dir):
		if file.get_extension().to_lower() in ["mp3", "ogg", "wav"]:
			out.append(dir.path_join(file))
	out.sort()
	return out
