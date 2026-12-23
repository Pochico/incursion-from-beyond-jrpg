extends Prueba
## «Atrás» en las conversaciones (ConversationView): vuelve a la línea anterior y
## deshace lo que cambió después (indicadores, relaciones, ánimo), con un diálogo
## de prueba compilado en memoria.

const TEXTO := """~ inicio
Kenji: Primera.
$> Story.add("prueba_atras", 1)
Kenji: Segunda.
- Eres un crack. [#impulsivo]
	Kenji: Vale.
- Paso de ti. [#decidido]
	Kenji: Pues vale.
Kenji: Fin.
=> END
"""

var _vista: ConversationView


func _fotos(n := 4) -> void:
	for i in n:
		await arbol().process_frame


## Espera a que la caja muestre `texto` (y termina de escribirlo).
func _hasta(texto: String) -> bool:
	for i in 600:
		if _vista._box.text == texto:
			_vista._finish_typing()
			await _fotos()
			return true
		await arbol().process_frame
	return false


func prueba_atras_deshace_lo_de_despues() -> void:
	var res: Resource = DialogueManager.create_resource_from_text(TEXTO)
	_vista = (load("res://src/screens/conversacion/conversation_view.tscn") as PackedScene).instantiate()
	_vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	arbol().root.add_child(_vista)
	await _fotos()
	GameState.scene_cast = ["kenji"]   # Kenji está delante: la opción le cuenta
	var antes := JSON.stringify(GameState.relations)
	var fin := {"hecho": false}
	_vista.finished.connect(func() -> void: fin.hecho = true)
	_vista.play({"resource": res, "cue": "inicio"}, "kenji")

	ok(await _hasta("Primera."), "sale la primera línea")
	ok(not _vista._can_back, "en la primera línea no hay a dónde volver")
	_vista._advance()
	ok(await _hasta("Segunda."), "sale la segunda")
	igual(Story.count("prueba_atras"), 1, "la mutación entre las dos se ha hecho")
	ok(_vista._can_back, "ya se puede volver")
	_vista._on_choice_pressed(1)   # «Paso de ti.»
	ok(await _hasta("Pues vale."), "sale la respuesta a la opción")
	ok(JSON.stringify(GameState.relations) != antes, "la opción cambia la relación")

	_vista._on_back()
	ok(await _hasta("Segunda."), "Atrás vuelve a la línea de las opciones")
	igual(Story.count("prueba_atras"), 1, "lo de antes de esa línea se queda")
	igual(JSON.stringify(GameState.relations), antes, "se deshace lo que cambió la opción")
	ok(_vista._state == ConversationView.State.CHOOSING, "vuelven a salir las opciones")

	_vista._on_back()
	ok(await _hasta("Primera."), "y otra vez a la primera")
	igual(Story.count("prueba_atras"), 0, "se deshace la mutación de después")

	_vista._advance()
	ok(await _hasta("Segunda."), "se puede seguir de nuevo")
	_vista._on_choice_pressed(0)
	ok(await _hasta("Vale."), "y elegir otra opción")
	_vista._advance()
	ok(await _hasta("Fin."), "hasta el final")
	_vista._advance()
	ok(await esperar(fin, 600), "la conversación termina")
	_vista.queue_free()
	GameState.scene_cast = []
	await _fotos(2)
