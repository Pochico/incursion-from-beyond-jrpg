#!/usr/bin/env python3
"""Traduce los textos nuevos del juego (diálogos e interfaz) con la API de Claude.

Qué hace, en orden:
1. Saca todas las frases traducibles:
   - diálogos: con Godot y el compilador de Dialogue Manager
     (extraer_dialogos.gd), así la clave es justo la que busca el juego;
   - interfaz: textos entre comillas de los .gd y .tscn de src/ (sin las
     herramientas), filtrando ids, rutas y mensajes de depuración.
2. Para cada idioma de config.json, compara con src/data/traducciones/<idioma>.po
   y se queda solo con las frases que faltan (las cambiadas cuentan como nuevas,
   porque la clave es el texto en español). Reutiliza traducciones ya hechas del
   mismo texto en otro contexto.
3. Traduce lo que falta al menor coste posible:
   - elige el modelo más barato de config.json que esté disponible para la
     clave (lista de modelos de la API) y solo pasa al siguiente, más caro, las
     frases que el barato no deja bien (marcas cambiadas, respuesta incompleta);
   - frases agrupadas (frases_por_peticion) con instrucciones fijas en caché;
   - con muchas frases (lote_a_partir_de), API de lotes: mitad de precio;
   - pensamiento al mínimo (effort «low») y salida JSON estructurada sin adornos.
4. Escribe los .po (orden estable, sin números de línea: diffs pequeños) y los
   registra en project.godot.

Uso:
  tools/traduccion/traducir.sh                 traduce lo que falte
  tools/traduccion/traducir.sh --comprobar     solo cuenta lo que falta (sin API)
  tools/traduccion/traducir.sh --estimar       coste estimado por modelo (sin API)
  tools/traduccion/traducir.sh --simular       «traduce» sin API (para probar)
Opciones: --idiomas en,fr  --modo auto|directo|lote  --modelo <id>
          --max-frases N  --espera MINUTOS  --dialogos archivo.json
Credenciales: ANTHROPIC_API_KEY (o un perfil de «ant auth login»).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
AQUI = RAIZ / "tools" / "traduccion"
SALIDA = RAIZ / "src" / "data" / "traducciones"
RES_SALIDA = "res://src/data/traducciones/"
CTX_DIALOGO = "dialogue"  # contexto con el que Dialogue Manager llama a tr()

# --- Extracción de la interfaz ---------------------------------------------

CARPETAS_FUERA = ("src/tools/",)
LLAMADAS_FUERA = re.compile(
	r"\b(push_error|push_warning|printerr|print|print_debug|print_rich|assert|preload|load"
	r"|get_node|get_node_or_null|has_node|emit_signal|has_method|is_action_pressed"
	r"|is_action_just_pressed|is_action_just_released|get_setting|set_setting)\s*\(")
LITERAL = re.compile(r'(?<![&^\w])"((?:[^"\\\n]|\\.)*)"')
TSCN_TEXTO = re.compile(r'^(?:text|placeholder_text|tooltip_text|title|label|description) = "((?:[^"\\]|\\.)*)"\s*$')
LETRA = re.compile(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]")
ESCAPES = {"n": "\n", "t": "\t", '"': '"', "\\": "\\", "'": "'", "r": "\r"}


def _quitar_comentario(linea: str) -> str:
	"""Corta el comentario «#» que no esté dentro de unas comillas."""
	dentro = False
	i = 0
	while i < len(linea):
		c = linea[i]
		if c == "\\" and dentro:
			i += 2
			continue
		if c == '"':
			dentro = not dentro
		elif c == "#" and not dentro:
			return linea[:i]
		i += 1
	return linea


def _desescapar(s: str) -> str:
	return re.sub(r"\\u([0-9a-fA-F]{4})|\\(.)",
			lambda m: chr(int(m.group(1), 16)) if m.group(1) else ESCAPES.get(m.group(2), m.group(0)), s)


