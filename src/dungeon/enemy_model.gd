class_name EnemyModel
extends Node3D
## Modelo 3D de un enemigo en la mazmorra (assets/models/enemies/<id>.glb): gira sobre
## sí mismo para mirar siempre a la cámara, como hacía su retrato plano.
## El modelo se usa a su tamaño (metros, con el origen en los pies) y mirando a +Z,
## como exportan Meshy y glTF. Las criaturas con `hover` en su ficha
## (CharacterDB.hover) flotan a esa altura y suben y bajan despacio.
## Si el GLB trae la animación `idle` (rig y reposo estimados con
## tools/modelos/idle/), la reproduce en bucle, cada criatura en un punto distinto.
## Las que patrullan, al andar (`set_walking`), miran hacia donde van y ponen la
## animación `walk` (si el GLB la trae; las fijas, torreta y centinela, no la tienen).

const DIR := "res://assets/models/enemies/"
const TURN_SPEED := 6.0   ## Lo rápido que se gira hacia la cámara.
const BOB_HEIGHT := 0.08  ## m: vaivén de las que vuelan.
const BOB_SPEED := 1.6

var hover := 0.0
var _time := randf() * TAU
var _walk_dir := Vector3.ZERO   ## hacia dónde anda (cero = quieto, mira a la cámara)


static func path_for(enemy_id: String) -> String:
	var path := "%s%s.glb" % [DIR, enemy_id]
	return path if ResourceLoader.exists(path) else ""


static func create(enemy_id: String) -> EnemyModel:
	var path := path_for(enemy_id)
	if path == "":
		return null
	var node := EnemyModel.new()
	node.name = "Modelo"
	node.hover = CharacterDB.hover(enemy_id)
	node.position.y = node.hover
	node.add_child((load(path) as PackedScene).instantiate())
	return node


func _play_idle() -> void:
	var players := find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var player: AnimationPlayer = players[0]
	if not player.has_animation("idle"):
		return
	var anim := player.get_animation("idle")
	anim.loop_mode = Animation.LOOP_LINEAR
	player.play("idle")
	player.seek(randf() * anim.length, true)


## Empieza a andar hacia `toward` (m, en el plano) o, con Vector3.ZERO, se para.
func set_walking(toward: Vector3) -> void:
	toward.y = 0.0
	_walk_dir = toward
	var players := find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var player: AnimationPlayer = players[0]
	var anim := "walk" if toward != Vector3.ZERO and player.has_animation("walk") else "idle"
	if not player.has_animation(anim) or player.current_animation == anim:
		return
	player.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	player.play(anim, 0.15)


func _ready() -> void:
	_face_camera(1.0)
	_play_idle()


func _process(delta: float) -> void:
	if _walk_dir != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(_walk_dir.x, _walk_dir.z), minf(1.0, delta * TURN_SPEED * 2.0))
	else:
		_face_camera(minf(1.0, delta * TURN_SPEED))
	if hover > 0.0:
		_time += delta * BOB_SPEED
		position.y = hover + sin(_time) * BOB_HEIGHT


func _face_camera(weight: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var to := cam.global_position - global_position
	to.y = 0.0
	if to.length_squared() < 0.0001:
		return
	var target := atan2(to.x, to.z)   # +Z del modelo hacia la cámara
	rotation.y = lerp_angle(rotation.y, target, weight)
