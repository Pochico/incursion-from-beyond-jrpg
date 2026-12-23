extends Prueba
## Efectos de sonido (Sfx + SfxDB): todos se sintetizan, suenan distinto, hay
## uno por cada naturaleza de ataque y los archivos de assets/sfx mandan.


func prueba_todas_las_recetas_dan_sonido() -> void:
	for id: String in SfxDB.ids():
		var wav := Sfx.synth(SfxDB.SOUNDS[id])
		var n := wav.data.size() / 2
		ok(n > 0, "%s tiene muestras" % id)
		ok(float(n) / Sfx.RATE <= 1.5, "%s es corto (≤ 1,5 s)" % id)
		var peak := 0
		for i in range(0, n, 3):
			peak = maxi(peak, absi(wav.data.decode_s16(i * 2)))
		ok(peak > 1500, "%s se oye (pico %d)" % [id, peak])


func prueba_cada_golpe_suena_segun_lo_que_es() -> void:
	for id: String in SfxDB.HITS:
		ok(Sfx.stream_of(id) != null, "hay sonido para «%s»" % id)
	igual(SfxDB.hit_for("arma_disparo", "", ""), "disparo", "la pistola suena a disparo")
	igual(SfxDB.hit_for("esc_obus", "", "mechanical"), "explosion", "el obús es explosivo")
	igual(SfxDB.hit_for("esc_tiro_certero", "", "mechanical"), "disparo", "un tiro, a disparo")
	igual(SfxDB.hit_for("esc_rayo_ocular", "", "mechanical"), "laser", "el rayo del ojo, a láser")
	igual(SfxDB.hit_for("", "Zarpazo", "biological"), "corte", "un zarpazo corta")
	igual(SfxDB.hit_for("", "Cañón rotativo", "mechanical"), "canonazo", "un cañón retumba")
	igual(SfxDB.hit_for("", "Mordisco", "biological"), "mordisco", "un mordisco cruje")
	igual(SfxDB.hit_for("", "Puñetazo", ""), "golpe", "un puñetazo es un golpe")
	igual(SfxDB.hit_for("psi_disonancia", "", "psychic"), "mental", "lo psíquico sin palabra clave, por naturaleza")
	igual(SfxDB.hit_for("", "Algo raro", "mystic"), "arcano", "y lo místico, a campanas")
	for id in ["movil_abrir", "movil_mensaje", "movil_enviar", "movil_mover", "movil_aceptar", "movil_atras"]:
		ok(Sfx.stream_of(id) != null, "el móvil tiene «%s»" % id)


func prueba_play_y_hueco_entre_repeticiones() -> void:
	Sfx._last.erase("ui_aceptar")
	ok(Sfx.play("ui_aceptar"), "suena")
	ok(not Sfx.play("ui_aceptar"), "el mismo en el mismo instante no se dobla")
	ok(Sfx.stream_of("no_existe") == null, "uno que no existe no da sonido")
	igual(Sfx._players[0].bus, Ajustes.BUS_EFECTOS, "va por el bus de efectos")


func prueba_archivos_con_variantes() -> void:
	var golpe := Sfx.file_of("golpe")
	ok(golpe is AudioStreamRandomizer, "el golpe físico tiene variantes que se alternan")
	if golpe is AudioStreamRandomizer:
		ok((golpe as AudioStreamRandomizer).streams_count >= 2, "al menos dos")
	ok(Sfx.file_of("ui_atras") is AudioStream and not Sfx.file_of("ui_atras") is AudioStreamRandomizer,
			"uno sin variantes es el archivo tal cual")
	ok(Sfx.file_of("victoria") == null, "la fanfarria sigue sintetizada")
	ok(Sfx.stream_of("victoria") is AudioStreamWAV, "y suena la síntesis")
