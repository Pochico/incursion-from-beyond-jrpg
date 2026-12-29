class_name Idioma
extends RefCounted
## Idioma del juego. El texto original es el español: es la clave de las
## traducciones (src/data/traducciones/<idioma>.po, las genera
## tools/traduccion/traducir.py). Los diálogos los traduce Dialogue Manager con el
## contexto «dialogue»; los Label y Button, Godot; lo que se dibuja a mano o se
## compone con formato pasa por `t` y `f`.

const AJUSTES := "user://ajustes.cfg"
const ORIGINAL := "es"
const NOMBRES := {
	"es": "Español", "en": "English", "fr": "Français", "de": "Deutsch", "it": "Italiano",
	"pt": "Português", "pt_BR": "Português (Brasil)", "ca": "Català", "eu": "Euskara",
	"gl": "Galego", "ja": "日本語",
}


## Traduce un texto de la interfaz (el mismo texto si no hay traducción).
static func t(texto: String) -> String:
	if texto.is_empty():
		return texto
	return String(TranslationServer.translate(texto))


## `t(formato) % valores`, traduciendo también los textos que se meten dentro
## (nombres de habilidades, objetos, sitios...).
static func f(formato: String, valores: Variant) -> String:
	var v: Variant = valores
	if v is Array:
		v = (v as Array).map(func(e: Variant) -> Variant: return t(e) if e is String else e)
	elif v is String:
		v = t(v)
	return t(formato) % v


## Nombres unidos como en una frase: «Kenji», «Kenji y Rika», «Kenji, Rika y Yuna»
## (la «y» sale del idioma del juego).
static func lista(nombres: Array) -> String:
	if nombres.size() <= 1:
		return "".join(nombres)
	return t("%s y %s") % [", ".join(nombres.slice(0, -1)), nombres.back()]


## Idiomas con traducción cargada, con el original primero.
static func disponibles() -> Array[String]:
	var out: Array[String] = [ORIGINAL]
	for loc: String in TranslationServer.get_loaded_locales():
		if not loc in out:
			out.append(loc)
	return out


static func actual() -> String:
	var loc := TranslationServer.get_locale()
	for d: String in disponibles():
		if loc == d or loc.begins_with(d + "_"):
			return d
	return ORIGINAL


static func nombre(loc: String) -> String:
	return NOMBRES.get(loc, loc)


static func cambiar(loc: String) -> void:
	TranslationServer.set_locale(loc)
	var cfg := ConfigFile.new()
	cfg.load(AJUSTES)
	cfg.set_value("juego", "idioma", loc)
	cfg.save(AJUSTES)


## El siguiente de la lista (para el botón de Opciones).
static func siguiente() -> String:
	var lista := disponibles()
	var loc: String = lista[(lista.find(actual()) + 1) % lista.size()]
	cambiar(loc)
	return loc


## Al arrancar: el idioma elegido en Opciones o, si no hay, el del sistema si
## está traducido; si no, el original.
static func aplicar_guardado() -> void:
	var cfg := ConfigFile.new()
	var elegido := ""
	if cfg.load(AJUSTES) == OK:
		elegido = str(cfg.get_value("juego", "idioma", ""))
	if elegido != "" and elegido in disponibles():
		TranslationServer.set_locale(elegido)
	elif actual() == ORIGINAL:
		TranslationServer.set_locale(ORIGINAL)
