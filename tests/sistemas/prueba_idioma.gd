extends Prueba
## Traducciones (Idioma): con una traducción de prueba cargada, la interfaz, los
## formatos y los diálogos salen en ese idioma; sin ella, en español.

const LOC := "zz"
var _traduccion: Translation
var _antes := ""


func preparar() -> void:
	super.preparar()
	_antes = TranslationServer.get_locale()
	_traduccion = Translation.new()
	_traduccion.locale = LOC
	_traduccion.add_message("Nivel %d", "Level %d")
	_traduccion.add_message("Rayo del ojo", "Eye beam")
	_traduccion.add_message("%s usa %s.", "%s uses %s.")
	_traduccion.add_message("Hola, Ren.", "Hi, Ren.", "dialogue")
	TranslationServer.add_translation(_traduccion)


func _limpiar() -> void:
	TranslationServer.remove_translation(_traduccion)
	TranslationServer.set_locale(_antes)


func prueba_en_espanol_no_cambia_nada() -> void:
	TranslationServer.set_locale("es")
	igual(Idioma.actual(), "es", "el original es el español")
	igual(Idioma.t("Rayo del ojo"), "Rayo del ojo", "sin traducir")
	igual(Idioma.f("Nivel %d", 3), "Nivel 3", "formato en español")
	_limpiar()


func prueba_interfaz_y_formatos_traducidos() -> void:
	TranslationServer.set_locale(LOC)
	ok(LOC in Idioma.disponibles(), "el idioma cargado aparece en Opciones")
	igual(Idioma.actual(), LOC, "idioma actual")
	igual(Idioma.t("Rayo del ojo"), "Eye beam", "texto suelto")
	igual(Idioma.t("Algo sin traducir"), "Algo sin traducir", "lo que falta sale en español")
	igual(Idioma.f("Nivel %d", 7), "Level 7", "formato con número")
	igual(Idioma.f("%s usa %s.", ["Rika", "Rayo del ojo"]), "Rika uses Eye beam.", "también los textos de dentro")
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS   # lo que heredan en la pantalla
	label.text = "Rayo del ojo"
	igual(label.get_text(), "Rayo del ojo", "el Label guarda el original...")
	igual(label.atr(label.text), "Eye beam", "...y lo muestra traducido")
	label.free()
	_limpiar()


func prueba_dialogos_con_su_contexto() -> void:
	TranslationServer.set_locale(LOC)
	igual(DialogueManager.translate({"text": "Hola, Ren."}), "Hi, Ren.", "Dialogue Manager usa el contexto «dialogue»")
	igual(Idioma.t("Hola, Ren."), "Hola, Ren.", "la interfaz no mezcla el contexto de los diálogos")
	_limpiar()


func prueba_opciones_cambia_y_guarda_el_idioma() -> void:
	TranslationServer.set_locale("es")
	var cfg := ConfigFile.new()
	var habia := cfg.load(Idioma.AJUSTES) == OK
	var siguiente := Idioma.siguiente()
	ok(siguiente != "es", "pasa al siguiente idioma")
	igual(Idioma.actual(), siguiente, "y queda puesto")
	var leido := ConfigFile.new()
	leido.load(Idioma.AJUSTES)
	igual(leido.get_value("juego", "idioma", ""), siguiente, "se guarda en los ajustes")
	if habia:
		cfg.save(Idioma.AJUSTES)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Idioma.AJUSTES))
	_limpiar()
