extends Prueba
## Mazmorras al aire libre: cielo, casillas sin techo, altura de los muros y
## decorados (DungeonMap, DecorKit, DungeonBuilder, DungeonExplorer).


func prueba_ida_y_vuelta_al_json() -> void:
	var m := DungeonMap.new()
	m.set_cell(Vector2i(0, 0))
	m.set_cell(Vector2i(1, 0))
	m.sky = {"id": "luna_roja", "fog": 0.02}
	m.set_open_sky(Vector2i(0, 0), true)
	m.set_edge_height(Vector2i(0, 0), DungeonMap.N, 1.23)
	m.add_decor({"model": "chimenea", "x": 12.5, "y": -30.0, "rot": 45.0})
	var m2 := DungeonMap.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	ok(m2.has_sky(), "el cielo se guarda")
	igual(str(m2.sky_settings().id), "luna_roja", "con su imagen")
	ok(m2.sky_settings().has("moon"), "y los valores por defecto de la luna")
	ok(m2.is_open_sky(Vector2i(0, 0)), "la casilla sin techo se guarda")
	ok(not m2.is_open_sky(Vector2i(1, 0)), "las demás siguen con techo")
	igual(m2.edge_height(Vector2i(0, 0), DungeonMap.N), 1.25, "la altura del muro, redondeada a 5 cm")
	igual(m2.decor.size(), 1, "el decorado se guarda")
	igual(float(m2.decor[0].scale), 1.0, "con la escala por defecto")
	igual(m2.decor_at(Vector2(12.4, -30.1)), 0, "se encuentra por su posición (fuera de las casillas)")
	ok(m2.erase_decor(0) and m2.decor.is_empty(), "y se borra")


func prueba_barandillas_ventanas_y_pasarelas() -> void:
	var m := DungeonMap.new()
	for x in 3:
		m.set_cell(Vector2i(x, 0))
	m.set_open_sky(Vector2i(0, 0), true)
	m.set_open_sky(Vector2i(1, 0), true)
	m.sky = {"id": "luna_roja", "ground_y": -20.0}
	m.set_edge_style(Vector2i(0, 0), DungeonMap.N, DungeonMap.STYLE_RAILING)
	m.set_edge_style(Vector2i(2, 0), DungeonMap.S, DungeonMap.STYLE_WINDOW)
	m.set_edge_height(Vector2i(1, 0), DungeonMap.E, 6.0)   # fachada sobre el paso a la casilla cubierta
	var m2 := DungeonMap.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	igual(m2.edge_style(Vector2i(0, 0), DungeonMap.N), DungeonMap.STYLE_RAILING, "la barandilla se guarda")
	igual(m2.edge_style(Vector2i(2, 0), DungeonMap.S), DungeonMap.STYLE_WINDOW, "la ventana se guarda")
	igual(float(m2.sky_settings().ground_y), -20.0, "y la altura del suelo lejano")
	ok(not m2.can_cross(Vector2i(0, 0), DungeonMap.N), "la barandilla no se cruza")
	var root := DungeonBuilder.build(m2)
	ok(root.get_node_or_null("Barandillas") != null, "se construyen las barandillas")
	ok(root.get_node_or_null("Cristales") != null, "y los cristales de las ventanas")
	root.free()
	m2.set_edge_style(Vector2i(0, 0), DungeonMap.N, "")
	igual(m2.edge_style(Vector2i(0, 0), DungeonMap.N), "", "se quita el estilo")


func prueba_todos_los_decorados_se_montan() -> void:
	for id: String in DecorDB.ORDER:
		ok(DecorDB.MODELS.has(id), "%s está en el catálogo" % id)
		var n := DecorKit.model(id)
		ok(n is MeshInstance3D and (n as MeshInstance3D).mesh.get_surface_count() > 0, "%s tiene malla" % id)
		n.free()
	for id: String in DecorDB.MODELS:
		ok(id in DecorDB.ORDER, "%s sale en el catálogo del editor" % id)
		for part: Dictionary in DecorDB.MODELS[id].get("parts", []):
			ok(DecorDB.COLORS.has(str(part.get("c", "hormigon"))), "%s: color %s definido" % [id, part.get("c")])
	var falta := DecorKit.model("no_existe")
	ok(falta.get_child_count() == 1, "un modelo que no existe sale como caja de aviso")
	falta.free()


func prueba_la_grieta_exterior() -> void:
	var m := DungeonMap.load_map("grieta_exterior")
	ok(m != null and m.has_sky(), "el mapa exterior tiene cielo")
	ok(DungeonExplorer.sky_texture(str(m.sky_settings().id)) != null, "su imagen de cielo existe")
	ok(str(m.sky_settings().id) in DungeonExplorer.sky_ids(), "y sale en la lista de cielos")
	ok(not m.decor.is_empty(), "tiene decorados")
	for d: Dictionary in m.decor:
		ok(DecorDB.MODELS.has(str(d.model)), "decorado conocido: %s" % d.model)
	var abiertas := 0
	for c: Vector2i in m.cells:
		if m.is_open_sky(c):
			abiertas += 1
	ok(abiertas > 0 and abiertas < m.cells.size(), "hay casillas al aire libre y cubiertas")
	ok(m.cells.has(m.start), "empieza en una casilla")
	var ex := DungeonExplorer.new()
	arbol().root.add_child(ex)
	ex.setup(m)
	ok(ex.environment.background_mode == Environment.BG_SKY, "el entorno usa el cielo")
	ok(ex.get_node_or_null("Luna") != null, "hay luz de luna")
	ok(ex.find_child("Decorados", true, false) != null, "el nivel monta los decorados")
	ex.queue_free()
	await arbol().process_frame


func prueba_un_interior_no_cambia() -> void:
	var m := DungeonMap.load_map("grieta")
	ok(not m.has_sky(), "la grieta sigue siendo un interior")
	var env := DungeonExplorer.make_environment(m)
	ok(env.background_mode != Environment.BG_SKY, "sin cielo")


func prueba_cielo_solo_en_una_planta() -> void:
	var m := DungeonMap.load_map("grieta")
	ok(m.sky_defined(), "la grieta tiene cielo")
	m.set_level(0)
	ok(not m.has_sky(), "pero no en la planta baja (interior)")
	m.set_level(3)
	ok(m.has_sky(), "sí en la última, la de la salida al exterior")
	ok(bool(m.sky_settings().indoor_dark), "con luz de interior en las cubiertas")
	ok(float(m.sky_settings().fog_height_density) > 0.0, "y niebla baja")
	var out := m.to_dict()
	ok(out.has("sky"), "el cielo se guarda aunque la planta activa no lo tenga")
	m.set_sky_on_level(0, true)
	ok(m.sky_on_level(0) and m.sky_on_level(3), "se añade una planta")
	m.set_sky_on_level(0, false)
	m.set_sky_on_level(3, false)
	ok(m.sky_on_level(3), "no se queda sin ninguna planta")
	var root := DungeonBuilder.build(m)
	var found := 0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).material_override is ShaderMaterial and str(n.name) in DecorDB.MODELS:
			found += 1
	ok(found > 0, "los megalitos se montan con su material")
	root.free()
