extends Prueba
## Agendas (Schedule, ScheduleDB): cada uno en un solo sitio por franja; planes,
## salidas y clase mandan sobre la rutina; los avisados a la grieta están en ella.


func _sitios_de(who: String) -> Array:
	var out := []
	for id: String in LocationDB.ALL:
		if who in LocationDB.cast(id):
			out.append(id)
	return out


func prueba_nadie_en_dos_sitios() -> void:
	GameState.set_phase("grieta")
	for d in 14:
		for s in GameState.TIME_SLOTS.size():
			GameState.time_slot = s
			for who: String in Schedule.people():
				var sitios := _sitios_de(who)
				ok(sitios.size() <= 1, "día %d, %s: %s está en %s" % [GameState.day_number(), GameState.slot_id(), who, sitios])
				if sitios.size() == 1:
					igual(sitios[0], Schedule.where(who), "%s sale donde dice su agenda" % who)
		GameState.advance_days(1)


func prueba_la_agenda_es_de_la_semana() -> void:
	var a := Schedule.week("shiori", 1)
	Schedule.reset()
	igual(Schedule.week("shiori", 1), a, "la misma semana, la misma agenda")
	igual(a.size(), 7, "siete días")
	ok(a[0].has("manana") and a[0].has("noche"), "con las cuatro franjas")


func prueba_en_clase_no_esta_en_el_mapa() -> void:
	GameState.advance_days(1)   # martes, día 2
	GameState.time_slot = 0
	igual(Schedule.why("kenji"), Schedule.CLASS, "el martes por la mañana Kenji está en clase")
	igual(Schedule.where("kenji"), "", "y no sale en ningún sitio")
	GameState.time_slot = 1
	igual(Schedule.where("rika"), "instituto", "después de clase, los de la clase de Ren en el instituto")


func prueba_un_plan_manda_sobre_la_rutina() -> void:
	var p := ChapterDB.plan("voley_colinas")
	var dia := int(p.day)
	var franja: String = p.slots[0]
	igual(Schedule.where("rika", dia, franja), p.target, "Rika está donde es el plan")
	igual(Schedule.why("rika", dia, franja), Schedule.PLAN, "por el plan")
	GameState.outings = [{"day": 20, "slot": "tarde", "activity": "voley", "place": "parque", "who": ["kaito", "emi"]}]
	igual(Schedule.where("emi", 20, "tarde"), "parque", "y una salida con otros, también")
	igual(Schedule.busy("emi", 20, "tarde"), Schedule.OUTING, "y está ocupada")


func prueba_avisar_a_la_grieta() -> void:
	GameState.set_phase("grieta")
	GameState.advance_days(20)   # sábado sin planes del guion
	GameState.time_slot = 2
	GameState.location_id = "plaza"
	GameState.outings = []
	GameState.set_flag(NpcLife.PLANNED_FLAG, GameState.day_number())
	for w: String in ChapterDB.EXPEDITION:
		Acquaintance.befriend(w)
	ok(RiftCall.can_call("kenji"), "desde la grieta se puede avisar a Kenji")
	RiftCall.call_member("kenji")
	igual(RiftCall.called(), ["kenji"], "Kenji viene")
	ok("kenji" in LocationDB.cast("plaza"), "y está en la grieta")
	igual(_sitios_de("kenji"), ["plaza"], "y en ningún otro sitio")
	GameState.outings = [{"day": GameState.day_number(), "slot": "tarde", "activity": "voley", "place": "parque", "who": ["rika", "hana"]}]
	RiftCall.call_member("rika")
	igual(RiftCall.busy_reason, Schedule.OUTING, "Rika está en una salida: no puede venir")
	igual(RiftCall.called(), ["kenji"], "y no cuenta como avisada")


func prueba_mama_no_esta_en_la_habitacion() -> void:
	GameState.advance_days(12)
	for s in GameState.TIME_SLOTS.size():
		GameState.time_slot = s
		ok(not "madre_ren" in LocationDB.cast("casa"), "Mamá no está dibujada en casa (%s)" % GameState.slot_id())
