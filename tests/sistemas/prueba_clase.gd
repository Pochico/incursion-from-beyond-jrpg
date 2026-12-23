extends Prueba
## Las clases de entre semana (School) y la app Misiones (Quests).


func prueba_dias_de_clase() -> void:
	ok(not School.is_school_day(1), "el día 1 tiene su propia clase (guion)")
	ok(School.is_school_day(2), "el martes 8 hay clase")
	ok(School.is_school_day(5), "el viernes 11 hay clase")
	ok(not School.is_school_day(6) and not School.is_school_day(7), "el fin de semana no")
	ok(not School.is_school_day(8), "el lunes 14 es día con guion")
	ok(School.is_school_day(10), "el miércoles 16 hay clase")


func prueba_ir_a_clase_pasa_la_franja() -> void:
	GameState.advance_days(1)   # martes, día 2
	GameState.time_slot = 0
	ok(School.pending(), "por la mañana toca ir a clase")
	ok(School.class_at("instituto"), "la clase empieza al llegar al instituto")
	ok(not School.class_at("plaza"), "en otro sitio no")
	var entrada := Story.pick("profesora", "clase")
	igual(entrada.get("cue", ""), "profesora_clase_dia2", "el martes, su clase propia")
	School.attend()
	ok(not School.pending(), "ya ha ido")
	GameState.advance_days(4)   # sábado
	ok(not School.pending(), "el sábado no hay clase")
	GameState.advance_days(3)   # martes, día 9
	ok(School.pending(), "la semana siguiente vuelve a tocar")
	GameState.advance_days(2)   # jueves, día 11
	ok(Story.pick("profesora", "clase").get("cue", "") == "profesora_clase", "otro día, una genérica")
	GameState.time_slot = 1
	ok(not School.pending(), "a mediodía ya no hay clase")


func prueba_un_plan_en_el_instituto_es_la_clase() -> void:
	ok(School.is_class_plan(ChapterDB.plan("dia4_historia")), "Historia a primera cuenta como clase")
	ok(not School.is_class_plan(ChapterDB.plan("dia2_libros")), "comprar libros no")


func prueba_misiones_y_planes() -> void:
	GameState.advance_days(1)   # martes, día 2
	GameState.time_slot = 0
	var misiones := Quests.missions()
	ok(misiones.any(func(m: Dictionary) -> bool: return m.title == "Ve a clase"), "ir a clase sale en misiones")
	var planes := Quests.plans()
	ok(not planes.any(func(p: Dictionary) -> bool: return p.title == "Ve a clase"), "y no en planes")
	GameState.set_flag(ChapterDB.PLAN_INVITED + "dia2_libros")
	planes = Quests.plans()
	ok(planes.any(func(p: Dictionary) -> bool: return p.title == ChapterDB.plan("dia2_libros").title), "el plan de Rika sale en planes")
	School.attend()
	ok(Quests.missions().is_empty(), "sin clase pendiente ni guion, no hay misiones")
	GameState.story_step = "dia8_instituto"
	igual(Quests.missions()[0].title, ChapterDB.step("dia8_instituto").objective, "el objetivo del guion es una misión")


## Después de la clase, los de clase se quedan en el instituto al mediodía (y no
## en su sitio de siempre); antes de ir a clase, no.
func prueba_despues_de_clase_se_quedan() -> void:
	GameState.advance_days(1)   # martes, día 2
	GameState.time_slot = 1     # mediodía
	GameState.outings = []
	for id: String in School.CAST:
		Acquaintance.introduce(id)
	GameState.time_slot = 0
	igual(LocationDB.cast("instituto"), [], "por la mañana, antes de la clase, no hay nadie fuera del aula")
	GameState.time_slot = 1
	School.attend()
	var aqui := LocationDB.cast("instituto")
	for id: String in ["rika", "shiori", "kaito", "emi"]:
		# Salvo que haya quedado con otros a esa hora (NpcLife) o esté peleado con alguien que se queda.
		var libre := NpcLife.outing_now(id).is_empty() and not NpcLife.feuds_with_any(id, aqui)
		ok(id in aqui or not libre, "%s se queda después de clase" % id)
	igual(aqui.size(), 4, "se quedan los cuatro")
	if "shiori" in aqui:
		ok(not "shiori" in LocationDB.cast("campus"), "y no está a la vez en su sitio")
	GameState.advance_days(4)   # sábado
	GameState.time_slot = 1
	ok(LocationDB.cast("instituto").is_empty(), "el sábado no hay nadie")
	GameState.time_slot = 2     # tarde
	ok(LocationDB.cast("instituto").is_empty(), "por la tarde ya se han ido")
