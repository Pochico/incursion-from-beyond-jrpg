class_name DialogueEdit
extends RefCounted
## Edición de textos sobre la marcha, solo en pruebas: desde el editor de Godot o en
## una exportación con la característica «pruebas» (la APK y la web de la rama
## pruebas-movil). Nunca en una versión final.
##
## Se edita el texto de UNA línea de un .dialogue (lo que dice alguien, una opción
## o un mensaje del móvil) o de una ficha de ayuda (TutorialDB). Del .dialogue se
## conserva todo lo demás: sangría, «- » de las opciones, «% » de las variantes,
## «Nombre: », etiquetas [#…], condiciones [if …] y saltos «=> …»
## (`split_line`). La línea se encuentra por el id de Dialogue Manager, que es su
## número de línea en el archivo.
##
## Dónde se guarda:
##   - desde el editor de Godot: en el archivo del proyecto (luego se sube con git);
##   - en la APK o la web: un commit en main por la API de GitHub, como el editor
##     web de diálogos (mismo repositorio, «[contexto-ok]» en el mensaje). El token
##     se pide la primera vez y se guarda en el dispositivo (TOKEN_FILE).
## En los dos casos el diálogo se recarga en el momento (Story.replace_resource).
##
## Ítems (lo que enseña TextEditPopup): {kind: "dialogue", path, line, raw, pre,
## text, post} o {kind: "tutorial", card, key, text}; con `label` para la lista.

const REPO := {"owner": "Pochico", "repo": "incursion-from-beyond-jrpg", "branch": "main"}
const TOKEN_FILE := "user://edicion.cfg"
const TUTORIAL_FILE := "res://src/data/tablas/tutorial_db.gd"
const API := "https://api.github.com/repos/%s/%s/contents/%s"

## Texto vigente de cada archivo tocado en esta sesión (ruta res:// → texto).
static var _texts := {}

static var _suffix: RegEx
static var _speaker: RegEx


static func enabled() -> bool:
	return OS.has_feature("editor") or OS.has_feature("pruebas")


## ¿Se guarda en el archivo del proyecto (true) o en GitHub (false)?
static func local() -> bool:
	return OS.has_feature("editor")


# --- Líneas de .dialogue ---------------------------------------------------------------

## Parte una línea en {pre, text, post}: solo `text` se edita. {} si no hay texto.
static func split_line(raw: String) -> Dictionary:
	if _suffix == null:
		_suffix = RegEx.create_from_string("\\s*(\\[(?:#|if |ID:)[^\\]]*\\]|=><?\\s*[^\\s\\[\\]]+)\\s*$")
		_speaker = RegEx.create_from_string("^((?:\\{\\{[^}]*\\}\\}|[^:\\\\{}\\[\\]\"=<>%])+?): ")
	var body := raw.strip_edges(true, false)
	var pre := raw.substr(0, raw.length() - body.length())
	var response := body.begins_with("- ")
	if response:
		pre += "- "
		body = body.substr(2)
	elif body.begins_with("% "):
		pre += "% "
		body = body.substr(2)
	var post := ""
	body = body.strip_edges(false, true)
	while true:
		var m := _suffix.search(body)
		if m == null:
			break
		post = m.get_string() + post
		body = body.substr(0, m.get_start())
	if not response:
		var s := _speaker.search(body)
		if s != null:
			pre += s.get_string()
			body = body.substr(s.get_end())
	if body.strip_edges() == "":
		return {}
	return {"pre": pre, "text": body, "post": post}


## La línea `id` (Dialogue Manager) del recurso, lista para editar; {} si no se puede.
static func locate(resource: Resource, id: String) -> Dictionary:
	# A veces el id es «uid@línea» (variantes, saltos a otro archivo): manda ese archivo.
	id = id.get_slice("|", 0)
	if "@" in id:
		var uid := "uid://" + id.get_slice("@", 0)
		if ResourceLoader.exists(uid):
			resource = load(uid)
		id = id.get_slice("@", id.count("@"))
	if resource == null or not id.is_valid_int():
		return {}
	var path := resource.resource_path
	if not path.ends_with(".dialogue"):
		return {}
	var lines := _text(path).split("\n")
	var n := int(id)
	if n < 0 or n >= lines.size():
		return {}
	var parts := split_line(lines[n])
	if parts.is_empty():
		return {}
	if _narration(parts.pre):
		parts.text = (parts.text as String).replace("\\: ", ": ")
	parts.merge({"kind": "dialogue", "path": path, "line": n, "raw": lines[n], "label": parts.text})
	return parts


## Narración: sin «Nombre: » ni «- » (ahí «: » se escribe «\: »).
static func _narration(pre: String) -> bool:
	return not pre.ends_with(": ") and not pre.ends_with("- ")


## Lo editable de una ficha de ayuda: el título y cada línea.
static func tutorial_items(card_id: String) -> Array:
	var c := TutorialDB.card(card_id)
	if c.is_empty():
		return []
	var out := [{"kind": "tutorial", "card": card_id, "key": "title", "text": c.title, "label": c.title}]
	for i in (c.lines as Array).size():
		out.append({"kind": "tutorial", "card": card_id, "key": str(i), "text": c.lines[i], "label": c.lines[i]})
	return out


static func _text(path: String) -> String:
	if not _texts.has(path):
		_texts[path] = FileAccess.get_file_as_string(path)
	return _texts[path]


# --- Guardar ---------------------------------------------------------------------------

