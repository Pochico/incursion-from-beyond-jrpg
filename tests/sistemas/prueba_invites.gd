extends Prueba
## Invitaciones a planes: contestar y plantar.

const PLAN := "lago_yuna"   # día 4, de día, lo propone Yuna por mensaje


func _al_dia(dia: int, franja: int) -> void:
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
	_al_dia(4, GameState.TIME_SLOTS.size() - 1)   # de noche: el plan ya pasó
	var antes := Social.value("yuna", "ren", "confianza")
	var quienes := Invites.check_missed()
	ok("yuna" in quienes, "Yuna escribe por el plantón")
	ok(Social.value("yuna", "ren", "confianza") < antes, "baja la confianza")
	igual(Invites.reproach_for("yuna"), PLAN, "queda el reproche pendiente")
	igual(Invites.check_missed().size(), 0, "el mismo plantón no se cuenta dos veces")


func prueba_decir_que_no_no_es_plantar() -> void:
	Invites.answer(PLAN, "no")
	_al_dia(4, GameState.TIME_SLOTS.size() - 1)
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
