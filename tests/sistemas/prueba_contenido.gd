extends Prueba
## Que todo lo que pide el código exista: las escenas (cues) que se llaman por
## nombre desde los scripts y desde los datos del capítulo.


func _cues_en_codigo() -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("Story\\.cue\\(\"([a-z0-9_]+)\"\\)")
	for dir in ["res://src/screens/", "res://src/systems/", "res://src/autoload/"]:
		for ruta in _scripts(dir):
			for m in re.search_all(FileAccess.get_file_as_string(ruta)):
				out.append(m.get_string(1))
	return out


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			out.append_array(_scripts(dir + f))
		elif f.ends_with(".gd"):
			out.append(dir + f)
	return out


func prueba_escenas_del_codigo() -> void:
	var cues := _cues_en_codigo()
	ok(cues.size() > 0, "se encuentran escenas pedidas desde el código (%d)" % cues.size())
	for c in cues:
		ok(Story.has_cue(c), "existe la escena «%s» que pide el código" % c)


func prueba_escenas_de_los_datos() -> void:
	for id: String in ChapterDB.PLANS:
		for s: Dictionary in ChapterDB.PLANS[id].get("scenes", []):
			ok(Story.has_cue(s.cue), "plan %s: existe «%s»" % [id, s.cue])
	for dia in ChapterDB.MORNINGS:
		ok(Story.has_cue(ChapterDB.MORNINGS[dia].cue), "mañana del día %d: existe su escena" % dia)
	for id: String in ChapterDB.BEATS:
		var b: Dictionary = ChapterDB.BEATS[id]
		if b.has("cue"):
			for sufijo in ["_aparece", "_despues"]:
				ok(Story.has_cue(b.cue + sufijo), "suceso %s: existe «%s%s»" % [id, b.cue, sufijo])
	for id: String in TrainingDB.ACTIVITIES:
		var a := TrainingDB.activity(id)
		ok(Story.has_cue(a.cue) and Story.has_cue(a.cue + "_descubre"), "entreno %s: existen sus dos escenas" % id)


## Rutas que pueden faltar a propósito: herramientas que viven en su rama e
## imágenes que aún no existen y tienen plan B en el código.
const PUEDEN_FALTAR := [
	"res://src/tools/editor_mazmorras/editor_mazmorras.tscn",   # rama herramientas/editor-mazmorras
	# Retratos que el usuario aún tiene que generar (sin ellos no salen en los sitios).
	"res://assets/characters/sora.png",
]


## Rutas a recursos escritas tal cual en scripts, escenas y datos: que existan
## (al mover carpetas de assets/ es lo primero que se rompe).
func prueba_rutas_de_recursos() -> void:
	var re := RegEx.create_from_string("res://(assets|src)/[A-Za-z0-9_./-]+\\.(gdshaderinc|gdshader|png|jpg|glb|mp3|ogg|wav|json|tscn|tres|otf|ttf|gd)")
	var vistos := 0
	for dir in ["res://src/"]:
		for ruta in _archivos(dir, [".gd", ".tscn", ".tres"]):
			for m in re.search_all(FileAccess.get_file_as_string(ruta)):
				var r := m.get_string()
				vistos += 1
				if r in PUEDEN_FALTAR:
					continue
				ok(ResourceLoader.exists(r) or FileAccess.file_exists(r), "%s: no existe %s" % [ruta.get_file(), r])
	ok(vistos > 20, "se comprueban rutas (%d)" % vistos)


func prueba_musica_y_modelos() -> void:
	for lista in ["world", "night", "combat"]:
		ok(not Music._lists.get(lista, []).is_empty(), "hay canciones en assets/music/%s/" % lista)
	ok(ResourceLoader.exists(EnemyModel.DIR + "turbina.glb"), "el modelo de la turbina está en assets/models/enemies/")


func _archivos(dir: String, ext: Array) -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			out.append_array(_archivos(dir + f, ext))
		elif ext.any(func(e: String) -> bool: return f.ends_with(e)):
			out.append(dir + f)
	return out


## Las variantes al azar de una sola línea van con espacio («% Rika: ...»): sin él,
## Dialogue Manager enseña el «%» o toma «%Rika» por un personaje.
func prueba_variantes_de_una_linea() -> void:
	for f: String in DirAccess.get_files_at("res://src/dialogue/"):
		if not f.ends_with(".dialogue"):
			continue
		var lineas := FileAccess.get_file_as_string("res://src/dialogue/" + f).split("\n")
		for i in lineas.size():
			var l := lineas[i].strip_edges(true, false)
			ok(not (l.begins_with("%") and l.length() > 1 and l[1] != " "), "%s:%d: «%%» sin espacio detrás" % [f, i + 1])
