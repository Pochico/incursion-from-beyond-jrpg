extends Prueba
## Equipo en las mazmorras (Team) y ranuras de guardado.


func prueba_criaturas_candidatas_sin_repetir() -> void:
	GameState.captured = [{"id": "imp", "day": 1}, {"id": "imp", "day": 2}, {"id": "oni", "day": 3}]
	igual(Team.creature_candidates(), ["imp", "oni"], "una de cada especie")


func prueba_mas_nivel_mas_ganas() -> void:
	var antes := Team.enter_chance("oni")
	GameState.grant_xp([CharacterDB.PROTAGONIST], ProgressionDB.xp_total(6))
	ok(Team.enter_chance("oni") > antes, "con más nivel, la criatura acepta más")
	ok(Team.fight_chance("oni") > 0.0 and Team.fight_chance("oni") <= 1.0, "probabilidad válida")


func prueba_mas_confianza_mas_ganas() -> void:
	var antes := Team.fight_chance("kenji")
	Social.change("kenji", CharacterDB.PROTAGONIST, {"confianza": 60.0})
	ok(Team.fight_chance("kenji") > antes, "con más confianza, la persona pelea más")
	ok(Team.enter_chance("kenji") > 0.0, "probabilidad válida")


func prueba_tiradas_reparten() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r := Team.roll_enter(["kenji", "imp", "oni"], rng)
	igual(r.ok.size() + r.no.size(), 3, "cada uno entra o no")
	igual(Team.default_active(["a", "b", "c", "d", "e"]).size(), TeamDB.MAX_FIGHTERS - 1, "luchan Ren y tres")


func prueba_ranuras() -> void:
	var slot := GameState.save_slot
	GameState.money = 4321
	GameState.save_game()
	ok(GameState.has_save(slot), "guarda en la ranura en uso")
	igual(int(GameState.slot_summary(slot).money), 4321, "el resumen lee la ranura")
	GameState.new_game()
	ok(GameState.load_game(slot), "carga la ranura")
	igual(GameState.money, 4321, "con lo guardado")
	# Las pruebas guardan en la 99, fuera de las ranuras del título: no se puede
	# contar con que haya otra partida (en la nube no hay ninguna).
	var ultima := GameState.latest_slot()
	ok(ultima == 0 or (ultima <= GameState.SLOTS and GameState.has_save(ultima)), "la más reciente es una ranura con partida (o ninguna)")