def es_texto_visible(s: str) -> bool:
	"""¿Parece un texto que ve el jugador (y no un id, una ruta o un color)?"""
	if not LETRA.search(s):
		return False
	if "://" in s or re.search(r"\.(png|webp|jpg|svg|ogg|mp3|wav|tscn|tres|gd|json|glb|dialogue|cfg|po|ttf|otf)\b", s):
		return False
	if re.fullmatch(r"#?[0-9a-fA-F]{6,8}", s):
		return False
	if re.fullmatch(r"[a-z0-9_./:%\-]+", s):  # ids, acciones, claves
		return False
	if re.fullmatch(r"[A-Za-z0-9_]+", s) and "_" in s:  # CONSTANTES_ID
		return False
	if re.fullmatch(r"[A-Z][a-z]+(?:[A-Z][A-Za-z0-9]*)+", s):  # NombresDeClase o nodos
		return False
	limpio = re.sub(r"\[[^\]]*\]|%[-+0-9.]*[sdfxXc]|\{[^}]*\}", "", s)
	if re.fullmatch(r"%s \w %s", s):  # «%s y %s» (Idioma.lista)
		return True
	return len(LETRA.findall(limpio)) >= 2  # «N», «M»: teclas y direcciones


def extraer_interfaz() -> list[dict]:
	vistos: set[str] = set()
	salida: list[dict] = []
	archivos = sorted(p for ext in ("*.gd", "*.tscn") for p in (RAIZ / "src").rglob(ext))
	for ruta in archivos:
		rel = ruta.relative_to(RAIZ).as_posix()
		if rel.startswith(CARPETAS_FUERA):
			continue
		for linea in ruta.read_text(encoding="utf-8").splitlines():
			textos: list[str] = []
			if ruta.suffix == ".tscn":
				m = TSCN_TEXTO.match(linea)
				if m:
					textos.append(m.group(1))
			else:
				codigo = _quitar_comentario(linea)
				if not codigo.strip() or LLAMADAS_FUERA.search(codigo):
					continue
				textos = LITERAL.findall(codigo)
			# En una línea que ya pasa por Idioma, también palabras sueltas en
			# minúscula («abierta», «lucha»): son valores que se meten en un formato.
			relajado = "Idioma." in linea
			for crudo in textos:
				texto = _desescapar(crudo)
				suelta = relajado and re.fullmatch(r"[a-záéíóúüñ]{4,}", texto) is not None
				if texto in vistos or not (suelta or es_texto_visible(texto)):
					continue
				vistos.add(texto)
				salida.append({"texto": texto, "archivo": rel.removeprefix("src/"), "quien": ""})
	return salida


def extraer_dialogos(desde: str | None) -> list[dict]:
	if desde:
		return json.loads(Path(desde).read_text(encoding="utf-8"))
	godot = os.environ.get("GODOT", "godot")
	with tempfile.TemporaryDirectory() as tmp:
		out = Path(tmp) / "dialogos.json"
		subprocess.run([godot, "--headless", "--path", str(RAIZ), "--script",
				"tools/traduccion/extraer_dialogos.gd", "--", str(out)],
				check=True, stdout=subprocess.DEVNULL, timeout=600)
		return json.loads(out.read_text(encoding="utf-8"))


# --- Archivos .po -------------------------------------------------------------

def _po_esc(s: str) -> str:
	return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


def _po_desesc(s: str) -> str:
	return re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def leer_po(ruta: Path) -> dict[tuple[str, str], str]:
	"""(contexto, texto en español) -> traducción."""
	if not ruta.exists():
		return {}
	entradas: dict[tuple[str, str], str] = {}
	actual = {"msgctxt": "", "msgid": None, "msgstr": None}
	campo = None

	def cerrar() -> None:
		if actual["msgid"] and actual["msgstr"]:
			entradas[(actual["msgctxt"], actual["msgid"])] = actual["msgstr"]
		actual.update(msgctxt="", msgid=None, msgstr=None)

	for linea in ruta.read_text(encoding="utf-8").splitlines() + [""]:
		linea = linea.strip()
		m = re.match(r'^(msgctxt|msgid|msgstr) "(.*)"$', linea)
		if m:
			if m.group(1) in ("msgctxt", "msgid") and actual["msgstr"] is not None:
				cerrar()
			campo = m.group(1)
			actual[campo] = _po_desesc(m.group(2))
		elif linea.startswith('"') and campo:
			actual[campo] = (actual[campo] or "") + _po_desesc(linea[1:-1])
		elif not linea:
			if actual["msgstr"] is not None:
				cerrar()
			campo = None
	return entradas


