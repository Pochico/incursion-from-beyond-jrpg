class_name DecorDB
extends RefCounted
## Decorados de las mazmorras: modelos low poly hechos de piezas simples, para
## ponerlos con el editor de mazmorras (capa «Decorados»). Solo se ven: no se
## pisan ni bloquean. Los monta DecorKit (src/dungeon/decor_kit.gd), que junta
## las piezas de cada color en una sola malla para que vayan ligeros en el móvil.
##
## Pieza: {s: box | cyl | cone | sphere,
##         at: [x, y, z] (m; centro de la base de la pieza, y = donde apoya),
##         size: box [ancho, alto, fondo]; cyl/cone [radio, alto] o [radio abajo, alto, radio arriba];
##               sphere [radio],
##         c: color de COLORS, rx/ry/rz: giro en grados (opcional), seg: lados (cyl/cone),
##         rep: n (solo box: la parte en n trozos a lo ancho con hueco entre ellos; ventanas)}
## Con rx o rz (pieza tumbada, como una tubería), `at` es el centro de la pieza, no su base.
## Origen de cada modelo: en el suelo, en su centro. Una casilla mide 2 m.
## `size` del modelo: huella aproximada [ancho, fondo] en m (para el plano del editor).
##
## Estilo de la primera mazmorra (la grieta): un mundo de máquinas. Hormigón
## gastado, chapa oscura y óxido, con luces lima, violeta y rojas.
##
## Modelos propios (.glb o .tscn): en el mapa, `model` puede ser su ruta res://.

const COLORS := {
	"hormigon": {"color": "3d3a40", "rough": 0.95},
	"hormigon_claro": {"color": "57525a", "rough": 0.95},
	"chapa": {"color": "2a2c33", "rough": 0.7, "metal": 0.5},
	"metal": {"color": "4b4f5a", "rough": 0.55, "metal": 0.7},
	"oxido": {"color": "6b2f22", "rough": 0.9},
	"oxido_claro": {"color": "8a4a2c", "rough": 0.9},
	"negro": {"color": "121216", "rough": 1.0},
	# `far`: brilla a través de la niebla (pilotos que se ven de lejos).
	"luz_lima": {"color": "c6f432", "emit": 2.0, "far": true},
	"luz_violeta": {"color": "9b5cf0", "emit": 2.2, "far": true},
	"luz_roja": {"color": "ff2f24", "emit": 2.5, "far": true},
	"ventana": {"color": "c98a4a", "emit": 0.55},
	"ventana_fria": {"color": "5a70c8", "emit": 0.55},
	"contenedor_rojo": {"color": "7a2424", "rough": 0.8, "metal": 0.3},
	"contenedor_azul": {"color": "23365e", "rough": 0.8, "metal": 0.3},
	"contenedor_verde": {"color": "2f4a2a", "rough": 0.8, "metal": 0.3},
}

## Orden del catálogo en el editor.
const ORDER: Array[String] = ["nave", "fabrica", "bloque_oficinas", "chimenea", "chimeneas_dobles",
	"silos", "deposito", "torre_refrigeracion", "grua", "torre_electrica", "tuberias",
	"contenedores", "farola", "muro_roto", "cascotes"]

