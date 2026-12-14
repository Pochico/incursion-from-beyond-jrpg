extends Prueba
## Opciones (Ajustes), agenda del móvil (Quests.agenda), canción fija de la app
## Música (Music.pin) y los datos de la subida de nivel (GameState.add_xp).

var _cfg := ConfigFile.new()
var _habia := false


func preparar() -> void:
	super.preparar()
	_habia = _cfg.load(Idioma.AJUSTES) == OK


## Deja el archivo de ajustes como estaba y vuelve a aplicarlo.
func _restaurar() -> void:
	if _habia:
		_cfg.save(Idioma.AJUSTES)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Idioma.AJUSTES))
	Ajustes._cargado = false
	Ajustes.aplicar_guardado()


func prueba_volumen_entre_0_y_10_y_se_guarda() -> void:
	Ajustes.establecer("volumen_musica", 10)
	Ajustes.cambiar("volumen_musica", 1)
	igual(Ajustes.nivel("volumen_musica"), 10, "no pasa de 10")
	for i in 12:
		Ajustes.cambiar("volumen_musica", -1)
	igual(Ajustes.nivel("volumen_musica"), 0, "ni baja de 0")
	var bus := AudioServer.get_bus_index(Ajustes.BUS_MUSICA)
	ok(bus != -1, "existe el bus de la música")
	ok(AudioServer.is_bus_mute(bus), "a 0, la música calla")
	Ajustes.cambiar("volumen_musica", 3)
	var leido := ConfigFile.new()
	leido.load(Idioma.AJUSTES)
	igual(int(leido.get_value(Ajustes.SECCION, "volumen_musica", -1)), 3, "se guarda en el archivo")
	ok(not AudioServer.is_bus_mute(bus), "y vuelve a sonar")
	_restaurar()


func prueba_visualizacion_y_velocidad() -> void:
	Ajustes.establecer("visualizacion", "normal")
	Ajustes.cambiar("visualizacion", 1)
	igual(DungeonLook.current, "ps2", "la visualización pasa al estilo de la mazmorra")
	Ajustes.cambiar("visualizacion", 1)
	Ajustes.cambiar("visualizacion", 1)
	igual(DungeonLook.current, "normal", "y da la vuelta")
	Ajustes.establecer("velocidad_texto", "instantanea")
	igual(Ajustes.letras_por_segundo(), 0.0, "«Al momento»: el texto sale entero")
	Ajustes.establecer("velocidad_texto", "lenta")
	ok(Ajustes.letras_por_segundo() < Ajustes.LETRAS_POR_SEGUNDO.normal, "lenta va más despacio que normal")
	Ajustes.establecer("temblor", "no")
	ok(not Ajustes.activo("temblor"), "se pueden quitar los temblores")
	_restaurar()


func prueba_opciones_visibles() -> void:
	var ids: Array = Ajustes.visibles().map(func(o: Dictionary) -> String: return o.id)
	for id: String in ["volumen_general", "volumen_musica", "volumen_efectos", "visualizacion", "velocidad_texto"]:
		ok(id in ids, "sale la opción " + id)
	for o: Dictionary in Ajustes.OPCIONES:
		ok(o.id == "idioma" or Ajustes.POR_DEFECTO.has(o.id), "%s tiene valor por defecto" % o.id)
		ok(Ajustes.texto_valor(o.id) != "", "%s se puede enseñar" % o.id)


func prueba_agenda_de_la_semana() -> void:
	var dias := Quests.agenda()
	igual(dias.size(), 7, "la agenda enseña 7 días")
	ok(String(dias[0].header).begins_with("Hoy"), "el primero es hoy")
	ok(String(dias[1].header).begins_with("Mañana"), "el segundo, mañana")
	# Algún día lectivo con clase (la primera semana tiene días con guion).
	var con_clase := false
	for d: Dictionary in dias:
		for e: Dictionary in d.entries:
			if e.title == "Clase":
				con_clase = true
	ok(con_clase, "hay clase algún día de la semana")


func prueba_cancion_fija_de_la_app_musica() -> void:
	var songs := Music.songs()
	ok(not songs.is_empty(), "hay canciones")
	Music.pin(songs[0].path)
	igual(Music.wanted_mode(), "pinned", "con una elegida, suena esa")
	Music.pin("")
	ok(Music.wanted_mode() != "pinned", "sin elegir, la de cada momento")
	igual(Music.title_of("res://a/aqua_motif.mp3"), "Aqua Motif", "nombre bonito de la canción")


func prueba_subida_de_nivel_trae_antes_y_despues() -> void:
	var r := GameState.level_up("kenji")
	igual(r.to, r.from + 1, "sube un nivel")
	ok(r.has("before") and r.has("after"), "trae los atributos de antes y de después")
	ok(int(r.after.PV) > int(r.before.PV), "los PV máximos crecen")
	var sin := GameState.add_xp("kenji", 1)
	ok(not sin.has("before"), "si no sube, no trae comparación")