def escribir_po(ruta: Path, idioma: str, frases: list[dict], hechas: dict[tuple[str, str], str]) -> int:
	partes = [
		'msgid ""\nmsgstr ""\n'
		'"Content-Type: text/plain; charset=UTF-8\\n"\n'
		f'"Language: {idioma}\\n"\n'
		'"X-Generator: tools/traduccion/traducir.py\\n"\n'
	]
	n = 0
	for f in frases:
		clave = (f["ctx"], f["texto"])
		if clave not in hechas:
			continue
		bloque = f"#: {f['archivo']}\n"
		if f.get("quien"):
			bloque += f"#. {f['quien']}\n"
		if f["ctx"]:
			bloque += f'msgctxt "{_po_esc(f["ctx"])}"\n'
		bloque += f'msgid "{_po_esc(f["texto"])}"\nmsgstr "{_po_esc(hechas[clave])}"\n'
		partes.append(bloque)
		n += 1
	ruta.parent.mkdir(parents=True, exist_ok=True)
	ruta.write_text("\n".join(partes), encoding="utf-8")
	return n


def registrar_en_proyecto(idiomas: list[str]) -> None:
	"""Pone los .po que existan en internationalization/locale/translations."""
	proyecto = RAIZ / "project.godot"
	texto = proyecto.read_text(encoding="utf-8")
	rutas = [f"{RES_SALIDA}{i}.po" for i in sorted(idiomas) if (SALIDA / f"{i}.po").exists()]
	if not rutas:
		return
	linea = "locale/translations=PackedStringArray(" + ", ".join(f'"{r}"' for r in rutas) + ")"
	if re.search(r"^locale/translations=.*$", texto, flags=re.M):
		texto = re.sub(r"^locale/translations=.*$", lambda _: linea, texto, flags=re.M)
	else:
		texto = re.sub(r"^(locale/fallback=.*)$", lambda m: m.group(1) + "\n" + linea, texto, count=1, flags=re.M)
	proyecto.write_text(texto, encoding="utf-8")


# --- Comprobación de marcas ---------------------------------------------------

MARCAS = re.compile(
	r"\{\{.*?\}\}"                       # {{expresiones}} de Dialogue Manager
	r"|\{[A-Za-z_][A-Za-z0-9_]*\}"       # {marcas} de String.format
	r"|%[-+0-9.]*[sdfxXc]"               # %s %d %0.1f
	r"|\[/?(?:if|elif|else)\b[^\]]*\]"   # condiciones en línea
	r"|\[/?(?:b|i|u|s|color|wave|shake|rainbow|tornado|fade|pulse|font_size|font|center|right"
	r"|url|img|code|speed|wait|next|signal|do|set|ID)(?:[= ][^\]]*)?\]")


# Concordancia de género (Story.g, speaker_g, anec_g): cada idioma pone las suyas
# («-a»/«-o» en español, «her»/«him» o ninguna en inglés), así que no cuentan como
# marcas, pero tienen que estar bien escritas.
GENERO = re.compile(r'\{\{Story\.(?:g|speaker_g|anec_g)\((?:\s*(?:"[^"{}]*"|[\w.]+\([^(){}]*\))\s*,)?\s*"[^"{}]*"\s*,\s*"[^"{}]*"\s*\)\}\}')


def marcas(s: str) -> list[str]:
	s = GENERO.sub("", s)
	return sorted(MARCAS.findall(s)) + [f"[[{s.count('[[')}", f"]]{s.count(']]')}", f"|{s.count('|')}"]


