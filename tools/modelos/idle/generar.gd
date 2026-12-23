extends SceneTree
## Rig estimado, idle y paso (`walk`, salvo las fijas) en bucle para los modelos de enemigos (assets/models/enemies/<id>.glb).
## Los modelos de Meshy vienen sin esqueleto: con los huesos de rigs.gd (medidos a ojo
## en vistas de frente, lado y arriba) se reparte cada vértice al hueso más cercano
## (al segmento, con el sesgo del hueso; dos huesos en las fronteras) y se genera la
## animación `idle` con las oscilaciones de rigs.gd, más `walk` (andar, para las
## patrullas de la mazmorra) deducida de los nombres de los huesos: muslos y patas
## alternas (bípedos, cuatro patas al trote, trípodes), brazos al contrario, colas que
## se mecen, alas más rápidas y el cuerpo que sube y baja inclinado hacia delante;
## `walk` en el rig ajusta {length, stride (grados), bob (m), lean (grados)}.
## Sobrescribe el GLB (textura en JPG).
## Se puede repetir sobre un modelo ya hecho: usa la malla en reposo y rehace todo.
##
##   godot --headless --path . -s tools/modelos/idle/generar.gd -- [--colores <carpeta>] [ids...]
##
## Sin ids, todos los de rigs.gd. --colores guarda además una copia con un color por
## hueso, para ver el reparto (no la dejes en el proyecto).

const Rigs := preload("rigs.gd")
const DIR := "res://assets/models/enemies"
const FPS := 15
const PALETTE := [Color.RED, Color.LIME, Color.BLUE, Color.YELLOW, Color.MAGENTA, Color.CYAN, Color.ORANGE,
	Color.PURPLE, Color.WHITE, Color.SADDLE_BROWN, Color.PINK, Color.DARK_GREEN, Color.NAVY_BLUE, Color.GOLD,
	Color.GRAY, Color.TEAL, Color.CORAL, Color.BLACK]

var colors_dir := ""


func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-8), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _init() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var i := args.find("--colores")
	if i >= 0:
		colors_dir = args[i + 1]
		args = args.slice(0, i) + args.slice(i + 2)
		DirAccess.make_dir_recursive_absolute(colors_dir)
	var rigs: Dictionary = Rigs.all()
	var ids: Array = args if not args.is_empty() else rigs.keys()
	for id: String in ids:
		if not rigs.has(id):
			push_error("Sin rig en rigs.gd: " + id)
			continue
		var path := ProjectSettings.globalize_path("%s/%s.glb" % [DIR, id])
		_build(id, rigs[id], path, path)
	quit()


