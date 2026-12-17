extends Prueba
## El paso del tiempo (DayCycle), sin interfaz.


func prueba_un_dia_entero() -> void:
	var dia := GameState.day_number()
	for i in GameState.TIME_SLOTS.size() - 1:
		var paso := DayCycle.pass_slot()
		ok(not paso.new_day, "durante el día no cambia de día")
	igual(GameState.slot_id(), "noche", "tras tres actividades es de noche")
	var desp := DayCycle.wake_up()
	igual(GameState.day_number(), dia + 1, "al dormir empieza el día siguiente")
	igual(GameState.slot_id(), "manana", "y por la mañana")
	ok(desp.has("repaired_by") and desp.has("morning") and desp.has("forced_rift"), "devuelve lo que la pantalla anima")
	var noticias := DayCycle.morning_news()
	igual(noticias.dumped_by, "", "sin pareja, nadie deja a Ren")


func prueba_plantones_al_pasar_la_franja() -> void:
	Acquaintance.befriend("yuna")   # Ren la conoce el día 8
	GameState.advance_days(11 - GameState.day_number())   # día 11: comer en Westlake con Yuna
	Invites.answer("dia11_lago", "si")
	GameState.time_slot = 1   # de día
	var paso := DayCycle.pass_slot()   # a la tarde: el plan ha pasado sin ir
	ok("yuna" in paso.senders, "Yuna escribe por el plantón")


func prueba_la_pareja_deja_a_ren_si_la_ignora() -> void:
	Romance.become_partner("rika")
	var dejo := ""
	for i in 6:
		DayCycle.wake_up()
		var n := DayCycle.morning_news()
		if n.dumped_by != "":
			dejo = n.dumped_by
			break
	igual(dejo, "rika", "sin verla ni escribirle, Rika acaba dejando a Ren")
