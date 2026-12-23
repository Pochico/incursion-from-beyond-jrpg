extends Prueba
## Invitaciones a planes: contestar y plantar.

const PLAN := "dia11_lago"   # día 11, de día, lo propone Yuna por mensaje


func _al_dia(dia: int, franja: int) -> void:
	Acquaintance.befriend("yuna")   # Ren la conoce el día 8
	GameState.advance_days(dia - GameState.day_number())
	GameState.time_slot = franja


func prueba_decir_que_si() -> void:
	var antes := Social.value("yuna", "ren", "afecto")
	Invites.answer(PLAN, "si")
	ok(Invites.said_yes(PLAN), "queda apuntado que dijo que sí")
	ok(Invites.answered(PLAN), "queda contestado")
	ok(Social.value("yuna", "ren", "afecto") > antes, "a Yuna le gusta que digas que sí")


func prueba_plantar_tiene_reproche() -> void:
	Invites.answer(PLAN, "si")
	_al_dia(11, GameState.TIME_SLOTS.size() - 1)   # de noche: el plan ya pasó
	var antes := Social.value("yuna", "ren", "confianza")
	var quienes := Invites.check_missed()
	ok("yuna" in quienes, "Yuna escribe por el plantón")
	ok(Social.value("yuna", "ren", "confianza") < antes, "baja la confianza")
	igual(Invites.reproach_for("yuna"), PLAN, "queda el reproche pendiente")
	igual(Invites.check_missed().size(), 0, "el mismo plantón no se cuenta dos veces")


func prueba_decir_que_no_no_es_plantar() -> void:
	Invites.answer(PLAN, "no")
	_al_dia(11, GameState.TIME_SLOTS.size() - 1)
	igual(Invites.check_missed().size(), 0, "si dijiste que no, no hay plantón")


func prueba_los_plantones_se_acumulan() -> void:
	# Tres plantones seguidos a Yuna: cada uno quita más confianza que el anterior.
	var perdidas: Array[float] = []
	for i in 3:
		var antes := Social.value("yuna", "ren", "confianza")
		Social.change("yuna", "ren", Invites.MISSED_COST, Invites.missed_factor("yuna"), "plan_plantado")
		GameState.record("plan_plantado", "ren", "yuna", {"plan": "prueba_%d" % i})
		perdidas.append(antes - Social.value("yuna", "ren", "confianza"))
	ok(perdidas[1] > perdidas[0] and perdidas[2] > perdidas[1], "cada plantón quita más confianza (%s)" % str(perdidas))
	igual(Story.stood_up("yuna"), 3, "Story.stood_up cuenta los plantones")
	igual(Invites.missed_factor("kenji"), 1.0, "a quien no has plantado, el primero cuenta normal")
	for i in 10:
		GameState.record("plan_plantado", "ren", "yuna", {})
	igual(Invites.missed_factor("yuna"), Invites.MISSED_MAX, "con muchos plantones, el máximo")


func prueba_segundo_momento_tras_el_primero() -> void:
	# yuna_bar (after_plan dia11_lago): solo si se hizo el del lago, y desde el día siguiente.
	Acquaintance.befriend("yuna")
	_al_dia(12, 0)
	ok(not ChapterDB.plan_available("yuna_bar"), "sin el primer momento no sale el segundo")
	GameState.set_flag(ChapterDB.PLAN_DONE + "dia11_lago")
	GameState.set_flag(ChapterDB.PLAN_DAY + "dia11_lago", 12)
	ok(not ChapterDB.plan_available("yuna_bar"), "el mismo día del primero, todavía no")
	GameState.set_flag(ChapterDB.PLAN_DAY + "dia11_lago", 11)
	ok(ChapterDB.plan_available("yuna_bar"), "al día siguiente, sí")
	_al_dia(13, 0)
	ok(not ChapterDB.plan_available("dia13_haruto"), "Haruto el sábado, solo tras el bar")
	GameState.set_flag(ChapterDB.PLAN_DONE + "yuna_bar")
	GameState.set_flag(ChapterDB.PLAN_DAY + "yuna_bar", 12)
	ok(ChapterDB.plan_available("dia13_haruto"), "tras el bar, sale lo de Haruto")
	for id in ["shiori_fotos_abuelo", "yuna_bar", "kenji_pipas", "rika_bubbletea", "akane_turno"]:
		ok(Story.has_cue(ChapterDB.plan(id).scenes[0].cue), "%s: existe su escena" % id)
