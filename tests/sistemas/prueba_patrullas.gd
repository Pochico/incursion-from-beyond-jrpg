extends Prueba
## Patrullas de la mazmorra: rutas (DungeonMap), pasos y emboscada (DungeonExplorer),
## criaturas que andan (CharacterDB.is_mobile) y su animación `walk`.


func _pasillo() -> DungeonMap:
	var m := DungeonMap.new()
	for x in 6:
		m.set_cell(Vector2i(x, 0))
	m.start = Vector2i(0, 0)
	m.start_dir = DungeonMap.W
	m.set_enemy(Vector2i(3, 0), "crawler")
	m.set_patrol(Vector2i(3, 0), [Vector2i(0, 0)])
	return m


func prueba_ruta_de_patrulla() -> void:
	var m := DungeonMap.new()
	for x in 4:
		for y in 3:
			m.set_cell(Vector2i(x, y))
	m.set_enemy(Vector2i(0, 0), "crawler")
	m.set_patrol(Vector2i(0, 0), [Vector2i(3, 0), Vector2i(3, 2)])
	igual(m.patrol_route(Vector2i(0, 0)).size(), 6, "va casilla a casilla en línea recta")
	ok(not m.patrol_loops(Vector2i(0, 0)), "sin volver a la salida, va y vuelve")
	m.set_patrol(Vector2i(0, 0), [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)])
	ok(m.patrol_loops(Vector2i(0, 0)), "si acaba al lado de la salida, da vueltas")
	var m2 := DungeonMap.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	igual(m2.patrol_points(Vector2i(0, 0)).size(), 3, "la patrulla se guarda")
	m.set_patrol(Vector2i(0, 0), [])
	ok(m.patrol_route(Vector2i(0, 0)).is_empty(), "sin puntos, quieto")


func prueba_las_patrullas_de_los_mapas_se_pueden_recorrer() -> void:
	for id in ["grieta", "grieta_exterior"]:
		var m := DungeonMap.load_map(id)
		for lvl in m.floors.size():
			m.set_level(lvl)
			for c: Vector2i in m.things:
				var route := m.patrol_route(c)
				if route.is_empty():
					continue
				ok(CharacterDB.is_mobile(str(m.things[c].enemy)), "%s %d %s: solo patrulla quien anda" % [id, lvl, c])
				var pasa := true
				var n := route.size() if m.patrol_loops(c) else route.size() - 1
				for i in n:
					var a: Vector2i = route[i]
					var b: Vector2i = route[(i + 1) % route.size()]
					var d := DungeonMap.DIRS.find(b - a)
					if d < 0 or not m.can_cross(a, d) or (b != c and not m.thing(b).is_empty()):
						pasa = false
				ok(pasa, "%s planta %d: la patrulla de %s se puede recorrer" % [id, lvl, c])


func prueba_quien_anda_y_su_animacion() -> void:
	ok(not CharacterDB.is_mobile("torreta") and not CharacterDB.is_mobile("centinela"), "torreta y centinela no andan")
	ok(CharacterDB.is_mobile("crawler") and CharacterDB.is_mobile("turbina"), "crawler y turbina sí")
	for id in ["crawler", "turbina", "troyano", "imp", "gusano", "querubin"]:
		var scene := load("res://assets/models/enemies/%s.glb" % id) as PackedScene
		var n := scene.instantiate()
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		ok(not ap.is_empty() and (ap[0] as AnimationPlayer).has_animation("walk"), "%s tiene animación de andar" % id)
		n.free()
	var t := (load("res://assets/models/enemies/torreta.glb") as PackedScene).instantiate()
	ok(not (t.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).has_animation("walk"), "la torreta no")
	t.free()


func prueba_patrulla_y_emboscada() -> void:
	var m := _pasillo()
	var ex := DungeonExplorer.new()
	arbol().root.add_child(ex)
	ex.setup(m)
	var vistos: Array = []
	ex.encounter.connect(func(id: String, c: Vector2i) -> void: vistos.append([id, c, ex.ambush]))
	await ex._advance_patrols()
	igual(ex.enemy_at(Vector2i(2, 0)), "crawler", "da un paso hacia el grupo")
	igual(ex.enemy_at(Vector2i(3, 0)), "", "y deja libre su casilla")
	igual(ex.foe_origin(Vector2i(2, 0)), Vector2i(3, 0), "sigue siendo el de su casilla de salida")
	ok(ex.state.patrols.has("0|3,0"), "su posición se guarda en el estado")
	await ex._advance_patrols()
	await ex._advance_patrols()   # el grupo está en su camino: se le echa encima
	igual(vistos.size(), 1, "llega al grupo: combate")
	if vistos.size() == 1:
		igual(vistos[0][1], Vector2i(3, 0), "con la casilla de salida (vencidos y botín)")
		ok(vistos[0][2], "por la espalda: emboscada")
	ex._build_level()
	igual(ex.enemy_at(Vector2i(1, 0)), "crawler", "al rehacer la planta sigue donde estaba")
	ex.defeat(Vector2i(3, 0))
	igual(ex.enemy_at(Vector2i(1, 0)), "", "vencido, desaparece de donde estaba")
	ex.queue_free()
	await arbol().process_frame


func prueba_de_frente_no_es_emboscada() -> void:
	var m := _pasillo()
	m.start_dir = DungeonMap.E   # mirando hacia la patrulla
	var ex := DungeonExplorer.new()
	arbol().root.add_child(ex)
	ex.setup(m)
	var emboscada := [true]
	ex.encounter.connect(func(_id: String, _c: Vector2i) -> void: emboscada[0] = ex.ambush)
	for i in 3:
		await ex._advance_patrols()
	ok(not emboscada[0], "si la ve venir, ataca el grupo primero")
	ex.queue_free()
	await arbol().process_frame