def traduccion_valida(origen: str, destino: object) -> bool:
	return isinstance(destino, str) and destino.strip() != "" and marcas(origen) == marcas(destino)


# --- Llamadas a Claude --------------------------------------------------------

ESQUEMA = {
	"type": "object",
	"properties": {"traducciones": {"type": "array", "items": {"type": "string"}}},
	"required": ["traducciones"],
	"additionalProperties": False,
}


def instrucciones(idioma: str, nombre: str, glosario: dict) -> str:
	# Fijas para cada idioma (sin fechas ni nada variable): así quedan en caché.
	return f"""Traduces un videojuego del español de España al {nombre} (código {idioma}).

El juego: JRPG con novela visual ambientado en Leganés (Madrid), en un presente
ligeramente futurista. El protagonista es Ren, estudiante de bachillerato; sus
amigos tienen nombres japoneses. Tono cotidiano, con humor y jerga juvenil de
barrio. Las frases son cortas y suenan habladas.

Reglas:
- Traduce como lo haría una buena localización profesional: natural, con el mismo
  registro y la misma longitud aproximada. La jerga, por jerga equivalente.
- No traduzcas nombres de personas (japoneses) ni de sitios reales de Leganés.
- Copia sin cambiar: {{{{expresiones}}}}, {{marcas}}, %s %d %0.1f, etiquetas entre
  corchetes ([b], [/b], [color=...], [wave ...], [if ...], [else], [/if], [wait=...]),
  y los saltos de línea. En [[opción a|opción b]] traduce cada opción y deja
  [[, | y ]].
- Si una frase no se traduce (un nombre, una sigla), devuélvela igual.
- «q» dice quién habla, para el tono; no lo traduzcas ni lo incluyas.

Glosario:
{json.dumps(glosario, ensure_ascii=False, indent=1, sort_keys=True)}

Entrada: {{"frases": [{{"t": texto, "q": quién}} ...]}}.
Salida: {{"traducciones": [...]}} con una traducción por frase, mismo orden y
mismo número de elementos. Nada más."""


def _peticion(modelo: str, sistema: str, grupo: list[dict]) -> dict:
	frases = [{"t": f["texto"], **({"q": f["quien"]} if f.get("quien") else {})} for f in grupo]
	return {
		"model": modelo,
		"max_tokens": 16000,
		"system": [{"type": "text", "text": sistema, "cache_control": {"type": "ephemeral"}}],
		"thinking": {"type": "adaptive"},
		"output_config": {"effort": "low", "format": {"type": "json_schema", "schema": ESQUEMA}},
		"messages": [{"role": "user", "content": json.dumps({"frases": frases}, ensure_ascii=False)}],
	}


def _leer_respuesta(msg, grupo: list[dict]) -> tuple[dict[int, str], list[dict]]:
	"""Índice -> traducción válida; y las frases que hay que repetir."""
	if msg.stop_reason != "end_turn":
		return {}, grupo
	texto = next((b.text for b in msg.content if b.type == "text"), "")
	try:
		lista = json.loads(texto)["traducciones"]
	except (json.JSONDecodeError, KeyError, TypeError):
		return {}, grupo
	if len(lista) != len(grupo):
		return {}, grupo
	buenas, malas = {}, []
	for i, (f, t) in enumerate(zip(grupo, lista)):
		if traduccion_valida(f["texto"], t):
			# Los espacios de los bordes («Mañana ») los pone el código: se respetan.
			origen = f["texto"]
			buenas[i] = origen[:len(origen) - len(origen.lstrip())] + t.strip() + origen[len(origen.rstrip()):]
		else:
			malas.append(f)
	return buenas, malas


