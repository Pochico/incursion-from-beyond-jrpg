extends Prueba
## Combate: que una pelea llegue a su fin sin romperse.


func _pelea(b: Battle) -> int:
	var rondas := 0
	while not b.is_over() and rondas < 60:
		rondas += 1
		for who in b.alive_party():
			if b.is_over():
				break
			b.start_turn(who)
			var objetivo: String = b.alive_foes()[0] if not b.alive_foes().is_empty() else ""
			if objetivo != "":
				b.attack(who, objetivo)
		for foe in b.alive_foes():
			if b.is_over():
				break
			b.enemy_turn(foe)
		b.end_round()
	return rondas


func prueba_contra_una_criatura_debil() -> void:
	var b := Battle.new("ren", "turbina", ["kenji", "yuna"], [], 1)
	var rondas := _pelea(b)
	ok(b.is_over(), "la pelea termina (%d rondas)" % rondas)
	ok(b.player_won(), "el grupo gana a una turbina de nivel 1")
	ok(b.xp_reward() > 0, "da experiencia")


func prueba_tres_rivales() -> void:
	var b := Battle.new("ren", ["turbina", "torreta", "turbina"], ["kenji", "yuna", "rika"], [], 1)
	igual(b.alive_foes().size(), 3, "tres rivales en pie")
	_pelea(b)
	ok(b.is_over(), "la pelea contra tres termina")


func prueba_vitales_persisten() -> void:
	var b := Battle.new("ren", "turbina", ["kenji"], [], 1)
	_pelea(b)
	var v := b.party_vitals()
	var b2 := Battle.new("ren", "turbina", ["kenji"], [], 1)
	b2.set_party_vitals(v)
	igual(b2.party_vitals(), v, "los PV y PM pasan de un combate al siguiente")
