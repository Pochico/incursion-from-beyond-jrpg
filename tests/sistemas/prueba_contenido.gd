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