class Gasto:
	def __init__(self) -> None:
		self.dolares = 0.0
		self.tokens = {"entrada": 0, "cache_escrita": 0, "cache_leida": 0, "salida": 0}

	def sumar(self, uso, modelo: dict, lote: bool) -> None:
		e = uso.input_tokens or 0
		w = getattr(uso, "cache_creation_input_tokens", 0) or 0
		r = getattr(uso, "cache_read_input_tokens", 0) or 0
		s = uso.output_tokens or 0
		for k, v in zip(self.tokens, (e, w, r, s)):
			self.tokens[k] += v
		precio = (e * modelo["entrada"] + w * modelo["entrada"] * 1.25 + r * modelo["entrada"] * 0.1
				+ s * modelo["salida"]) / 1e6
		self.dolares += precio * (0.5 if lote else 1.0)


def elegir_modelos(cliente, config: dict, forzado: str | None) -> list[dict]:
	"""Escalera de modelos, del más barato al más caro, entre los disponibles."""
	import anthropic
	todos = sorted(config["modelos"], key=lambda m: m["entrada"] + m["salida"])
	if forzado:
		return [next((m for m in todos if m["id"] == forzado), {"id": forzado, "entrada": 0, "salida": 0})]
	try:
		disponibles = {m.id for m in cliente.models.list(limit=1000)}
		todos = [m for m in todos if m["id"] in disponibles] or todos
	except anthropic.APIError as e:
		print(f"  (no se pudo listar los modelos: {e}; se prueba con la lista de config.json)")
	return todos


def traducir_directo(cliente, modelo: dict, sistema: str, grupos: list[list[dict]], gasto: Gasto, al_avanzar) -> list[dict]:
	import anthropic
	pendientes: list[dict] = []
	for n, grupo in enumerate(grupos, 1):
		try:
			msg = cliente.messages.create(**_peticion(modelo["id"], sistema, grupo))
		except anthropic.BadRequestError as e:
			print(f"  petición rechazada ({e.message}); se pasa al siguiente modelo")
			pendientes.extend(grupo)
			continue
		except anthropic.APIStatusError as e:
			print(f"  error de la API ({e.status_code}); se repetirá en la próxima pasada")
			pendientes.extend(grupo)
			continue
		except anthropic.APIConnectionError:
			print("  sin conexión con la API; se repetirá en la próxima pasada")
			pendientes.extend(grupo)
			continue
		gasto.sumar(msg.usage, modelo, lote=False)
		buenas, malas = _leer_respuesta(msg, grupo)
		al_avanzar({grupo[i]["clave"]: t for i, t in buenas.items()})
		pendientes.extend(malas)
		print(f"  {modelo['id']}: grupo {n}/{len(grupos)}, {len(buenas)} bien, {len(malas)} para repetir")
	return pendientes


def traducir_en_lote(cliente, modelo: dict, sistema: str, grupos: list[list[dict]], gasto: Gasto, al_avanzar, espera_min: int) -> list[dict]:
	lote = cliente.messages.batches.create(requests=[
		{"custom_id": f"g{n}", "params": _peticion(modelo["id"], sistema, g)} for n, g in enumerate(grupos)
	])
	print(f"  lote {lote.id} con {len(grupos)} peticiones a {modelo['id']} (mitad de precio); esperando...")
	limite = time.time() + espera_min * 60
	while True:
		lote = cliente.messages.batches.retrieve(lote.id)
		if lote.processing_status == "ended":
			break
		if time.time() > limite:
			cliente.messages.batches.cancel(lote.id)
			print("  el lote tarda demasiado: cancelado; se repetirá en la próxima pasada")
			return [f for g in grupos for f in g]
		time.sleep(30)
	pendientes: list[dict] = []
	hechos: set[str] = set()
	for r in cliente.messages.batches.results(lote.id):
		grupo = grupos[int(r.custom_id[1:])]
		hechos.add(r.custom_id)
		if r.result.type != "succeeded":
			pendientes.extend(grupo)
			continue
		gasto.sumar(r.result.message.usage, modelo, lote=True)
		buenas, malas = _leer_respuesta(r.result.message, grupo)
		al_avanzar({grupo[i]["clave"]: t for i, t in buenas.items()})
		pendientes.extend(malas)
	for n, g in enumerate(grupos):
		if f"g{n}" not in hechos:
			pendientes.extend(g)
	return pendientes


