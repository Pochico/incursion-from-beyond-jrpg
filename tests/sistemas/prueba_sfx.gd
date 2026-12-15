extends Prueba
## Efectos de sonido (Sfx + SfxDB): todos se sintetizan, suenan distinto y hay
## uno por cada naturaleza de ataque.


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


func prueba_un_sonido_por_naturaleza_y_distintos() -> void:
	var seen := {}
	for kind: String in AttackFx.KINDS:
		var id := "ataque_" + kind
		ok(SfxDB.has(id), "hay sonido para %s" % kind)
		var wav := Sfx.stream_of(id) as AudioStreamWAV
		ok(wav != null and not seen.has(wav.data), "%s no suena igual que otro" % id)
		if wav:
			seen[wav.data] = true
	for id in ["explosion", "curacion", "combate_inicio", "puerta_abrir", "movil_mensaje", "subir_nivel"]:
		ok(SfxDB.has(id), "hay sonido «%s»" % id)


func prueba_play_y_hueco_entre_repeticiones() -> void:
	Sfx._last.erase("ui_aceptar")
	ok(Sfx.play("ui_aceptar"), "suena")
	ok(not Sfx.play("ui_aceptar"), "el mismo en el mismo instante no se dobla")
	ok(Sfx.stream_of("no_existe") == null, "uno que no existe no da sonido")
	igual(Sfx._players[0].bus, Ajustes.BUS_EFECTOS, "va por el bus de efectos")
