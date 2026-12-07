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