# --- Traducción a mano (sin API) ----------------------------------------------

def _linea(s: str) -> str:
	return s.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t")


def _deslinea(s: str) -> str:
	return re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def exportar_a_mano(ruta: Path, pendientes: list[dict]) -> None:
	"""Lo que falta, una frase por línea, para traducirlo fuera (n, quién, texto)."""
	ruta.write_text("".join(f"{n}\t{f.get('quien', '')}\t{_linea(f['texto'])}\n"
			for n, f in enumerate(pendientes)), encoding="utf-8")
	print(f"  exportadas {len(pendientes)} frases a {ruta}")


def importar_a_mano(ruta: Path) -> dict[str, str]:
	"""Lee «n<TAB>traducción» (ruta) contra su exportación (ruta sin .hecho)."""
	origen = {}
	export = ruta.with_name(ruta.name.replace(".hecho", ""))
	for linea in export.read_text(encoding="utf-8").splitlines():
		n, _, texto = linea.split("\t", 2)
		origen[n] = _deslinea(texto)
	buenas, malas = {}, []
	for linea in ruta.read_text(encoding="utf-8").splitlines():
		if "\t" not in linea:
			continue
		n, t = linea.split("\t", 1)
		texto = origen.get(n.strip())
		if texto is None:
			continue
		t = _deslinea(t)
		if traduccion_valida(texto, t):
			buenas[texto] = texto[:len(texto) - len(texto.lstrip())] + t.strip() + texto[len(texto.rstrip()):]
		else:
			malas.append(n)
	print(f"  importadas {len(buenas)}; con marcas cambiadas (no se guardan): {malas}")
	return buenas


# --- Programa -----------------------------------------------------------------

def _agrupar(frases: list[dict], tam: int) -> list[list[dict]]:
	return [frases[i:i + tam] for i in range(0, len(frases), tam)]


def _estimar_tokens(frases: list[dict]) -> tuple[int, int]:
	caracteres = sum(len(f["texto"]) + len(f.get("quien", "")) + 12 for f in frases)
	entrada = caracteres // 3 + 900 * max(1, len(frases) // 120)
	salida = sum(len(f["texto"]) + 6 for f in frases) // 3
	return entrada, salida