## Guarda el texto nuevo. Devuelve "" si ha ido bien o el motivo del fallo.
static func save(item: Dictionary, new_text: String) -> String:
	new_text = new_text.replace("\n", " ").strip_edges()
	if new_text == "":
		return Idioma.t("El texto no puede quedar vacío.")
	if new_text == item.text:
		return ""
	if item.kind == "tutorial":
		return await _save_tutorial(item, new_text)
	return await _save_dialogue(item, new_text)


static func _save_dialogue(item: Dictionary, new_text: String) -> String:
	# En la narración (sin «Nombre: »), «: » se escribe «\: » o se toma por alguien hablando.
	var shown := new_text
	if _narration(item.pre):
		new_text = new_text.replace("\\: ", ": ").replace(": ", "\\: ")
	var new_raw: String = item.pre + new_text + item.post
	var lines := _text(item.path).split("\n")
	if int(item.line) >= lines.size() or lines[item.line] != item.raw:
		return Idioma.t("La línea ha cambiado desde que se abrió. Vuelve a abrirla.")
	lines[item.line] = new_raw
	var full := "\n".join(lines)
	var result: DMCompilerResult = DMCompiler.compile_string(full, item.path)
	if not result.errors.is_empty():
		return Idioma.f("Así se rompe el diálogo (línea %d). No se ha guardado.", result.errors[0].line_number + 1)
	var err := await _write(item.path, item.raw, new_raw, full)
	if err != "":
		return err
	_texts[item.path] = full
	var res := DialogueResource.new()
	res.using_states = result.using_states
	res.cues = result.cues
	res.first_cue = result.first_cue
	res.character_names = result.character_names
	res.lines = result.lines
	res.take_over_path(item.path)
	Story.replace_resource(item.path.get_file().get_basename(), res)
	item.raw = new_raw
	item.text = shown
	item.label = shown
	Bitacora.nota("Edición", "%s, línea %d: «%s»." % [item.path.get_file(), int(item.line) + 1, shown])
	return ""


static func _save_tutorial(item: Dictionary, new_text: String) -> String:
	var full := _text(TUTORIAL_FILE)
	var old_lit := _literal(item.text)
	if full.count(old_lit) != 1:
		return Idioma.t("No encuentro ese texto en las fichas (o está repetido).")
	var new_lit := _literal(new_text)
	var err := await _write(TUTORIAL_FILE, old_lit, new_lit, full.replace(old_lit, new_lit), true)
	if err != "":
		return err
	_texts[TUTORIAL_FILE] = full.replace(old_lit, new_lit)
	TutorialDB.edits["%s/%s" % [item.card, item.key]] = new_text
	item.text = new_text
	item.label = new_text
	return ""


static func _literal(text: String) -> String:
	return "\"" + text.replace("\\", "\\\\").replace("\"", "\\\"") + "\""


## Escribe el archivo: en el proyecto o en GitHub. En GitHub se cambia el trozo
## `old` por `new` sobre lo que haya allí ahora (puede tener cambios de otros).
static func _write(path: String, old: String, new: String, full: String, inline := false) -> String:
	if local():
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return Idioma.t("No se puede escribir el archivo.")
		f.store_string(full)
		f.close()
		return ""
	return await _github_replace(path.trim_prefix("res://"), old, new, inline)


# --- GitHub ----------------------------------------------------------------------------

static func token() -> String:
	var cfg := ConfigFile.new()
	cfg.load(TOKEN_FILE)
	return String(cfg.get_value("github", "token", ""))


static func set_token(value: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(TOKEN_FILE)
	cfg.set_value("github", "token", value.strip_edges())
	cfg.save(TOKEN_FILE)


static func _github_replace(repo_path: String, old: String, new: String, inline: bool) -> String:
	if token() == "":
		return Idioma.t("Falta el token de GitHub.")
	var url := API % [REPO.owner, REPO.repo, repo_path]
	var got := await _request(url + "?ref=" + REPO.branch, HTTPClient.METHOD_GET, "")
	if got.code != 200:
		return Idioma.f("GitHub no deja leer el archivo (%d).", got.code)
	var data: Dictionary = got.json
	var remote := Marshalls.base64_to_utf8(String(data.get("content", "")).replace("\n", ""))
	var updated := ""
	if inline:
		if remote.count(old) != 1:
			return Idioma.t("En GitHub ese texto ya no está igual. No se ha guardado.")
		updated = remote.replace(old, new)
	else:
		var lines := remote.split("\n")
		var at := lines.find(old)
		if at < 0 or lines.count(old) > 1:
			return Idioma.t("En GitHub esa línea ya no está igual. No se ha guardado.")
		lines[at] = new
		updated = "\n".join(lines)
	var body := JSON.stringify({
		"message": "Textos: %s (desde el juego) [contexto-ok]" % repo_path.get_file(),
		"content": Marshalls.utf8_to_base64(updated),
		"sha": data.get("sha", ""),
		"branch": REPO.branch,
	})
	var put := await _request(url, HTTPClient.METHOD_PUT, body)
	if put.code != 200 and put.code != 201:
		return Idioma.f("GitHub no ha aceptado el cambio (%d).", put.code)
	return ""


static func _request(url: String, method: int, body: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.process_mode = Node.PROCESS_MODE_ALWAYS   # el juego está en pausa mientras se edita
	http.timeout = 20.0
	(Engine.get_main_loop() as SceneTree).root.add_child(http)
	var headers := ["Authorization: Bearer " + token(), "Accept: application/vnd.github+json",
		"User-Agent: incursion-juego", "Content-Type: application/json"]
	if http.request(url, headers, method, body) != OK:
		http.queue_free()
		return {"code": 0, "json": {}}
	var r: Array = await http.request_completed
	http.queue_free()
	var parsed: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return {"code": int(r[1]), "json": parsed if parsed is Dictionary else {}}
