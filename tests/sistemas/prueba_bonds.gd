extends Prueba
## Relaciones entre los demás cada noche (Bonds).


func _noche() -> Array[Dictionary]:
	GameState.advance_days(1)
	return Bonds.morning()


func prueba_una_vez_por_dia() -> void:
	_noche()
	igual(Bonds.morning().size(), 0, "la segunda vez el mismo día no hace nada")


func prueba_rumbos_fijos() -> void:
	var t := Bonds.trends()
	igual(t.size(), 9, "un rumbo por cada par de los cinco, menos la pareja de inicio")
	ok(not t.has("kenji|yuna"), "Kenji y Yuna no tienen rumbo (cuenta como 0)")
	_noche()
	igual(Bonds.trends(), t, "el rumbo no cambia de una noche a otra")


func prueba_yuna_pillada_por_ren_acaba_dejando_a_kenji() -> void:
	Social.change("yuna", "ren", {"afecto": 30.0, "atraccion": 75.0})
	var celos := false
	for i in 20:
		for n in _noche():
			celos = celos or n.kind == "jealous"
		if Romance.partner_of("yuna") != "kenji":
			break
	ok(Romance.partner_of("yuna") != "kenji", "Yuna deja a Kenji")
	ok(Story.flag("dejado_por_ren_kenji"), "y es por Ren")


func prueba_sin_ren_de_por_medio_siguen() -> void:
	for i in 10:
		_noche()
	igual(Romance.partner_of("kenji"), "yuna", "Kenji y Yuna siguen juntos si nadie se mete")
