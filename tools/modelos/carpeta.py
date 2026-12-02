#!/usr/bin/env python3
"""Carpeta de modelos 3D fuera del historial de git (GitHub Releases).

Cada categoría es una «release» del repositorio con los .glb como archivos
adjuntos: no pesan en el repositorio (un clon no los descarga) y se ven, se
suben y se bajan desde la web o la app de GitHub.

    modelos-enemigos    enemigo-<naturaleza>-<nombre>.glb   (p. ej. enemigo-mecanico-torreta.glb)
    modelos-objetos     objeto-<nombre>.glb
    modelos-personajes  personaje-<nombre>.glb
    modelos-escenarios  escenario-<nombre>.glb
    modelos-otros       otro-<nombre>.glb

Lo lanza .github/workflows/modelos.yml (necesita `gh` con GH_TOKEN y permiso
contents: write). Hace tres cosas:
  1. Crea las carpetas que falten.
  2. Copia los modelos del juego (assets/models/enemies/) con su nombre ordenado.
  3. Renombra lo que hayas subido a mano: minúsculas, sin tildes ni espacios y
     con el prefijo de la carpeta («Torreta Final (2).GLB» → «enemigo-torreta-final-2.glb»).
     En enemigos, si el nombre es el de una criatura del juego, le añade su naturaleza.
     Un prefijo mal escrito («enemig-», «objet-») se corrige.
     Si lo subido se llama igual que un modelo del juego (paso 2), se borra: en la
     carpeta queda solo el del juego (con esqueleto e idle). Para cambiar un modelo
     del juego, pásalo por tools/modelos/reducir_glb.py y tools/modelos/idle/.
  4. Rehace la descripción de cada carpeta: lista con tamaño y enlace de descarga.
"""
import json
import os
import re
import subprocess
import sys
import unicodedata
from pathlib import Path

REPO = os.environ.get("GITHUB_REPOSITORY", "Pochico/incursion-from-beyond-jrpg")
ROOT = Path(__file__).resolve().parents[2]

FOLDERS = {
    "modelos-enemigos": ("Modelos · Enemigos", "enemigo", "Criaturas. Nombre: enemigo-<naturaleza>-<nombre>.glb (bio, mecanico, digital, psiquico, arq)."),
    "modelos-objetos": ("Modelos · Objetos", "objeto", "Objetos que se cogen o se usan (pochicola, granada, caja…)."),
    "modelos-personajes": ("Modelos · Personajes", "personaje", "Personajes con nombre (Ren, Kenji, Yuna…)."),
    "modelos-escenarios": ("Modelos · Escenarios", "escenario", "Piezas de mazmorra, muebles, decorados."),
    "modelos-otros": ("Modelos · Otros", "otro", "Lo que no encaja en las demás; muévelo cuando sepas dónde va."),
}
NATURES = {"biological": "bio", "mechanical": "mecanico", "digital": "digital", "psychic": "psiquico", "mystic": "arq"}


def gh(*args: str, check: bool = True) -> str:
    out = subprocess.run(["gh", *args], capture_output=True, text=True)
    if check and out.returncode != 0:
        sys.exit(f"gh {' '.join(args)}\n{out.stderr}")
    return out.stdout


def slug(text: str) -> str:
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    text = re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")
    return text or "modelo"


def enemy_natures() -> dict[str, str]:
    """id de criatura → naturaleza abreviada, leída de character_db.gd."""
    source = (ROOT / "src/data/tablas/character_db.gd").read_text(encoding="utf-8")
    out = {}
    for match in re.finditer(r'^\t"(\w+)": \{(.*?)^\t\}', source, re.S | re.M):
        nature = re.search(r'"nature": *"(\w+)"', match.group(2))
        if nature and nature.group(1) in NATURES:
            out[match.group(1)] = NATURES[nature.group(1)]
    return out


def tidy_name(tag: str, filename: str, natures: dict[str, str]) -> str:
    prefix = FOLDERS[tag][1]
    stem, ext = os.path.splitext(filename)
    ext = ext.lower() or ".glb"
    base = slug(stem)
    while True:   # «enemig-», «enemigo-enemig-»… → «enemigo-»
        first, _, rest = base.partition("-")
        if not (rest and len(first) >= 4 and prefix.startswith(first)):
            break
        base = rest
    if prefix == "enemigo":
        parts = base.split("-")
        if parts[0] not in NATURES.values():
            nature = natures.get(base.replace("-", "_")) or natures.get(parts[0])
            if nature:
                base = f"{nature}-{base}"
    return f"{prefix}-{base}{ext}"