const MODELS := {
	"nave": {"name": "Nave industrial", "size": [16, 10], "parts": [
		{"s": "box", "at": [0, 0, 0], "size": [16, 7, 10], "c": "hormigon"},
		# Tejado en diente de sierra.
		{"s": "box", "at": [-5.3, 6.4, 0], "size": [5.6, 0.3, 10.2], "c": "chapa", "rz": 22},
		{"s": "box", "at": [0, 6.4, 0], "size": [5.6, 0.3, 10.2], "c": "chapa", "rz": 22},
		{"s": "box", "at": [5.3, 6.4, 0], "size": [5.6, 0.3, 10.2], "c": "chapa", "rz": 22},
		{"s": "box", "at": [0, 4.6, 5.02], "size": [14, 0.7, 0.1], "rep": 7, "c": "ventana"},
		{"s": "box", "at": [0, 4.6, -5.02], "size": [14, 0.7, 0.1], "rep": 7, "c": "ventana"},
		{"s": "box", "at": [0, 0, 5.05], "size": [5, 4.5, 0.15], "c": "oxido"},
		{"s": "box", "at": [7.2, 0, 5.08], "size": [0.4, 7, 0.2], "c": "metal"},
		{"s": "box", "at": [-7.2, 0, 5.08], "size": [0.4, 7, 0.2], "c": "metal"},
	]},
	"fabrica": {"name": "Fábrica", "size": [18, 14], "parts": [
		{"s": "box", "at": [-2, 0, 0], "size": [12, 10, 12], "c": "hormigon"},
		{"s": "box", "at": [6, 0, 2], "size": [6, 6, 8], "c": "hormigon_claro"},
		{"s": "box", "at": [-2, 10, 0], "size": [12.4, 0.5, 12.4], "c": "chapa"},
		{"s": "cyl", "at": [-5, 10.5, -3], "size": [0.9, 12, 0.75], "c": "oxido", "seg": 10},
		{"s": "cyl", "at": [-5, 20, -3], "size": [0.95, 0.6], "c": "metal", "seg": 10},
		{"s": "sphere", "at": [-5, 22.7, -3], "size": [0.25], "c": "luz_roja"},
		{"s": "box", "at": [-2, 7, 6.05], "size": [10, 1, 0.1], "rep": 5, "c": "ventana"},
		{"s": "box", "at": [-2, 3.5, 6.05], "size": [10, 1, 0.1], "rep": 5, "c": "ventana"},
		{"s": "box", "at": [6, 3.5, 6.05], "size": [4, 0.8, 0.1], "rep": 2, "c": "ventana_fria"},
		{"s": "cyl", "at": [4, 6, -3], "size": [0.5, 0.5], "c": "metal", "rx": 90, "seg": 8},
		{"s": "cyl", "at": [3.5, 6, -1], "size": [0.4, 7], "c": "metal", "rz": 90, "seg": 8},
		{"s": "box", "at": [3.2, 10.5, 3], "size": [2, 1.4, 2], "c": "metal"},
		{"s": "box", "at": [-6, 10.5, 3], "size": [1.6, 1, 1.6], "c": "metal"},
	]},
	"bloque_oficinas": {"name": "Bloque de oficinas", "size": [10, 10], "parts": [
		{"s": "box", "at": [0, 0, 0], "size": [10, 24, 10], "c": "hormigon"},
		{"s": "box", "at": [0, 24, 0], "size": [10.4, 0.6, 10.4], "c": "chapa"},
		{"s": "box", "at": [2, 24.6, 2], "size": [3, 2, 3], "c": "metal"},
		{"s": "cyl", "at": [-3, 24.6, -3], "size": [0.12, 6], "c": "metal", "seg": 6},
		{"s": "sphere", "at": [-3, 30.6, -3], "size": [0.2], "c": "luz_roja"},
		# Ventanas: unas pocas encendidas.
		{"s": "box", "at": [-2.5, 4, 5.03], "size": [2, 1.4, 0.1], "rep": 2, "c": "ventana"},
		{"s": "box", "at": [2.5, 10, 5.03], "size": [2, 1.4, 0.1], "rep": 2, "c": "ventana"},
		{"s": "box", "at": [-2.5, 16, 5.03], "size": [2, 1.4, 0.1], "rep": 2, "c": "ventana_fria"},
		{"s": "box", "at": [2.5, 19, 5.03], "size": [2, 1.4, 0.1], "rep": 2, "c": "ventana"},
		{"s": "box", "at": [5.03, 7, 2], "size": [0.1, 1.4, 2], "rep": 2, "c": "ventana"},
		{"s": "box", "at": [5.03, 13, -2.5], "size": [0.1, 1.4, 2], "rep": 2, "c": "ventana_fria"},
		{"s": "box", "at": [-5.03, 10, 0], "size": [0.1, 1.4, 2], "rep": 2, "c": "ventana"},
		{"s": "box", "at": [0, 7, -5.03], "size": [2, 1.4, 0.1], "rep": 2, "c": "ventana"},
	]},
	"chimenea": {"name": "Chimenea", "size": [4, 4], "parts": [
		{"s": "box", "at": [0, 0, 0], "size": [3.6, 3, 3.6], "c": "hormigon"},
		{"s": "cyl", "at": [0, 3, 0], "size": [1.6, 26, 1.1], "c": "hormigon_claro", "seg": 10},
		{"s": "cyl", "at": [0, 12, 0], "size": [1.45, 1.2, 1.42], "c": "oxido", "seg": 10},
		{"s": "cyl", "at": [0, 22, 0], "size": [1.26, 1.2, 1.24], "c": "oxido", "seg": 10},
		{"s": "cyl", "at": [0, 28.6, 0], "size": [1.15, 0.6], "c": "negro", "seg": 10},
		{"s": "sphere", "at": [1.15, 27.5, 0], "size": [0.22], "c": "luz_roja"},
		{"s": "sphere", "at": [-1.15, 27.5, 0], "size": [0.22], "c": "luz_roja"},
	]},
	"chimeneas_dobles": {"name": "Chimeneas dobles", "size": [8, 4], "parts": [
		{"s": "box", "at": [0, 0, 0], "size": [8, 4, 4], "c": "hormigon"},
		{"s": "cyl", "at": [-2, 4, 0], "size": [1.2, 18, 0.9], "c": "metal", "seg": 10},
		{"s": "cyl", "at": [2, 4, 0], "size": [1.2, 22, 0.9], "c": "metal", "seg": 10},
		{"s": "cyl", "at": [-2, 14, 0], "size": [1.1, 0.8, 1.08], "c": "oxido", "seg": 10},
		{"s": "cyl", "at": [2, 18, 0], "size": [1.06, 0.8, 1.04], "c": "oxido", "seg": 10},
		{"s": "sphere", "at": [2, 26.3, 0], "size": [0.2], "c": "luz_violeta"},
	]},
	"silos": {"name": "Silos", "size": [10, 5], "parts": [
		{"s": "cyl", "at": [-2.6, 0, 0], "size": [2.4, 12], "c": "hormigon_claro", "seg": 12},
		{"s": "cone", "at": [-2.6, 12, 0], "size": [2.4, 2, 0.4], "c": "chapa", "seg": 12},
		{"s": "cyl", "at": [2.6, 0, 0], "size": [2.4, 14], "c": "hormigon_claro", "seg": 12},
		{"s": "cone", "at": [2.6, 14, 0], "size": [2.4, 2, 0.4], "c": "chapa", "seg": 12},
		{"s": "box", "at": [0, 12, 0], "size": [5.2, 0.4, 0.8], "c": "metal"},
		{"s": "box", "at": [0, 0, 2.2], "size": [0.3, 12, 0.3], "c": "metal"},
		{"s": "cyl", "at": [-2.6, 6, 0], "size": [2.45, 0.5], "c": "oxido", "seg": 12},
		{"s": "cyl", "at": [2.6, 9, 0], "size": [2.45, 0.5], "c": "oxido", "seg": 12},
	]},
	"deposito": {"name": "Depósito esférico", "size": [9, 9], "parts": [
		{"s": "cyl", "at": [-2.8, 0, -2.8], "size": [0.3, 5], "c": "metal", "seg": 6},
		{"s": "cyl", "at": [2.8, 0, -2.8], "size": [0.3, 5], "c": "metal", "seg": 6},
		{"s": "cyl", "at": [-2.8, 0, 2.8], "size": [0.3, 5], "c": "metal", "seg": 6},
		{"s": "cyl", "at": [2.8, 0, 2.8], "size": [0.3, 5], "c": "metal", "seg": 6},
		{"s": "sphere", "at": [0, 3.2, 0], "size": [4.2], "c": "hormigon_claro"},
		{"s": "cyl", "at": [0, 3.6, 0], "size": [4.25, 0.5], "c": "oxido", "seg": 14},
		{"s": "sphere", "at": [0, 11.4, 0], "size": [0.25], "c": "luz_lima"},
	]},
	"torre_refrigeracion": {"name": "Torre de refrigeración", "size": [14, 14], "parts": [
		{"s": "cone", "at": [0, 0, 0], "size": [7, 12, 4.6], "c": "hormigon_claro", "seg": 16},
		{"s": "cone", "at": [0, 12, 0], "size": [4.6, 8, 5.2], "c": "hormigon_claro", "seg": 16},
		{"s": "cyl", "at": [0, 19.8, 0], "size": [5.0, 0.3], "c": "negro", "seg": 16},
		{"s": "cyl", "at": [0, 16, 0], "size": [4.9, 0.6, 5.0], "c": "oxido", "seg": 16},
	]},
	"grua": {"name": "Grúa torre", "size": [4, 4], "parts": [
		{"s": "box", "at": [0, 0, 0], "size": [3, 1, 3], "c": "hormigon"},
		{"s": "box", "at": [0, 1, 0], "size": [1.4, 24, 1.4], "c": "oxido_claro"},
		{"s": "box", "at": [3, 25, 0], "size": [16, 1, 1.1], "c": "oxido_claro"},
		{"s": "box", "at": [-4, 23.2, 0], "size": [2.2, 1.8, 1.6], "c": "hormigon"},
		{"s": "box", "at": [0, 25, 0], "size": [1.8, 1.8, 1.8], "c": "chapa"},
		{"s": "cone", "at": [0, 26, 0], "size": [0.7, 3.5, 0.1], "c": "oxido_claro", "seg": 4},
		{"s": "cyl", "at": [9, 15, 0], "size": [0.04, 10], "c": "negro", "seg": 4},
		{"s": "box", "at": [9, 14.4, 0], "size": [0.8, 0.6, 0.8], "c": "metal"},
		{"s": "sphere", "at": [10.8, 26.2, 0], "size": [0.2], "c": "luz_roja"},
	]},
	"torre_electrica": {"name": "Torre eléctrica", "size": [4, 4], "parts": [
		{"s": "cone", "at": [0, 0, 0], "size": [2.2, 18, 0.4], "c": "metal", "seg": 4, "ry": 45},
		{"s": "box", "at": [0, 12, 0], "size": [8, 0.4, 0.4], "c": "metal"},
		{"s": "box", "at": [0, 15.5, 0], "size": [6, 0.4, 0.4], "c": "metal"},
		{"s": "sphere", "at": [3.8, 11.6, 0], "size": [0.18], "c": "luz_violeta"},
		{"s": "sphere", "at": [-3.8, 11.6, 0], "size": [0.18], "c": "luz_violeta"},
	]},
	"tuberias": {"name": "Tuberías elevadas", "size": [12, 3], "parts": [
		{"s": "box", "at": [-5, 0, 0], "size": [0.4, 4, 2.4], "c": "metal"},
		{"s": "box", "at": [0, 0, 0], "size": [0.4, 4, 2.4], "c": "metal"},
		{"s": "box", "at": [5, 0, 0], "size": [0.4, 4, 2.4], "c": "metal"},
		{"s": "cyl", "at": [0, 4.45, -0.7], "size": [0.45, 12], "c": "oxido", "rz": 90, "seg": 8},
		{"s": "cyl", "at": [0, 4.35, 0.6], "size": [0.35, 12], "c": "metal", "rz": 90, "seg": 8},
		{"s": "cyl", "at": [0, 3.6, 0], "size": [0.2, 12], "c": "chapa", "rz": 90, "seg": 6},
		{"s": "sphere", "at": [5.3, 4.2, 1.2], "size": [0.12], "c": "luz_lima"},
	]},
	"contenedores": {"name": "Contenedores", "size": [7, 6], "parts": [
		{"s": "box", "at": [0, 0, -1.3], "size": [6, 2.6, 2.4], "c": "contenedor_rojo"},
		{"s": "box", "at": [0, 0, 1.3], "size": [6, 2.6, 2.4], "c": "contenedor_azul"},
		{"s": "box", "at": [0.4, 2.6, 0], "size": [6, 2.6, 2.4], "c": "contenedor_verde", "ry": 8},
	]},
	"farola": {"name": "Farola industrial", "size": [1, 1], "parts": [
		{"s": "cyl", "at": [0, 0, 0], "size": [0.12, 6], "c": "metal", "seg": 6},
		{"s": "box", "at": [0.5, 6, 0], "size": [1.2, 0.15, 0.2], "c": "metal"},
		{"s": "box", "at": [1, 5.75, 0], "size": [0.5, 0.25, 0.35], "c": "chapa"},
		{"s": "box", "at": [1, 5.7, 0], "size": [0.4, 0.06, 0.28], "c": "luz_lima"},
	]},
	"muro_roto": {"name": "Muro roto", "size": [6, 1], "parts": [
		{"s": "box", "at": [-2.2, 0, 0], "size": [1.6, 4, 0.5], "c": "hormigon"},
		{"s": "box", "at": [-0.6, 0, 0], "size": [1.6, 2.6, 0.5], "c": "hormigon"},
		{"s": "box", "at": [1.0, 1.7, 0], "size": [1.6, 3.4, 0.5], "c": "hormigon", "rz": -4},
		{"s": "box", "at": [2.4, 0.5, 0.2], "size": [1.2, 1.2, 0.5], "c": "hormigon_claro", "rz": 12},
		{"s": "cyl", "at": [-1.4, 2.3, 0], "size": [0.05, 4.6], "c": "oxido", "seg": 4, "rz": 6},
	]},
	"cascotes": {"name": "Cascotes", "size": [3, 3], "parts": [
		{"s": "box", "at": [0, 0, 0], "size": [1.2, 0.6, 0.9], "c": "hormigon", "ry": 20},
		{"s": "box", "at": [0.9, 0.15, 0.6], "size": [0.8, 0.4, 0.7], "c": "hormigon_claro", "ry": -35, "rz": 10},
		{"s": "box", "at": [-0.8, 0, 0.5], "size": [0.6, 0.5, 0.6], "c": "hormigon", "ry": 50},
		{"s": "box", "at": [-0.3, 0, -0.9], "size": [1.4, 0.25, 0.4], "c": "oxido", "ry": 70},
	]},
}


## Nombre legible de un decorado (o el de su archivo si es un modelo propio).
static func name_of(id: String) -> String:
	if MODELS.has(id):
		return MODELS[id].name
	return id.get_file().get_basename()


## Huella [ancho, fondo] en m (1 × 1 si no se sabe).
static func size_of(id: String) -> Vector2:
	var s: Array = MODELS.get(id, {}).get("size", [1, 1])
	return Vector2(s[0], s[1])