def main() -> int:
	ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	ap.add_argument("--idiomas", help="lista separada por comas (por defecto, las de config.json)")
	ap.add_argument("--modo", choices=("auto", "directo", "lote"), default="auto")
	ap.add_argument("--modelo", help="fuerza un modelo (sin escalera)")
	ap.add_argument("--comprobar", action="store_true", help="solo cuenta lo que falta")
	ap.add_argument("--estimar", action="store_true", help="coste estimado, sin llamar a la API")
	ap.add_argument("--simular", action="store_true", help="«traduce» sin API, para probar el proceso")
	ap.add_argument("--max-frases", type=int, default=0, help="tope de frases por idioma en esta pasada")
	ap.add_argument("--espera", type=int, default=120, help="minutos máximos esperando un lote")
	ap.add_argument("--dialogos", help="JSON ya extraído de los diálogos (sin lanzar Godot)")
	ap.add_argument("--exportar", metavar="ARCHIVO",
			help="traducción a mano: escribe lo que falta («n<TAB>quién<TAB>texto») sin llamar a la API")
	ap.add_argument("--importar", metavar="ARCHIVO",
			help="traducción a mano: lee «n<TAB>traducción» de un archivo hecho con --exportar")
	args = ap.parse_args()

	config = json.loads((AQUI / "config.json").read_text(encoding="utf-8"))
	idiomas = args.idiomas.split(",") if args.idiomas else list(config["idiomas"])

	frases = [{**f, "ctx": CTX_DIALOGO} for f in extraer_dialogos(args.dialogos)]
	frases += [{**f, "ctx": ""} for f in extraer_interfaz()]
	for f in frases:
		f["clave"] = (f["ctx"], f["texto"])
	print(f"Frases traducibles: {len(frases)} ({sum(1 for f in frases if f['ctx'])} de diálogos)")

	hay_pendientes = False
	cliente = None
	gasto = Gasto()
	for idioma in idiomas:
		nombre = config["idiomas"].get(idioma, idioma)
		ruta = SALIDA / f"{idioma}.po"
		hechas = leer_po(ruta)
		# Mismo texto ya traducido en otro contexto: se reutiliza gratis.
		por_texto = {texto: t for (_, texto), t in hechas.items()}
		faltan: list[dict] = []
		for f in frases:
			if f["clave"] in hechas:
				continue
			if f["texto"] in por_texto:
				hechas[f["clave"]] = por_texto[f["texto"]]
			else:
				faltan.append(f)
		# Una sola petición por texto repetido entre contextos.
		unicas = list({f["texto"]: f for f in faltan}.values())
		if args.max_frases:
			unicas = unicas[:args.max_frases]
		print(f"[{idioma}] traducidas: {len(hechas)}; faltan: {len(unicas)}")
		hay_pendientes = hay_pendientes or bool(unicas)

		if args.estimar:
			e, s = _estimar_tokens(unicas)
			print(f"  ~{e} tokens de entrada y ~{s} de salida (sin contar pensamiento):")
			for m in sorted(config["modelos"], key=lambda m: m["entrada"] + m["salida"]):
				d = (e * m["entrada"] + s * m["salida"]) / 1e6
				print(f"    {m['id']}: ~{d:.3f} $ directo, ~{d / 2:.3f} $ en lote")
			continue
		if args.exportar:
			exportar_a_mano(Path(args.exportar), unicas)
			continue
		if args.importar:
			nuevas = importar_a_mano(Path(args.importar))
			for f in frases:
				if f["texto"] in nuevas:
					hechas[f["clave"]] = nuevas[f["texto"]]
			escribir_po(ruta, idioma, frases, hechas)
			continue
		if args.comprobar or not unicas:
			if not args.comprobar:
				escribir_po(ruta, idioma, frases, hechas)
			continue

		def al_avanzar(nuevas: dict, _hechas=hechas, _ruta=ruta, _idioma=idioma) -> None:
			for (ctx, texto), t in nuevas.items():
				for f in frases:  # todas las apariciones del mismo texto
					if f["texto"] == texto:
						_hechas[f["clave"]] = t
			escribir_po(_ruta, _idioma, frases, _hechas)

		if args.simular:
			al_avanzar({f["clave"]: f"‹{idioma}› {f['texto']}" for f in unicas})
			continue

		import anthropic
		cliente = cliente or anthropic.Anthropic()
		sistema = instrucciones(idioma, nombre, config["glosario"])
		pendientes = unicas
		for modelo in elegir_modelos(cliente, config, args.modelo):
			if not pendientes:
				break
			grupos = _agrupar(pendientes, config["frases_por_peticion"])
			en_lote = args.modo == "lote" or (args.modo == "auto" and len(pendientes) >= config["lote_a_partir_de"])
			if en_lote:
				pendientes = traducir_en_lote(cliente, modelo, sistema, grupos, gasto, al_avanzar, args.espera)
			else:
				pendientes = traducir_directo(cliente, modelo, sistema, grupos, gasto, al_avanzar)
		if pendientes:
			print(f"  [{idioma}] quedan {len(pendientes)} sin traducir; se reintentarán en la próxima pasada")
		escribir_po(ruta, idioma, frases, hechas)

	if args.comprobar:
		return 1 if hay_pendientes else 0
	if not args.estimar:
		registrar_en_proyecto(idiomas)
	if cliente:
		t = gasto.tokens
		print(f"Gasto: {gasto.dolares:.4f} $ (entrada {t['entrada']}, caché escrita {t['cache_escrita']}, "
				f"caché leída {t['cache_leida']}, salida {t['salida']} tokens)")
	return 0


if __name__ == "__main__":
	sys.exit(main())