def ensure_folders() -> None:
    existing = {r["tagName"] for r in json.loads(gh("release", "list", "--repo", REPO, "--limit", "100", "--json", "tagName"))}
    for tag, (title, _, text) in FOLDERS.items():
        if tag not in existing:
            gh("release", "create", tag, "--repo", REPO, "--title", title, "--notes", text, "--prerelease", "--latest=false", "--target", "main")
            print("creada", tag)


def assets(tag: str) -> list[dict]:
    return json.loads(gh("api", f"repos/{REPO}/releases/tags/{tag}"))["assets"]


def game_names(natures: dict[str, str]) -> dict[str, set[str]]:
    """Nombre ordenado de cada modelo del juego, por carpeta."""
    out: dict[str, set[str]] = {"modelos-enemigos": set(), "modelos-objetos": set()}
    for path in (ROOT / "assets/models/enemies").glob("*.glb"):
        out["modelos-enemigos"].add(tidy_name("modelos-enemigos", path.name, natures))
    for path in (ROOT / "assets/models/items").glob("*.glb"):
        out["modelos-objetos"].add(tidy_name("modelos-objetos", path.name, natures))
    return out


def sync_game_models(natures: dict[str, str]) -> None:
    """Los modelos que ya usa el juego, con su nombre ordenado."""
    plan = [("modelos-enemigos", p) for p in sorted((ROOT / "assets/models/enemies").glob("*.glb"))]
    plan += [("modelos-objetos", p) for p in sorted((ROOT / "assets/models/items").glob("*.glb"))]
    current = {tag: {a["name"]: a["size"] for a in assets(tag)} for tag in {t for t, _ in plan}}
    for tag, path in plan:
        name = tidy_name(tag, path.name, natures)
        if current[tag].get(name) == path.stat().st_size:
            continue
        tmp = Path(os.environ.get("RUNNER_TEMP", "/tmp")) / name
        tmp.write_bytes(path.read_bytes())
        gh("release", "upload", tag, str(tmp), "--repo", REPO, "--clobber")
        print("subido", tag, name)


def tidy_uploads(natures: dict[str, str], game: dict[str, set[str]]) -> None:
    for tag in FOLDERS:
        taken = {a["name"] for a in assets(tag)}
        for asset in assets(tag):
            name = tidy_name(tag, asset["name"], natures)
            if name == asset["name"]:
                continue
            if name in game.get(tag, set()):
                # Repite un modelo del juego: se queda solo el del juego.
                gh("api", "-X", "DELETE", f"repos/{REPO}/releases/assets/{asset['id']}")
                taken.discard(asset["name"])
                print("borrado", asset["name"], "(ya está", name + ")")
                continue
            stem, ext = os.path.splitext(name)
            n = 2
            while name in taken:
                name = f"{stem}-{n}{ext}"
                n += 1
            gh("api", "-X", "PATCH", f"repos/{REPO}/releases/assets/{asset['id']}", "-f", f"name={name}")
            taken.discard(asset["name"])
            taken.add(name)
            print("renombrado", asset["name"], "→", name)


def describe() -> None:
    for tag, (title, _, text) in FOLDERS.items():
        rows = sorted(assets(tag), key=lambda a: a["name"])
        lines = [text, "", "Se suben con «Edit» (lápiz) → arrastrar o elegir archivos → «Update release».",
                 "Los nombres se ordenan solos (acción «Modelos: carpeta»).", ""]
        if rows:
            lines += ["| Modelo | Tamaño |", "|---|---|"]
            lines += [f"| [{a['name']}]({a['browser_download_url']}) | {a['size'] / 1024:.0f} KB |" for a in rows]
        else:
            lines.append("_Vacía._")
        gh("release", "edit", tag, "--repo", REPO, "--notes", "\n".join(lines))


def main() -> None:
    natures = enemy_natures()
    ensure_folders()
    if "--sin-juego" not in sys.argv:
        sync_game_models(natures)
    tidy_uploads(natures, game_names(natures) if "--sin-juego" not in sys.argv else {})
    describe()


if __name__ == "__main__":
    main()
