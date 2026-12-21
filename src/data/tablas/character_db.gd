class_name CharacterDB
extends RefCounted
## Catálogo de personajes.
##
## `scene` describe cómo aparece en la interfaz de escenario: `height` = altura
## en px (base 1080). La posición horizontal depende de cuántos personajes haya
## en la ubicación (ver LocationDB `cast`).
##
## `combat` (PROVISIONAL, pendiente de prueba de combate):
##   level  : nivel (1..60). Todos empiezan en el 1.
##   stats  : atributos FUE, TEC, INT, VOL, RES (y AGI, aún sin uso). Referencia
##            de diseño: 10 + floor((nivel − 1) / 2).
##   attack : nombre del ataque básico (0,75 × D con FUE contra RES).
##   skills : IDs de SkillDB. items: objetos que lleva en combate.
##   tags   : etiquetas de compatibilidad (SkillDB.NATURE_TAGS); si no hay, las
##            de su naturaleza.
##   pv_mult: solo enemigos; multiplica sus PV (luchan solos contra el grupo).
## PV = 100 + 10·nivel + 5·RES y PM = 35 + 3·nivel + 2·max(INT, VOL) (SkillDB).
##
## Los enemigos (`enemy: true`) no aparecen en escenarios: surgen en eventos.
## `battle_rect` = rectángulo de su imagen dentro del visor de combate.
##
## `faces` = retratos alternativos por gesto (ver ConversationView.FACES): el
## de `portrait` es el normal. Si falta un gesto, se usa el normal.
##
## Ficha de personalidad: `src/data/contenido/personajes/<id>.json` (ver
## docs/diseno/personajes_y_relaciones.md). Si la ficha trae `combat`, sustituye
## al de esta tabla.

const PROTAGONIST := "ren"

## Tiers de poder de las criaturas (`combat.tier` en su ficha). Valores provisionales:
## multiplican los PV, suman a todos los atributos y escalan el daño (`dmg`). Las habilidades de su ficha
## son de su tier o menos (las básicas de cada naturaleza cuentan como tier 1).
## Un jefe (`boss` en la cosa del mapa) lleva además BOSS_PV_MULT y BOSS_STAT_BONUS.
const ENEMY_TIERS := {
	1: {"pv_mult": 1.0, "stat_bonus": 0, "dmg": 0.9},
	2: {"pv_mult": 1.7, "stat_bonus": 1, "dmg": 1.0},
}
const BOSS_PV_MULT := 1.25
const BOSS_STAT_BONUS := 0
## En grupo, cada criatura (menos el jefe) tiene algo menos de PV y pega algo
## menos: si no, tres a la vez son tres veces más peligrosas. Por número de rivales.
const GROUP_SCALE := {
	1: {"pv": 1.0, "dmg": 1.0},
	2: {"pv": 0.85, "dmg": 0.85},
	3: {"pv": 0.7, "dmg": 0.7},
}
const NARRATOR := "narrador"

