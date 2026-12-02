extends Prueba
## Parejas y rupturas.


func prueba_kenji_y_yuna_empiezan_juntos() -> void:
	igual(Romance.partner_of("kenji"), "yuna", "Kenji sale con Yuna")
	igual(Romance.partner_of("yuna"), "kenji", "y Yuna con Kenji")


func prueba_salir_con_ren_y_dejarlo() -> void:
	Romance.become_partner("rika")
	igual(Romance.ren_partner(), "rika", "Ren sale con Rika")
	ok(Story.flag("pareja_rika"), "indicador de pareja")
	var antes := Social.value("rika", "ren", "afecto")
	Story.break_up_with("rika")
	igual(Romance.ren_partner(), "", "ya no tiene pareja")
	ok(Story.flag("ex_rika"), "Rika queda como ex")
	ok(Social.value("rika", "ren", "afecto") < antes, "le sienta mal")


func prueba_ruptura_ajena_sin_culpa_de_ren() -> void:
	var antes := Social.value("kenji", "ren", "afecto")
	Romance.break_up("yuna", "kenji", "desgaste")
	igual(Romance.partner_of("kenji"), "", "lo han dejado")
	ok(Story.flag("kenji_yuna_rotos"), "indicador de que lo han dejado")
	igual(Social.value("kenji", "ren", "afecto"), antes, "Ren no tiene la culpa: no cambia lo que Kenji siente por él")
	ok(not Story.flag("dejado_por_ren_kenji"), "no es por Ren")