func _build(id: String, rig: Dictionary, path: String, out_path: String) -> void:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(path, st)
	var src: Node = doc.generate_scene(st)
	var mi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	var xf := Transform3D()
	var cur: Node = mi
	while cur is Node3D:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	var material: Material = mi.get_active_material(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: Array = rig["bones"]
	var heads := {}
	var bone_index := {}
	for i in bones.size():
		heads[bones[i][0]] = bones[i][2]
		bone_index[bones[i][0]] = i

	var bone_ids := PackedInt32Array()
	var weights := PackedFloat32Array()
	var dominant := PackedInt32Array()
	var moved := PackedVector3Array()
	var moved_n := PackedVector3Array()
	var nb := xf.basis.orthonormalized()
	for vi in verts.size():
		var p := xf * verts[vi]
		moved.append(p)
		if normals.size() > vi:
			moved_n.append((nb * normals[vi]).normalized())
		var best := [[INF, 0], [INF, 0]]
		var forced := -1
		for z in rig.get("zones", []):   # la última que lo contiene manda
			if AABB(z[1], (z[2] as Vector3) - (z[1] as Vector3)).has_point(p):
				forced = bone_index[z[0]]
		if forced >= 0:
			bone_ids.append_array([forced, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
			dominant.append(forced)
			continue
		for i in bones.size():
			var d: float = _seg_dist(p, bones[i][2], bones[i][3]) * float(bones[i][4])
			if d < best[0][0]:
				best[1] = best[0]
				best[0] = [d, i]
			elif d < best[1][0]:
				best[1] = [d, i]
		var w0 := 1.0
		var w1 := 0.0
		if bones.size() > 1 and best[1][0] < best[0][0] * 1.3 + 0.015:
			var a := 1.0 / pow(best[0][0] + 0.01, 4.0)
			var b := 1.0 / pow(best[1][0] + 0.01, 4.0)
			w0 = a / (a + b)
			w1 = b / (a + b)
		bone_ids.append_array([best[0][1], best[1][1] if w1 > 0.0 else 0, 0, 0])
		weights.append_array([w0, w1, 0.0, 0.0])
		dominant.append(best[0][1])
	src.free()

	var out := Node3D.new()
	out.name = id
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	out.add_child(skel)
	skel.owner = out
	var skin := Skin.new()
	for b in bones:
		var idx := skel.add_bone(b[0])
		var parent_head := Vector3.ZERO
		if b[1] != "":
			skel.set_bone_parent(idx, skel.find_bone(b[1]))
			parent_head = heads[b[1]]
		var rest := Transform3D(Basis(), (b[2] as Vector3) - parent_head)
		skel.set_bone_rest(idx, rest)
		skel.set_bone_pose(idx, rest)
		skin.add_named_bind(b[0], Transform3D(Basis(), -(b[2] as Vector3)))

	var na := arrays.duplicate()
	na[Mesh.ARRAY_VERTEX] = moved
	if moved_n.size() == moved.size():
		na[Mesh.ARRAY_NORMAL] = moved_n
	na[Mesh.ARRAY_TANGENT] = null
	na[Mesh.ARRAY_BONES] = bone_ids
	na[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
	mesh.surface_set_material(0, material)
	var body := MeshInstance3D.new()
	body.name = "Cuerpo"
	body.mesh = mesh
	body.skin = skin
	skel.add_child(body)
	body.owner = out
	body.skeleton = NodePath("..")

	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	out.add_child(player)
	player.owner = out
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _idle(rig, heads))
	if not rig.get("fixed", false):
		lib.add_animation("walk", _walk(rig, heads))
	player.add_animation_library("", lib)

	var ed := GLTFDocument.new()
	ed.image_format = "JPEG"
	ed.lossy_quality = 0.9
	var es := GLTFState.new()
	ed.append_from_scene(out, es)
	var err := ed.write_to_filesystem(es, out_path)
	print("%s: %d vértices, %d huesos, error %d" % [id, verts.size(), bones.size(), err])
	if colors_dir == "":
		out.free()
		return

	var cols := PackedColorArray()
	for d in dominant:
		cols.append(PALETTE[d % PALETTE.size()])
	na[Mesh.ARRAY_COLOR] = cols
	var mesh2 := ArrayMesh.new()
	mesh2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
	var m2 := StandardMaterial3D.new()
	m2.vertex_color_use_as_albedo = true
	mesh2.surface_set_material(0, m2)
	body.mesh = mesh2
	var cd := GLTFDocument.new()
	var cs := GLTFState.new()
	cd.append_from_scene(out, cs)
	cd.write_to_filesystem(cs, "%s/%s.glb" % [colors_dir, id])
	out.free()


func _idle(rig: Dictionary, heads: Dictionary) -> Animation:
	var length: float = rig["length"]
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR
	var w := TAU / length
	var n := int(round(length * FPS))
	var moves: Dictionary = rig["moves"]
	for bone: String in moves:
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath("Skeleton3D:" + bone))
		for k in n + 1:
			var t := length * k / n
			var e := Vector3.ZERO
			for m in moves[bone]:
				var s := sin(float(m[3]) * w * t + float(m[4]))
				e += Vector3(m[0], m[1], m[2]) * s
			var q := Quaternion.from_euler(e * (PI / 180.0))
			anim.rotation_track_insert_key(tr, t, q)
	var bob: Array = rig["bob"]
	if not bob.is_empty():
		var bone: String = bob[0]
		var b: Array = rig["bones"].filter(func(x): return x[0] == bone)[0]
		var parent_head: Vector3 = heads[b[1]] if b[1] != "" else Vector3.ZERO
		var rest: Vector3 = heads[bone] - parent_head
		var pt := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(pt, NodePath("Skeleton3D:" + bone))
		for k in n + 1:
			var t := length * k / n
			anim.position_track_insert_key(pt, t, rest + Vector3(0.0, float(bob[1]) * sin(float(bob[2]) * w * t), 0.0))
	return anim


const WALK_FPS := 30


## Lado y fase de un hueso de pata o brazo por su nombre: musloI/D, thighL/R,
## musloDI (delantero izquierdo)… musloT (trípode, el de atrás). -1 si no es de un lado.
static func _limb_phase(name: String, kind: String) -> float:
	var tail := name.trim_prefix(kind)
	match tail:
		"I", "L": return 0.0
		"D", "R": return PI
		"DI", "TD": return 0.0      # al trote: en diagonal a la vez
		"DD", "TI": return PI
		"T": return TAU * 2.0 / 3.0
	return -1.0


func _walk(rig: Dictionary, heads: Dictionary) -> Animation:
	var opt: Dictionary = rig.get("walk", {})
	var length := float(opt.get("length", 0.8))
	var stride := float(opt.get("stride", 22.0))
	var lean := float(opt.get("lean", 5.0))
	var bob_m := float(opt.get("bob", 0.03))
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR
	var w := TAU / length
	var n := int(round(length * WALK_FPS))
	var bones: Array = rig["bones"]
	var parent := {}
	for b in bones:
		parent[b[0]] = b[1]
	var tripod := bones.any(func(b): return str(b[0]) == "musloT")
	var root: String = bones[0][0]
	for b in bones:
		var name: String = b[0]
		var curve := Callable()   # t -> euler en grados
		var ph := -1.0
		for kind in ["muslo", "thigh"]:
			if name.begins_with(kind):
				ph = _limb_phase(name, kind)
				if tripod and name == "musloD":
					ph = TAU / 3.0
		if ph >= 0.0:
			var p0 := ph
			var d: Vector3 = (b[3] as Vector3) - (b[2] as Vector3)
			if Vector2(d.x, d.z).length() > absf(d.y):
				# Pata abierta hacia el lado (araña): barre hacia delante y se levanta.
				var sx := signf(d.x) if d.x != 0.0 else 1.0
				curve = func(t: float) -> Vector3:
					return Vector3(0.0, -sx * stride * sin(w * t + p0), sx * stride * 0.6 * maxf(0.0, sin(w * t + p0 + PI * 0.5)))
			else:
				curve = func(t: float) -> Vector3:
					return Vector3(-stride * sin(w * t + p0), 0.0, 0.0)
		elif parent.get(name, "") != "" and (str(parent[name]).begins_with("muslo") or str(parent[name]).begins_with("thigh")) \
				and not _spread(bones, str(parent[name])):
			var up: String = parent[name]
			var pu := _limb_phase(up, "muslo" if up.begins_with("muslo") else "thigh")
			if tripod and up == "musloD":
				pu = TAU / 3.0
			curve = func(t: float) -> Vector3:   # la rodilla se dobla al levantar el pie
				return Vector3(stride * 0.7 * maxf(0.0, sin(w * t + pu + PI * 0.5)), 0.0, 0.0)
		elif name.begins_with("brazo") or name.begins_with("upperArm"):
			var pa := _limb_phase(name, "brazo" if name.begins_with("brazo") else "upperArm")
			if pa >= 0.0:
				curve = func(t: float) -> Vector3:   # al contrario que la pierna de su lado
					return Vector3(stride * 0.6 * sin(w * t + pa), 0.0, 0.0)
		elif name.begins_with("ala"):
			var sg := 1.0 if name.ends_with("I") else -1.0
			curve = func(t: float) -> Vector3:
				return Vector3(0.0, 0.0, sg * 28.0 * sin(w * 2.0 * t))
		elif name.begins_with("cola") or name == "cables" or name.begins_with("pelo"):
			var seg := float(name.right(1)) if name.right(1).is_valid_int() else 1.0
			curve = func(t: float) -> Vector3:
				return Vector3(0.0, 9.0 * sin(w * t - seg * 0.8), 0.0)
		elif name == root:
			var worm := not bones.any(func(x): return str(x[0]).begins_with("muslo") or str(x[0]).begins_with("thigh"))
			curve = func(t: float) -> Vector3:
				return Vector3(lean, (8.0 if worm else 2.5) * sin(w * t), 0.0)
		elif name in ["pecho", "boca"] and not bones.any(func(x): return str(x[0]).begins_with("muslo")):
			curve = func(t: float) -> Vector3:   # el gusano serpentea
				return Vector3(0.0, -10.0 * sin(w * t + 0.9), 0.0)
		if not curve.is_valid():
			continue
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, NodePath("Skeleton3D:" + name))
		for k in n + 1:
			var t := length * k / n
			var e: Vector3 = curve.call(t)
			anim.rotation_track_insert_key(tr, t, Quaternion.from_euler(e * (PI / 180.0)))
	# El cuerpo sube y baja dos veces por ciclo (una por paso).
	var pt := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pt, NodePath("Skeleton3D:" + root))
	var rest: Vector3 = heads[root]
	for k in n + 1:
		var t := length * k / n
		anim.position_track_insert_key(pt, t, rest + Vector3(0.0, bob_m * absf(sin(w * t)), 0.0))
	return anim


## ¿El hueso `name` es una pata abierta hacia el lado? (sus partes de abajo no se doblan)
static func _spread(bones: Array, name: String) -> bool:
	for b in bones:
		if str(b[0]) == name:
			var d: Vector3 = (b[3] as Vector3) - (b[2] as Vector3)
			return Vector2(d.x, d.z).length() > absf(d.y)
	return false
