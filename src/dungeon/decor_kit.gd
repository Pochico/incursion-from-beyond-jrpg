class_name DecorKit
extends RefCounted
## Monta los decorados de las mazmorras (DungeonMap `decor`): los de DecorDB a
## partir de sus piezas, juntando las de cada color en una superficie de una
## sola malla (pocas llamadas de dibujo: van bien en el móvil), y los modelos
## propios (`model` = ruta res:// de un .glb o .tscn) tal cual.
## Las mallas se guardan en caché: muchos decorados iguales comparten la suya.

static var _meshes := {}       ## id -> ArrayMesh
static var _materials := {}    ## color -> StandardMaterial3D
static var _mole_mats := {}    ## id de modelo de archivo -> ShaderMaterial

const MOLE_SHADER := preload("res://src/dungeon/megalito.gdshader")


## Nodo del decorado `d` del mapa ({model, x, y, h, rot, scale}), ya colocado.
static func create(d: Dictionary) -> Node3D:
	var node := model(str(d.get("model", "")))
	var t := DungeonBuilder.tile()
	node.position = Vector3(float(d.get("x", 0.0)) * t, float(d.get("h", 0.0)), float(d.get("y", 0.0)) * t)
	node.rotation.y = deg_to_rad(-float(d.get("rot", 0.0)))
	node.scale = Vector3.ONE * maxf(float(d.get("scale", 1.0)), 0.01)
	return node


## Modelo sin colocar (origen en el suelo, en su centro).
static func model(id: String) -> Node3D:
	if id.begins_with("res://"):
		if ResourceLoader.exists(id):
			var res := load(id)
			if res is PackedScene:
				var inst := (res as PackedScene).instantiate()
				if inst is Node3D:
					return inst
		return _missing()
	if not DecorDB.MODELS.has(id):
		return _missing()
	var mi := MeshInstance3D.new()
	mi.name = id
	mi.mesh = mesh(id)
	if DecorDB.MODELS[id].has("file"):
		if mi.mesh == null:
			mi.free()
			return _missing()
		mi.material_override = _mole_material(id)
	return mi


static func mesh(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	if DecorDB.MODELS[id].has("file"):
		_meshes[id] = _file_mesh(str(DecorDB.MODELS[id].file))
		return _meshes[id]
	var by_color := {}   # color -> SurfaceTool
	for part: Dictionary in DecorDB.MODELS[id].parts:
		var c: String = part.get("c", "hormigon")
		if not by_color.has(c):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by_color[c] = st
		for piece: Dictionary in _pieces(part):
			var prim := _primitive(piece)
			(by_color[c] as SurfaceTool).append_from(prim.mesh, 0, prim.xform)
	var out := ArrayMesh.new()
	for c: String in by_color:
		(by_color[c] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, material(c))
	_meshes[id] = out
	return out


## Malla del primer MeshInstance3D de un .glb (null si no está).
static func _file_mesh(path: String) -> ArrayMesh:
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var inst := scene.instantiate()
	var out: ArrayMesh = null
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		out = (mi as MeshInstance3D).mesh as ArrayMesh
		break
	inst.free()
	return out


static func _mole_material(id: String) -> ShaderMaterial:
	if not _mole_mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = MOLE_SHADER
		m.set_shader_parameter("top", float(DecorDB.MODELS[id].get("top", 16.0)))
		_mole_mats[id] = m
	return _mole_mats[id]


## La pieza, o sus trozos si lleva `rep` (una tira de ventanas en n ventanas).
static func _pieces(part: Dictionary) -> Array[Dictionary]:
	var n := int(part.get("rep", 1))
	if n <= 1 or str(part.get("s", "box")) != "box":
		return [part]
	var size: Array = part.size
	var at: Array = part.get("at", [0, 0, 0])
	var step := float(size[0]) / n
	var out: Array[Dictionary] = []
	for i in n:
		var one := part.duplicate()
		one.erase("rep")
		one.size = [step * 0.6, size[1], size[2]]
		one.at = [float(at[0]) - float(size[0]) * 0.5 + step * (i + 0.5), at[1], at[2]]
		out.append(one)
	return out


## Malla primitiva de una pieza y dónde va: {mesh, xform}.
static func _primitive(part: Dictionary) -> Dictionary:
	var size: Array = part.get("size", [1, 1, 1])
	var seg := int(part.get("seg", 10))
	var m: PrimitiveMesh
	var h := 0.0
	match str(part.get("s", "box")):
		"cyl", "cone":
			var cyl := CylinderMesh.new()
			h = float(size[1])
			cyl.height = h
			cyl.bottom_radius = float(size[0])
			var top := 0.0 if part.s == "cone" else float(size[0])
			cyl.top_radius = float(size[2]) if size.size() > 2 else top
			cyl.radial_segments = seg
			cyl.rings = 1
			m = cyl
		"sphere":
			var sp := SphereMesh.new()
			sp.radius = float(size[0])
			h = sp.radius * 2.0
			sp.height = h
			sp.radial_segments = 10
			sp.rings = 6
			m = sp
		_:
			var box := BoxMesh.new()
			box.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
			h = box.size.y
			m = box
	var at: Array = part.get("at", [0, 0, 0])
	var basis := Basis.from_euler(Vector3(deg_to_rad(float(part.get("rx", 0.0))),
			deg_to_rad(float(part.get("ry", 0.0))), deg_to_rad(float(part.get("rz", 0.0)))))
	var pos := Vector3(float(at[0]), float(at[1]), float(at[2]))
	# Sin tumbar, `at` es la base; tumbada (rx/rz), su centro.
	if float(part.get("rx", 0.0)) == 0.0 and float(part.get("rz", 0.0)) == 0.0:
		pos.y += h * 0.5
	return {"mesh": m, "xform": Transform3D(basis, pos)}


static func material(color_id: String) -> StandardMaterial3D:
	if _materials.has(color_id):
		return _materials[color_id]
	var info: Dictionary = DecorDB.COLORS.get(color_id, {"color": "ff00ff"})
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(info.color)
	m.roughness = float(info.get("rough", 0.9))
	m.metallic = float(info.get("metal", 0.0))
	if info.has("emit"):
		m.emission_enabled = true
		m.emission = Color(info.color)
		m.emission_energy_multiplier = float(info.emit)
		m.disable_fog = info.get("far", false)   # los pilotos se ven de lejos a través de la niebla
	_materials[color_id] = m
	return m


## Caja magenta: modelo que no se encuentra.
static func _missing() -> Node3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.MAGENTA
	mi.material_override = m
	mi.position.y = 0.5
	var root := Node3D.new()
	root.add_child(mi)
	return root
