extends Prueba
## Edición de textos sobre la marcha (DialogueEdit): qué parte de la línea se toca,
## cómo se encuentra y cómo se guarda (en un .dialogue temporal, no en los de verdad).

const TMP := "user://prueba_edicion.dialogue"


func _parte(raw: String) -> Dictionary:
	return DialogueEdit.split_line(raw)


func prueba_solo_se_toca_el_texto() -> void:
	var d := _parte("\tKenji: Pues vale. [#cortante]")
	igual([d.pre, d.text, d.post], ["\tKenji: ", "Pues vale.", " [#cortante]"], "línea con nombre y etiqueta")
	d = _parte("- ¿Y hay algo? [#atrevido, #bromista] => quedar")
	igual([d.pre, d.text, d.post], ["- ", "¿Y hay algo?", " [#atrevido, #bromista] => quedar"], "opción con salto")
	d = _parte("\t\t% Rika: Ni de broma.")
	igual([d.pre, d.text], ["\t\t% Rika: ", "Ni de broma."], "variante de una línea")
	d = _parte("{{Story.speaker}}: ¿Qué pasa? [if Story.flag(\"x\")]")
	igual([d.pre, d.text, d.post], ["{{Story.speaker}}: ", "¿Qué pasa?", " [if Story.flag(\"x\")]"], "nombre de general.dialogue")
	d = _parte("Llueve\\: no para.")
	igual([d.pre, d.text], ["", "Llueve\\: no para."], "narración: el «\\:» no es un nombre")
	ok(_parte("\t=> END").is_empty(), "un salto no tiene texto")


func prueba_encuentra_la_linea_del_juego() -> void:
	var res: Resource = load("res://src/dialogue/kenji.dialogue")
	var src := FileAccess.get_file_as_string("res://src/dialogue/kenji.dialogue").split("\n")
	var found := 0
	for id: String in res.lines:
		var l: Dictionary = res.lines[id]
		if l.get("type", "") in ["dialogue", "response"] and found < 20:
			var it := DialogueEdit.locate(res, id)
			ok(not it.is_empty(), "línea %s editable" % id)
			if not it.is_empty():
				igual(it.raw, src[int(id)], "el id es la línea del archivo")
				ok((it.raw as String).contains(it.text) or (it.raw as String).contains((it.text as String).replace(": ", "\\: ")),
						"el texto sale de esa línea (%s)" % id)
			found += 1
	ok(found > 0, "hay líneas en kenji.dialogue")


func prueba_guarda_y_recarga() -> void:
	if not DialogueEdit.local():
		return
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("~ inicio\nKenji: Hola. [#franco]\n- Buenas. => END\nNada más\\: fin.\n=> END\n")
	f.close()
	var res := _compilado()
	var line := DialogueEdit.locate(res, "1")
	igual(line.text, "Hola.", "la línea de Kenji")
	igual(await DialogueEdit.save(line, "¿Qué pasa, socio?"), "", "se guarda")
	var saved := FileAccess.get_file_as_string(TMP).split("\n")
	igual(saved[1], "Kenji: ¿Qué pasa, socio? [#franco]", "con su nombre y su etiqueta")
	igual(Story.resource("prueba_edicion").lines["1"].text, "¿Qué pasa, socio?", "y se recarga en el momento")
	var narr := DialogueEdit.locate(Story.resource("prueba_edicion"), "3")
	igual(narr.text, "Nada más: fin.", "la narración se enseña sin «\\:»")
	igual(await DialogueEdit.save(narr, "Se acabó: ya."), "", "se guarda la narración")
	igual(FileAccess.get_file_as_string(TMP).split("\n")[3], "Se acabó\\: ya.", "y vuelve a llevar «\\:»")
	var opt := DialogueEdit.locate(Story.resource("prueba_edicion"), "2")
	ok((await DialogueEdit.save(opt, "")) != "", "vacío no se guarda")
	DirAccess.remove_absolute(TMP)


## Un .dialogue de user:// no se importa: se compila a mano con su ruta.
func _compilado() -> Resource:
	var res: Resource = DialogueManager.create_resource_from_text(FileAccess.get_file_as_string(TMP))
	res.take_over_path(TMP)
	return res


func prueba_fichas_de_ayuda() -> void:
	var items := DialogueEdit.tutorial_items("mundo")
	igual(items[0].text, TutorialDB.CARDS.mundo.title, "primero, el título")
	igual(items.size(), 1 + (TutorialDB.CARDS.mundo.lines as Array).size(), "y cada línea")
	TutorialDB.edits["mundo/title"] = "Otro título"
	igual(TutorialDB.card("mundo").title, "Otro título", "un cambio se ve en el momento")
	TutorialDB.edits.clear()
	igual(DialogueEdit._literal("Di \"hola\""), "\"Di \\\"hola\\\"\"", "comillas escapadas en el .gd")
