extends Node
## Lanzador de las pruebas sin ventana. Cada archivo tests/sistemas/prueba_*.gd
## extiende Prueba; se ejecutan sus métodos `prueba_*` y se cuenta lo que falla.
## Las partidas del jugador no se tocan: se guarda en una ranura de pruebas (TEST_SLOT) que se borra al acabar.
##   godot --headless --path . res://tests/ejecutar.tscn [-- filtro]
## o tests/ejecutar.sh (además falla si Godot escribe algún «SCRIPT ERROR»).

const DIR := "res://tests/sistemas/"
## Ranura de las pruebas (fuera de las del jugador, 1..GameState.SLOTS).
const TEST_SLOT := 99


func _ready() -> void:
	# Después del primer fotograma: con la raíz ya montada se pueden añadir escenas.
	_ejecutar.call_deferred()


func _ejecutar() -> void:
	var filtro := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		filtro = args[0]
	GameState.save_slot = TEST_SLOT
	Bitacora.on = false   # el registro legible es para jugar desde el editor
	Tutorial.on = false   # las fichas de ayuda esperan a que alguien las cierre
	TranslationServer.set_locale(Idioma.ORIGINAL)   # en español, sea cual sea el del sistema
	var total := 0
	var fallidas := 0
	for archivo in ResourceLoader.list_directory(DIR):
		if not (archivo.begins_with("prueba_") and archivo.ends_with(".gd")):
			continue
		var guion: Script = load(DIR + archivo)
		for metodo in guion.get_script_method_list():
			var nombre: String = metodo.name
			if not nombre.begins_with("prueba_") or (filtro != "" and not (archivo + nombre).contains(filtro)):
				continue
			var p: Prueba = guion.new()
			p.preparar()
			await p.call(nombre)
			total += 1
			if p.fallos.is_empty():
				print("  ok      %s · %s" % [archivo.get_basename(), nombre])
			else:
				fallidas += 1
				print("  FALLA   %s · %s" % [archivo.get_basename(), nombre])
				for f in p.fallos:
					print("            - " + f)
	GameState.delete_slot(TEST_SLOT)
	print("pruebas: %d · fallan: %d" % [total, fallidas])
	get_tree().quit(1 if fallidas > 0 else 0)
