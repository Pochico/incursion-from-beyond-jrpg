extends Prueba
## El selector de conversaciones y las ayudas de Story para los diálogos.


func prueba_indicadores_con_valor() -> void:
	GameState.set_flag("a", "yuna")
	GameState.set_flag("b", 0)
	GameState.set_flag("c", "")
	GameState.set_flag("d", 3)
	ok(Story.flag("a"), "un texto no vacío es verdad")
	ok(not Story.flag("b"), "un 0 es mentira")
	ok(not Story.flag("c"), "un texto vacío es mentira")
	ok(Story.flag("d"), "un número distinto de 0 es verdad")
	ok(not Story.flag("no_existe"), "lo que no existe es mentira")
	Story.add("cuenta", 2)
	Story.add("cuenta", 3)
	igual(Story.count("cuenta"), 5, "contador")
	Story.clear_flag("cuenta")
	igual(Story.count("cuenta"), 0, "contador borrado")


func prueba_primera_charla_y_celos() -> void:
	igual(Story.pick("kenji", "hablar").get("cue", ""), "kenji_hablar_primera", "la primera charla con Kenji")
	Story.mark_seen("kenji_hablar_primera")
	Acquaintance.befriend("yuna")   # Ren la conoce el día 8
	GameState.set_flag("celoso_kenji", "yuna")
	igual(Story.pick("kenji", "hablar").get("cue", ""), "kenji_hablar_celoso", "Kenji celoso cuenta lo de Yuna")
	igual(Story.flag_name("celoso_kenji"), "Yuna", "nombre de quien guarda el indicador")


func prueba_todas_las_reglas_se_leen() -> void:
	# Cada .dialogue con reglas tiene al menos una conversación para «hablar».
	for who in ["kenji", "yuna", "rika", "shiori", "akane"]:
		ok(not Story.pick(who, "hablar").is_empty(), "%s tiene algo que decir al hablar" % who)
	ok(Story.has_cue("intro"), "existe el despertar (intro)")


## Todos los contactos contestan al saludo del móvil con su propio diálogo (no el
## de respaldo) y con variedad: el cue que sale tiene al menos 5 variantes.
func prueba_todos_contestan_al_movil_con_variedad() -> void:
	for id: String in CharacterDB.CONTACTS:
		var entrada := Story.pick(id, "movil")
		ok(str(entrada.get("cue", "")).begins_with(id + "_movil"), "%s contesta al móvil con lo suyo" % id)
		var texto := FileAccess.get_file_as_string("res://src/dialogue/%s.dialogue" % id)
		var bloque := texto.substr(texto.find("~ %s\n" % entrada.get("cue", "")))
		bloque = bloque.substr(0, bloque.find("=> END"))
		var variantes := 0
		for linea in bloque.split("\n"):
			if linea.begins_with("%"):
				variantes += 1
		ok(variantes >= 5, "%s tiene variedad al saludarle (%d)" % [id, variantes])
