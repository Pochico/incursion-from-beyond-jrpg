extends Node
## Música de fondo (autoload `Music`). Tres listas, por carpeta:
##   assets/musica/mundo/    de día, en el mundo y la mazmorra: una al azar tras otra
##   assets/musica/noche/    en la franja de noche, siempre esa (en bucle)
##   assets/musica/combate/  mientras hay un combate a la vista: una al azar, en bucle
## Para añadir una canción, basta con dejar el .mp3/.ogg en su carpeta.
## Cambia de lista con un fundido. Los combates se detectan por el grupo
## COMBAT_GROUP (CombatView se mete en él), sin que nadie tenga que avisar.

const DIR := "res://assets/musica/"
const COMBAT_GROUP := "combate"
const VOLUME_DB := -8.0
const FADE := 1.2         ## Segundos del fundido entre canciones.
const CHECK_EVERY := 0.5  ## Cada cuánto mira si toca otra lista.

var _lists := {}          # "mundo" | "noche" | "combate" -> Array[String]
var _players: Array[AudioStreamPlayer] = []
var _current := 0         # índice del reproductor que suena
var _mode := ""
var _track := ""
var _wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for list in ["mundo", "noche", "combate"]:
		_lists[list] = _songs(DIR + list)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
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
			return "combate"
	return "noche" if GameState.slot_id() == "noche" else "mundo"


func _update() -> void:
	var mode := wanted_mode()
	if mode != _mode:
		_mode = mode
		_play(_pick(mode))


func _pick(mode: String) -> String:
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
		stream.set("loop", _mode != "mundo")   # el mundo encadena canciones
	p.stream = stream
	p.volume_db = -80.0
	p.play()
	create_tween().tween_property(p, "volume_db", VOLUME_DB, FADE)


## Se acabó una canción del mundo: otra al azar.
func _on_finished(player: AudioStreamPlayer) -> void:
	if player == _players[_current] and _mode == "mundo":
		_play(_pick("mundo"))


static func _songs(dir: String) -> Array:
	var out: Array = []
	for file in ResourceLoader.list_directory(dir):
		if file.get_extension().to_lower() in ["mp3", "ogg", "wav"]:
			out.append(dir.path_join(file))
	out.sort()
	return out