const ALL := {
	"ren": {
		"name": "Ren", "color": Color("c6f432"),
		"portrait": "res://assets/characters/ren.png",
		"face": Rect2(470, 110, 400, 400),
		"nature": "biological",
		"gear": {"arma": "", "accesorio": "Auriculares rotos", "modulo": ""},
		"bio": "Estudia en el instituto de Leganés, última fila junto a la ventana. Perdió a su padre hace tiempo y le costó levantar cabeza; ahora vuelve a ser el de antes: bromista, despistado y con los cascos al cuello. Kenji no le ha soltado en ningún momento.",
		# Equilibrado: sube 2 atributos al azar por nivel y lo que entrene (ProgressionDB).
		"combat": {"level": 1, "attack": "Puñetazo", "growth": "random",
			"stats": {"FUE": 11, "TEC": 11, "INT": 11, "VOL": 11, "RES": 11, "AGI": 11},
			"skills": ["BIO-03", "bas_respiro", "bas_apoyo_moral"]},
	},
	"kenji": {
		"name": "Kenji", "color": Color("27d8ff"),
		"portrait": "res://assets/characters/kenji.png",
		"faces": {"enfado": "res://assets/characters/kenji_enfado.png", "sorpresa": "res://assets/characters/kenji_sorpresa.png"},
		"scene": {"height": 740.0},
		# Combate y personalidad: src/data/contenido/personajes/kenji.json
	},
	"shiori": {
		"name": "Shiori", "color": Color("b46bff"),
		"portrait": "res://assets/characters/shiori.png",
		"faces": {"enfado": "res://assets/characters/shiori_enfado.png", "sorpresa": "res://assets/characters/shiori_sorpresa.png"},
		"scene": {"height": 660.0},
		# Combate y personalidad: src/data/contenido/personajes/shiori.json
	},
	"akane": {
		"name": "Akane", "color": Color("ff3d5a"),
		"stranger_name": "Tía punki",   # hasta que Ren se presenta (Acquaintance)
		"portrait": "res://assets/characters/akane.png",
		"faces": {"enfado": "res://assets/characters/akane_enfado.png", "sorpresa": "res://assets/characters/akane_sorpresa.png"},
		"scene": {"height": 770.0},
		# Combate y personalidad: src/data/contenido/personajes/akane.json
	},
	"rika": {
		"name": "Rika", "color": Color("ff7ad9"),
		"portrait": "res://assets/characters/rika.png",
		"faces": {"enfado": "res://assets/characters/rika_enfado.png", "sorpresa": "res://assets/characters/rika_sorpresa.png"},
		"scene": {"height": 780.0},
		# Combate y personalidad: src/data/contenido/personajes/rika.json
	},
	# Novia de Kenji, de su misma clase. Personalidad: src/data/contenido/personajes/yuna.json
	"yuna": {
		"name": "Yuna", "color": Color("c58cf0"),
		# Empieza este curso en el instituto (en la clase de Kenji). Ren no la conoce
		# hasta que Kenji se la presenta (dia8_clase, día 8): antes no sale por el mapa.
		"stranger_name": "Novia de Kenji", "from_day": 8,
		# Hasta que es del grupo, a los planes la trae Kenji preguntando antes (Tagalong).
		"brought_by": "kenji",
		"portrait": "res://assets/characters/yuna.png",
		"faces": {"enfado": "res://assets/characters/yuna_enfado.png", "incomodo": "res://assets/characters/yuna_incomodo.png"},
		"face": Rect2(400, 140, 420, 420),
		"scene": {"height": 780.0},
	},
	"madre_ren": {
		"name": "Mamá", "color": Color("ff9e7a"),
		"portrait": "res://assets/characters/madre_ren.png",
		"face": Rect2(330, 110, 440, 440),
		"scene": {"height": 780.0},
		"talk_only": true,   # en el menú solo «Hablar»
	},
	"madre_kenji": {
		"name": "Madre de Kenji", "color": Color("f2b45c"),
		"portrait": "res://assets/characters/madre_kenji.png",
		"face": Rect2(450, 140, 430, 430),
		"scene": {"height": 780.0},
	},
	# Extras: amigos de sus amigos (LifeDB.EXTRAS). Salen con ellos en los planes sin
	# Ren (NpcLife) y pueden hacerse amigos, pelearse o salir con alguien del grupo.
	# Si Ren llega al sitio del plan, se los encuentra (escena `<id>_encuentro`), pero
	# no se les habla directamente: su figura no tiene menú. Salen en el sitio del
	# plan con su retrato (falta el de Sora). Ficha en contenido/personajes/<id>.json.
	"daichi": {
		"name": "Daichi", "color": Color("d9a066"), "extra": true,
		"portrait": "res://assets/characters/daichi.png",
		"face": Rect2(360, 50, 400, 400),
		"scene": {"height": 770.0},
	},
	"nanami": {
		"name": "Nanami", "color": Color("ff8fc8"), "extra": true,
		"portrait": "res://assets/characters/nanami.png",
		"face": Rect2(370, 40, 420, 420),
		"scene": {"height": 770.0},
	},
	"sora": {
		"name": "Sora", "color": Color("8fd3ff"), "extra": true,
		"portrait": "res://assets/characters/sora.png",   # aún no existe
		"scene": {"height": 770.0},
	},
	"takumi": {
		"name": "Takumi", "color": Color("ffd75e"), "extra": true,
		"portrait": "res://assets/characters/takumi.png",
		"face": Rect2(400, 10, 400, 400),
		"scene": {"height": 770.0},
	},
	"hana": {
		"name": "Hana", "color": Color("9be38f"), "extra": true,
		"portrait": "res://assets/characters/hana.png",
		"face": Rect2(340, 10, 400, 400),
		"scene": {"height": 770.0},
	},
	# Compañeros de clase de Ren (LifeDB.CLASSMATES). Ren no los conoce al principio
	# (Acquaintance). Salen en el instituto entre semana por la mañana y en los
	# planes sin Ren.
	"kaito": {
		"name": "Kaito", "color": Color("6fa8ff"),
		"stranger_name": "Compañero de clase",
		"portrait": "res://assets/characters/kaito.png",
		"face": Rect2(310, 40, 400, 400),
		"scene": {"height": 790.0},
		# Personalidad: src/data/contenido/personajes/kaito.json
	},
	"emi": {
		"name": "Emi", "color": Color("ffb35c"),
		"stranger_name": "Compañera de clase",
		"portrait": "res://assets/characters/emi.png",
		"face": Rect2(350, 30, 420, 420),
		"scene": {"height": 760.0},
		# Personalidad: src/data/contenido/personajes/emi.json
	},
	# La profesora de la clase de Ren (aún sin nombre).
	"profesora": {
		"name": "Profesora", "color": Color("e9dcc0"),
		"portrait": "res://assets/characters/profesora.png",
		"face": Rect2(220, 80, 420, 420),
		"scene": {"height": 780.0},
	},
	# El dependiente del Pidl: está en la tienda (`cast` del Pidl en LocationDB).
	"dependiente_pidl": {
		"name": "Dependiente", "color": Color("8fd16a"),
		"portrait": "res://assets/characters/dependiente_pidl.png",
		"face": Rect2(290, 190, 360, 360),
		"scene": {"height": 760.0},
		"talk_only": true,   # en el menú solo «Hablar»
	},
	# Wez y Delta: venden armas en el túnel (Merchants).
	"wez": {
		"name": "Wez", "color": Color("ffb347"),
		"portrait": "res://assets/characters/wez.png",
		"face": Rect2(300, 190, 380, 380),
		"scene": {"height": 780.0},
	},
	# Delta lleva máscara de gas; su retrato es de medio cuerpo (1199×1312).
	"delta": {
		"name": "Delta", "color": Color("7fd8c4"),
		"portrait": "res://assets/characters/delta.png",
		"face": Rect2(450, 260, 420, 420),
		"scene": {"height": 700.0},
	},
	# --- Enemigos ---------------------------------------------------------------
	"tiranosaurio": {
		"name": "Tiranosaurio mutante", "color": Color("d63cff"), "enemy": true,
		"nature": "digital",
		"portrait": "res://assets/enemies/tiranosaurio_mutante.png",
		"battle_rect": Rect2(380, 190, 1020, 600),
		"combat": {"level": 1, "tier": 2, "boss": true, "attack": "Dentellada",
			"stats": {"FUE": 13, "TEC": 10, "INT": 11, "VOL": 8, "RES": 12, "AGI": 8}, "tags": ["datos", "electronica", "materia", "vision", "oido"],
			"skills": ["dig_corrupcion_datos", "CYBER-02", "dig_depuracion"]},
	},
	"oni": {
		"name": "Oni", "color": Color("ff5a36"), "enemy": true,
		"nature": "mystic",
		"portrait": "res://assets/enemies/oni.png",
		# Más alto que el visor: se le cortan los pies.
		"battle_rect": Rect2(600, 150, 400, 740),
		"combat": {"level": 1, "tier": 2, "attack": "Zarpazo",
			"stats": {"FUE": 11, "TEC": 7, "INT": 9, "VOL": 12, "RES": 11, "AGI": 10}, "tags": ["tejido", "materia", "mente", "vision", "oido"],
			"skills": ["mis_manifestacion_arcana", "mis_marca_funesta", "ARQ-05", "ARQ-06"]},
	},
	"engendro": {
		"name": "Engendro", "color": Color("ff4a1c"), "enemy": true,
		"nature": "psychic",
		"portrait": "res://assets/enemies/engendro.png",
		"battle_rect": Rect2(510, 150, 560, 740),
		# Psíquico: una manifestación de la rabia. Tiene cuerpo, pero no tejido vivo.
		"combat": {"level": 1, "tier": 1, "attack": "Zarpa larga",
			"stats": {"FUE": 11, "TEC": 6, "INT": 6, "VOL": 13, "RES": 11, "AGI": 9}, "tags": ["materia", "mente", "vision", "oido"],
			"skills": ["psi_choque_mental", "psi_disonancia"]},
	},
	"turbina": {
		"name": "Turbina", "color": Color("4d8dff"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/turbina.png",
		"battle_rect": Rect2(420, 170, 760, 620),
		"combat": {"level": 1, "tier": 1, "attack": "Tijeretazo",
			"stats": {"FUE": 11, "TEC": 12, "INT": 8, "VOL": 6, "RES": 13, "AGI": 12},
			"skills": ["mec_impacto_cinetico", "MECH-04"]},
	},
	# Mecánico: torreta cuadrúpeda.
	"crawler": {
		"name": "Crawler", "color": Color("f08a2c"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/crawler.png",
		"battle_rect": Rect2(370, 130, 720, 650),
		"combat": {"level": 1, "tier": 1, "attack": "Cañonazo",
			"stats": {"FUE": 10, "TEC": 13, "INT": 8, "VOL": 6, "RES": 13, "AGI": 7},
			"skills": ["mec_proyeccion_fragmentos", "MECH-04"]},
	},
	# ARQ: esqueleto rastrero con cola de demonio.
	"imp": {
		"name": "Imp", "color": Color("d0473f"), "enemy": true,
		"nature": "mystic",
		"portrait": "res://assets/enemies/imp.png",
		"battle_rect": Rect2(440, 80, 580, 720),
		"combat": {"level": 1, "tier": 1, "attack": "Garra hueca",
			"stats": {"FUE": 10, "TEC": 7, "INT": 9, "VOL": 11, "RES": 9, "AGI": 13}, "tags": ["materia", "mente", "vision"],
			"skills": ["mis_marca_funesta"]},
	},
	# ARQ: querubín cabeza abajo con un ojo en el vientre. Flota.
	"querubin": {
		"name": "Querubín", "color": Color("f2d27a"), "enemy": true,
		"nature": "mystic",
		"portrait": "res://assets/enemies/querubin.png",
		"hover": 0.7,   # vuela: metros sobre el suelo en la mazmorra
		"battle_rect": Rect2(520, 40, 600, 660),
		"combat": {"level": 1, "tier": 1, "attack": "Flechazo",
			"stats": {"FUE": 8, "TEC": 9, "INT": 11, "VOL": 13, "RES": 9, "AGI": 11}, "tags": ["tejido", "materia", "mente", "vision", "oido"],
			"skills": ["mis_manifestacion_arcana"]},
	},
	# Digital: caballo de Troya hecho de cables y glitch.
	"troyano": {
		"name": "Troyano", "color": Color("ff2d6a"), "enemy": true,
		"nature": "digital",
		"portrait": "res://assets/enemies/troyano.png",
		"battle_rect": Rect2(330, 100, 780, 700),
		"combat": {"level": 1, "tier": 1, "attack": "Coz corrupta",
			"stats": {"FUE": 11, "TEC": 12, "INT": 11, "VOL": 7, "RES": 11, "AGI": 11}, "tags": ["datos", "electronica", "materia", "vision"],
			"skills": ["dig_corrupcion_datos", "dig_depuracion"]},
	},
	# Mecánico: cañón que cuelga del techo.
	"torreta": {
		"name": "Torreta", "color": Color("9aa3b5"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/torreta.png",
		"hover": 1.4,   # cuelga del techo
		"fixed": true,  # no anda: no patrulla
		"battle_rect": Rect2(420, 120, 840, 560),
		"combat": {"level": 1, "tier": 1, "attack": "Ráfaga",
			"stats": {"FUE": 8, "TEC": 13, "INT": 8, "VOL": 6, "RES": 12, "AGI": 9},
			"skills": ["mec_proyeccion_fragmentos", "MECH-04"]},
	},
	# Mecánico: jefe de la grieta. Mecha con orugas, cañón rotativo y un ojo rojo.
	"centinela": {
		"name": "Centinela", "color": Color("5b6f9e"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/centinela.png",
		"fixed": true,  # no anda: no patrulla
		"battle_rect": Rect2(360, 150, 900, 600),
		"combat": {"level": 1, "tier": 2, "boss": true, "attack": "Cañón rotativo",
			"stats": {"FUE": 13, "TEC": 12, "INT": 7, "VOL": 6, "RES": 14, "AGI": 6},
			"skills": ["mec_proyeccion_fragmentos", "mec_impacto_cinetico", "MECH-02", "MECH-03"]},
	},
	# --- Escuadrón mecánico: tier 2, el máximo de la grieta. Ataques en skill_db.gd (`esc_*`).
	# Mecánico: araña de cuatro patas con un ojo y dos pinzas. Manda el escuadrón.
	"squad_boss": {
		"name": "Squad Boss", "color": Color("e2582c"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/squad_boss.png",
		"battle_rect": Rect2(340, 110, 940, 680),
		"combat": {"level": 1, "tier": 2, "attack": "Pinzazo",
			"stats": {"FUE": 14, "TEC": 13, "INT": 9, "VOL": 8, "RES": 14, "AGI": 8},
			"skills": ["esc_pisoton", "esc_rayo_ocular", "esc_orden", "MECH-02"]},
	},
	# Mecánico: tanque de artillería de cuatro patas con un cañón enorme.
	"squad_goliath": {
		"name": "Squad Goliath", "color": Color("d8452f"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/squad_goliath.png",
		"battle_rect": Rect2(360, 150, 900, 620),
		"combat": {"level": 1, "tier": 2, "attack": "Cañonazo",
			"stats": {"FUE": 12, "TEC": 15, "INT": 7, "VOL": 6, "RES": 16, "AGI": 5},
			"skills": ["esc_bombardeo", "esc_obus", "mec_proyeccion_fragmentos"]},
	},
	# Mecánico: trípode con un rifle largo y una antena de plato.
	"squad_snipe": {
		"name": "Squad Snipe", "color": Color("e0763a"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/squad_snipe.png",
		"battle_rect": Rect2(420, 130, 760, 660),
		"combat": {"level": 1, "tier": 2, "attack": "Disparo",
			"stats": {"FUE": 8, "TEC": 16, "INT": 10, "VOL": 7, "RES": 10, "AGI": 12},
			"skills": ["esc_tiro_certero", "esc_fijar", "mec_proyeccion_fragmentos"]},
	},
	# Mecánico: bípedo rapidísimo, cabeza roja y garras. Salta.
	"squad_speed": {
		"name": "Squad Speed", "color": Color("ef4a2a"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/squad_speed.png",
		"battle_rect": Rect2(470, 110, 640, 700),
		"combat": {"level": 1, "tier": 2, "attack": "Garra veloz",
			"stats": {"FUE": 15, "TEC": 10, "INT": 8, "VOL": 7, "RES": 11, "AGI": 16},
			"skills": ["esc_rafaga_garras", "esc_embestida", "MECH-03"]},
	},
	# Mecánico: androide de apoyo con brazos larguísimos y cables a la espalda.
	"squad_supp": {
		"name": "Squad Supp", "color": Color("c9413a"), "enemy": true,
		"nature": "mechanical",
		"portrait": "res://assets/enemies/squad_supp.png",
		"battle_rect": Rect2(500, 60, 560, 740),
		"combat": {"level": 1, "tier": 2, "attack": "Garra larga",
			"stats": {"FUE": 11, "TEC": 15, "INT": 12, "VOL": 9, "RES": 12, "AGI": 10},
			"skills": ["esc_pulso_emp", "esc_blindaje", "esc_reparacion", "MECH-02"]},
	},
	# Biológico: bicho alto de carne con mandíbulas abiertas. No sale en el capítulo 1 (full mech).
	"fauces": {
		"name": "Fauces", "color": Color("e0605a"), "enemy": true,
		"nature": "biological",
		"portrait": "res://assets/enemies/fauces.png",
		"battle_rect": Rect2(520, 60, 600, 720),
		"combat": {"level": 1, "tier": 2, "attack": "Zarpazo",
			"stats": {"FUE": 13, "TEC": 6, "INT": 7, "VOL": 9, "RES": 12, "AGI": 11}, "tags": ["tejido", "materia", "vision", "oido"],
			"skills": ["bio_impulso_organico", "bio_secrecion_caustica", "BIO-06"]},
	},
	# Biológico: gusano con patas y vetas de luz azul. No sale en el capítulo 1 (full mech).
	"gusano": {
		"name": "Gusano", "color": Color("4fb8ff"), "enemy": true,
		"nature": "biological",
		"portrait": "res://assets/enemies/gusano.png",
		"battle_rect": Rect2(380, 170, 860, 580),
		"combat": {"level": 1, "tier": 1, "attack": "Mordisco",
			"stats": {"FUE": 12, "TEC": 5, "INT": 6, "VOL": 8, "RES": 13, "AGI": 7}, "tags": ["tejido", "materia", "oido"],
			"skills": ["bio_impulso_organico", "bio_secrecion_caustica"]},
	},
}

## Compañeros que pueden unirse al grupo en combate.
const COMPANIONS: Array[String] = ["kenji", "shiori", "akane", "rika", "yuna"]
## Agenda del móvil (a quién puede escribir Ren).
const CONTACTS: Array[String] = ["kenji", "rika", "shiori", "akane", "yuna", "kaito", "emi", "madre_ren"]
## Personajes de la app Relaciones del móvil.
const RELATIONS: Array[String] = ["kenji", "rika", "shiori", "akane", "yuna", "kaito", "emi", "madre_ren", "madre_kenji"]


const PROFILE_DIR := "res://src/data/contenido/personajes/"

static var _profiles := {}     ## id -> ficha (Dictionary vacío si no tiene)
static var _merged := {}       ## id -> datos de ALL con el combate de la ficha


static func get_character(id: String) -> Dictionary:
	if not _merged.has(id):
		var data: Dictionary = ALL.get(id, {})
		var p := profile(id)
		if p.has("combat") or p.get("identity", {}).has("nature"):
			data = data.duplicate()
			if p.has("combat"):
				data["combat"] = p.combat
			if not data.has("nature") and p.get("identity", {}).has("nature"):
				data["nature"] = p.identity.nature
		_merged[id] = data
	return _merged[id]


## Ficha de personalidad de `id` ({} si todavía no tiene).
## Equipo de un personaje: {arma, accesorio, modulo} (texto vacío = hueco libre).
## El arma es la que lleva en la partida (GameState.weapons; da su habilidad en
## combate); accesorio y módulo aún no afectan al combate.
static func gear(id: String) -> Dictionary:
	var g: Dictionary = ALL.get(id, {}).get("gear", profile(id).get("gear", {}))
	var weapon := GameState.weapon_of(id)
	return {"arma": ItemDB.display_name(weapon) if weapon != "" else g.get("arma", ""),
		"accesorio": g.get("accesorio", ""), "modulo": g.get("modulo", "")}


## Línea corta para la agenda del móvil (p. ej. «Compañera de clase»).
static func tagline(id: String) -> String:
	return profile(id).get("identity", {}).get("tagline", "")


static func profile(id: String) -> Dictionary:
	if not _profiles.has(id):
		var path := PROFILE_DIR + id + ".json"
		var data: Variant = null
		if FileAccess.file_exists(path):
			data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if not data is Dictionary:
				push_error("Ficha ilegible: %s" % path)
		_profiles[id] = _intify(data) if data is Dictionary else {}
	return _profiles[id]


## JSON lee todos los números como float: los enteros se dejan como int.
static func _intify(v: Variant) -> Variant:
	if v is Dictionary:
		for k in v:
			v[k] = _intify(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _intify(v[i])
	elif v is float and v == floorf(v):
		return int(v)
	return v


## Personajes con ficha de personalidad.
static func with_profile() -> Array[String]:
	var out: Array[String] = []
	for id: String in ALL:
		if not profile(id).is_empty():
			out.append(id)
	return out


## Id a partir del nombre visible ("Rika" -> "rika"); "" si no existe.
static func id_from_name(character_name: String) -> String:
	for id: String in ALL:
		if ALL[id].name == character_name or ALL[id].get("stranger_name", "") == character_name:
			return id
	return ""


## ¿Es un extra (amigos de sus amigos, ver NpcLife)? Solo salen en escenas: no
## se les habla directamente.
static func is_extra(id: String) -> bool:
	return get_character(id).get("extra", false)


## Nombre visible: el genérico (`stranger_name`) mientras Ren no le conoce
## (Acquaintance). GameState se busca en el árbol para que este archivo de datos
## no dependa del autoload (herramientas y scripts sueltos).
static func display_name(id: String) -> String:
	var data := get_character(id)
	if data.has("stranger_name"):
		var tree := Engine.get_main_loop() as SceneTree
		var gs: Node = tree.root.get_node_or_null(^"GameState") if tree else null
		if gs and not gs.acquaintance.has(id):
			return data.stranger_name
	return data.get("name", "")


## Altura (m) a la que flota una criatura voladora en la mazmorra; 0 = de pie.
## ¿La criatura anda? (puede patrullar en la mazmorra). Todas menos las `fixed`.
static func is_mobile(id: String) -> bool:
	return is_enemy(id) and not get_character(id).get("fixed", false)


static func hover(id: String) -> float:
	return float(get_character(id).get("hover", 0.0))


static func color(id: String) -> Color:
	return get_character(id).get("color", UIStyle.WHITE)


## Etiquetas de compatibilidad en combate (ver SkillDB.NATURE_TAGS).
static func combat_tags(id: String) -> Array:
	var data := get_character(id)
	return SkillDB.tags_for(data.get("combat", {}), data.get("nature", ""))


## Tier de poder de una criatura (1 si su ficha no lo dice).
static func enemy_tier(id: String) -> int:
	return int(get_character(id).get("combat", {}).get("tier", 1))


static func is_enemy(id: String) -> bool:
	return get_character(id).get("enemy", false)


## Región de la cara dentro del retrato (px de textura), para miniaturas.
## Sin `face` definido: un cuadrado centrado en la parte alta del retrato.
static func face_region(id: String) -> Rect2:
	var tex := portrait(id)
	if tex == null:
		return Rect2()
	var ts := tex.get_size()
	return get_character(id).get("face", Rect2(ts.x * 0.3, ts.y * 0.06, ts.x * 0.4, ts.x * 0.4))


## Los retratos se guardan: una textura cargada solo para dibujarla en `_draw` se
## liberaría antes de pintarse (y saldría en blanco).
static var _portraits := {}


## `face`: gesto ("enfado", "sorpresa", "incomodo"…); vacío o sin retrato
## para ese gesto = el normal.
static func portrait(id: String, face: String = "") -> Texture2D:
	var path: String = get_character(id).get("faces", {}).get(face, "")
	if path == "":
		path = get_character(id).get("portrait", "")
	if not _portraits.has(path):
		if path == "" or not ResourceLoader.exists(path):
			_portraits[path] = null   # sin retrato todavía (los compañeros de clase nuevos)
		elif ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_portraits[path] = ResourceLoader.load_threaded_get(path)   # ver preload_faces
		else:
			_portraits[path] = load(path)
	return _portraits[path]


## Empieza a cargar en segundo plano los gestos de `id`, para que el primer
## cambio de cara no dé un tirón (sobre todo en el móvil).
static func preload_faces(id: String) -> void:
	for path: String in get_character(id).get("faces", {}).values():
		if not _portraits.has(path) and not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path)


## ¿Tiene `id` retrato (el archivo existe)? Quien no lo tiene no sale en los sitios.
static func has_portrait(id: String) -> bool:
	var path: String = get_character(id).get("portrait", "")
	return path != "" and ResourceLoader.exists(path)


## ¿Tiene `id` retrato para el gesto `face`?
static func has_face(id: String, face: String) -> bool:
	return get_character(id).get("faces", {}).has(face)
