extends Prueba
## Lo que se sabe de las criaturas (Bestiary) y su ficha en el móvil.


func prueba_sin_derrotar_no_sale() -> void:
	ok(not Bestiary.is_listed("imp"), "sin derrotarla no sale")
	Bestiary.scan("imp")
	ok(not Bestiary.is_listed("imp"), "escanearla no basta para que salga")
	igual(Bestiary.unknown("imp").size(), Bestiary.pieces("imp").size() - 1, "pero lo escaneado se guarda")


func prueba_derrotar_descubre_una_habilidad() -> void:
	var piece := Bestiary.on_defeated("imp")
	ok(Bestiary.is_listed("imp"), "derrotada sale en la app")
	ok(piece.begins_with("skill:"), "la primera victoria descubre una habilidad (sale %s)" % piece)
	igual(Bestiary.on_defeated("imp"), "", "la segunda victoria no descubre nada más")


func prueba_escaner_una_pieza_cada_vez() -> void:
	var total := Bestiary.pieces("oni").size()
	var seen := {}
	for i in total:
		var p := Bestiary.scan("oni")
		ok(p != "" and not seen.has(p), "cada escaneo descubre una pieza nueva")
		seen[p] = true
	igual(Bestiary.scan("oni"), "", "cuando se sabe todo, no descubre nada")
	igual(Bestiary.unknown("oni").size(), 0, "no queda nada por saber")


func prueba_capturada_se_sabe_todo() -> void:
	Capture.add("querubin")
	ok(Bestiary.is_listed("querubin"), "capturada sale aunque no conste como derrotada")
	igual(Bestiary.unknown("querubin").size(), 0, "capturada: todo a la vista")


func prueba_se_guarda_y_se_carga() -> void:
	Bestiary.on_defeated("imp")
	Bestiary.scan("imp")
	var antes: Dictionary = GameState.bestiary.duplicate(true)
	GameState.save_game()
	GameState.new_game()
	ok(GameState.bestiary.is_empty(), "partida nueva, bestiario vacío")
	GameState.load_game()
	igual(GameState.bestiary, antes, "el bestiario se guarda y se carga")


func prueba_ficha_de_criatura() -> void:
	Bestiary.on_defeated("imp")
	var panel := StatusPanel.new()
	arbol().root.add_child(panel)
	panel.open_card(Battle.new(CharacterDB.PROTAGONIST, "imp"), Battle.ENEMY)
	await arbol().process_frame
	ok(panel.visible, "la ficha se abre")
	ok(not panel._known("pv") or Bestiary.knows("imp", "pv"), "lo no descubierto no se ve")
	panel.queue_free()
