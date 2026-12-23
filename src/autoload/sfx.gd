extends Node
## Efectos de sonido (autoload `Sfx`). Cada id suena con su archivo de
## `assets/sfx/<id>.ogg` (o .wav/.mp3; con variantes `<id>_2`, `<id>_3`… que se
## alternan al azar) y, si no tiene, con un sonido sintetizado a partir de su
## receta de `SfxDB` (ondas simples, estilo retro). Se preparan todos en un hilo
## al arrancar y se quedan en memoria, para que el primer golpe no espere.
##
##   Sfx.play("disparo")                suena con una pizca de variación de tono
##   Sfx.play("paso", 0.1, -6.0)        más variación y más bajo
##
## Todo va por el bus «Efectos» (su volumen, en Opciones). Los archivos los
## genera tools/sonido/disenar_sfx.py (ver assets/sfx/CREDITOS.md).

const RATE := 22050
const DIR := "res://assets/sfx/"
const VOICES := 10             ## Cuántos sonidos a la vez como mucho.
const MIN_GAP := 0.035         ## No repite el mismo sonido antes de esto (s).
const VOLUME_DB := -4.0

var _cache := {}               # id -> AudioStream
var _mutex := Mutex.new()
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}                # id -> segundo en que sonó por última vez
var _task := -1
var _quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = Ajustes.BUS_EFECTOS
		add_child(p)
		_players.append(p)
	# Los archivos, aquí (cargar recursos desde otro hilo deja objetos sueltos al
	# salir); en el hilo, solo la síntesis de los que no tienen archivo.
	for id: String in SfxDB.ids():
		var file := file_of(id)
		if file != null:
			_cache[id] = file
	_task = WorkerThreadPool.add_task(_prepare_all, false, "Sfx: preparar sonidos")


func _exit_tree() -> void:
	_quitting = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	for p in _players:
		p.stop()
		p.stream = null
	_cache.clear()


## Hace sonar un efecto. `pitch_var`: variación al azar del tono (0.05 = ±5 %),
## para que repetir el mismo no canse. Devuelve si ha sonado.
func play(id: String, pitch_var: float = 0.05, volume_db: float = 0.0) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(id, -1.0)) < MIN_GAP:
		return false
	var stream := stream_of(id)
	if stream == null:
		push_warning("Sfx: no hay sonido «%s»" % id)
		return false
	_last[id] = now
	var p := _free_player()
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = VOLUME_DB + volume_db
	p.play()
	return true


## El sonido de `id`: el archivo de assets/sfx si lo hay o el sintetizado.
func stream_of(id: String) -> AudioStream:
	_mutex.lock()
	var s: AudioStream = _cache.get(id)
	_mutex.unlock()
	if s != null:
		return s
	s = _build(id)
	if s != null:
		_mutex.lock()
		_cache[id] = s
		_mutex.unlock()
	return s


## El archivo de assets/sfx si lo hay (con sus variantes) o, si no, el sintetizado.
static func _build(id: String) -> AudioStream:
	var s := file_of(id)
	if s == null and SfxDB.has(id):
		s = synth(SfxDB.SOUNDS[id], SfxDB.level_of(id))
	return s


## `assets/sfx/<id>.ogg` (o .wav/.mp3) y sus variantes `<id>_2`, `<id>_3`…: con
## varias, cada vez suena una al azar (sin repetir la anterior).
static func file_of(id: String) -> AudioStream:
	var found: Array[AudioStream] = []
	for n in range(1, 10):
		var name := id if n == 1 else "%s_%d" % [id, n]
		var stream: AudioStream = null
		for ext in ["ogg", "wav", "mp3"]:
			var path := "%s%s.%s" % [DIR, name, ext]
			if ResourceLoader.exists(path):
				stream = load(path)
				break
		if stream == null:
			break
		found.append(stream)
	if found.size() <= 1:
		return found[0] if found.size() == 1 else null
	var r := AudioStreamRandomizer.new()
	r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	r.random_pitch = 1.0
	r.random_volume_offset_db = 0.0
	for stream in found:
		r.add_stream(-1, stream)
	return r


func _prepare_all() -> void:
	for id: String in SfxDB.ids():
		_mutex.lock()
		var done := _cache.has(id)
		_mutex.unlock()
		if done or _quitting:
			continue
		var s := synth(SfxDB.SOUNDS[id], SfxDB.level_of(id))
		_mutex.lock()
		if not _cache.has(id):
			_cache[id] = s
		_mutex.unlock()


## Usa el reproductor libre o, si no hay, el que lleve más rato sonando.
func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	_next = (_next + 1) % _players.size()
	return _players[_next]


## Sintetiza una receta (lista de capas, ver SfxDB) en un AudioStreamWAV de 16 bits,
## con el pico en `level` (0–1).
static func synth(layers: Array, level: float = SfxDB.DEFAULT_LEVEL) -> AudioStreamWAV:
	var total := 0.0
	for l: Dictionary in layers:
		total = maxf(total, float(l.get("at", 0.0)) + float(l.d))
	var n := int(total * RATE) + 1
	var mix := PackedFloat32Array()
	mix.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7   # el mismo ruido cada vez
	for l: Dictionary in layers:
		_render_layer(l, mix, rng)
	var peak := 0.0001
	for i in n:
		peak = maxf(peak, absf(mix[i]))
	var gain := level * 32000.0 / peak
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(mix[i] * gain, -32000.0, 32000.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav


static func _render_layer(l: Dictionary, mix: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	var wave: String = l.get("w", "sq")
	var f0: float = l.f[0]
	var f1: float = l.f[1]
	var dur: float = l.d
	var start := int(float(l.get("at", 0.0)) * RATE)
	var attack := maxf(float(l.get("a", 0.005)), 0.001)
	var vol: float = l.get("v", 0.3)
	var duty: float = l.get("duty", 0.5)
	var dec: float = l.get("dec", 2.0)
	var lp: float = clampf(float(l.get("lp", 1.0)), 0.01, 1.0)
	var vib: Array = l.get("vib", [0, 0])
	var arp: Array = l.get("arp", [])
	var ratio := f1 / f0
	var phase := 0.0
	var noise := 0.0
	var filtered := 0.0
	var count := int(dur * RATE)
	for i in count:
		var j := start + i
		if j >= mix.size():
			break
		var t := float(i) / RATE
		var k := t / dur
		var f := f0 * pow(ratio, k)
		if vib[1] > 0.0:
			f *= 1.0 + float(vib[1]) * sin(TAU * float(vib[0]) * t)
		for step: Array in arp:
			if t >= float(step[0]):
				f = f0 * pow(ratio, k) * float(step[1])
		phase += f / RATE
		var wrapped := phase >= 1.0
		phase -= floorf(phase)
		var x := 0.0
		match wave:
			"sq":
				x = 1.0 if phase < duty else -1.0
			"saw":
				x = 2.0 * phase - 1.0
			"tri":
				x = 4.0 * absf(phase - 0.5) - 1.0
			"sin":
				x = sin(TAU * phase)
			"noi":
				if wrapped:   # da una vuelta: nuevo valor de ruido
					noise = rng.randf_range(-1.0, 1.0)
				x = noise
		filtered += lp * (x - filtered)
		var env := t / attack if t < attack else pow(maxf(1.0 - (t - attack) / maxf(dur - attack, 0.001), 0.0), dec)
		mix[j] += filtered * env * vol
