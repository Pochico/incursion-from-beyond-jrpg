extends SceneTree
## Saca las frases traducibles de todos los .dialogue (líneas y respuestas) con
## el compilador de Dialogue Manager, para que la clave sea exactamente la que
## busca en tiempo de juego (`tr(texto, "dialogue")`). Lo usa traducir.py.
## Uso: godot --headless --path . --script tools/traduccion/extraer_dialogos.gd -- salida.json

const DIR := "res://src/dialogue/"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://dialogos.json"
	var entries: Array = []
	var seen := {}
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f: String) -> bool: return f.ends_with(".dialogue"))
	files.sort()
	for f: String in files:
		var path := DIR + f
		var lines: Dictionary = DMCompiler.compile_string(FileAccess.get_file_as_string(path), path).lines
		var keys := lines.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return a.to_int() < b.to_int())
		for k: String in keys:
			var line: Dictionary = lines[k]
			if not line.type in [DMConstants.TYPE_DIALOGUE, DMConstants.TYPE_RESPONSE]:
				continue
			var text: String = line.get(&"translation_key", line.text)
			if text.strip_edges() == "" or seen.has(text):
				continue
			seen[text] = true
			entries.append({
				"texto": text,
				"archivo": f,
				"quien": "(respuesta de Ren)" if line.type == DMConstants.TYPE_RESPONSE else str(line.get(&"character", "")),
			})
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(entries, "\t"))
	file.close()
	print("extraer_dialogos: %d frases" % entries.size())
	quit()
