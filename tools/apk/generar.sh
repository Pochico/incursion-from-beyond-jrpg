#!/usr/bin/env bash
# Genera la APK de pruebas con lo último de main, sin tocar tu copia de trabajo:
# en una copia aparte de la rama pruebas-movil fusiona origin/main, importa,
# exporta (preset «Android»), comprueba la firma y el contenido y deja la APK
# donde digas. La APK NO se sube al repositorio.
#
# Uso: tools/apk/generar.sh [DESTINO.apk] [--subir-rama]
#   --subir-rama   sube también la fusión de main en pruebas-movil
# Necesita:
#   GODOT                              ruta a Godot 4.7 (o «godot» en el PATH)
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD   el almacén de claves
#   apksigner en el PATH (o APKSIGNER=/ruta/a/apksigner)
#   las plantillas de exportación de Godot 4.7 instaladas
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
DEST="${1:-$PWD/build/incursion.apk}"
[ "$DEST" = "--subir-rama" ] && DEST="$PWD/build/incursion.apk"
SUBIR=""; for a in "$@"; do [ "$a" = "--subir-rama" ] && SUBIR=1; done
GODOT="${GODOT:-godot}"
APKSIGNER="${APKSIGNER:-apksigner}"
for v in GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD; do
	[ -n "${!v:-}" ] || { echo "Falta la variable $v (firma de la APK)."; exit 1; }
done
command -v "$GODOT" >/dev/null || [ -x "$GODOT" ] || { echo "No encuentro Godot: GODOT=/ruta/a/godot"; exit 1; }

WT=$(mktemp -d)
trap 'git worktree remove --force "$WT" >/dev/null 2>&1 || rm -rf "$WT"' EXIT
git fetch -q origin main pruebas-movil
git worktree add -q -f "$WT" -B pruebas-movil origin/pruebas-movil
(
	cd "$WT"
	git merge -q origin/main -m "Fusiona main en pruebas-movil [contexto-ok]" || {
		# Los .import de texturas chocan a veces (ETC2 en la rama): manda main y se reimporta.
		for f in $(git diff --name-only --diff-filter=U); do
			case "$f" in *.import) git checkout --theirs -- "$f"; git add "$f" ;; *) echo "Conflicto en $f: resuélvelo a mano."; exit 1 ;; esac
		done
		git commit -q --no-edit
	}
	echo "Importando (dos pasadas)…"
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
	if [ -n "$(git status --porcelain -- '*.import')" ]; then
		git add -A -- '*.import' && git commit -q -m "Reimportado para móvil [contexto-ok]"
	fi
	echo "Exportando…"
	mkdir -p build/android
	"$GODOT" --headless --path . --export-release "Android" build/android/incursion.apk 2>&1 | grep -iE "error" | grep -v JAVA || true
	APK=build/android/incursion.apk
	[ -s "$APK" ] || { echo "No se ha generado la APK."; exit 1; }
	"$APKSIGNER" verify "$APK" || { echo "La firma no es válida."; exit 1; }
	esperados=$(ls src/dialogue/*.dialogue | wc -l | tr -d ' ')
	dentro=$(unzip -l "$APK" | grep -c "\.dialogue$" || true)
	[ "$dentro" -ge "$esperados" ] || { echo "Faltan diálogos en la APK ($dentro de $esperados)."; exit 1; }
	partidas=$(unzip -l "$APK" | grep -c "partidas_prueba/.*\.json" || true)
	mkdir -p "$(dirname "$DEST")"
	cp "$APK" "$DEST"
	echo "APK lista: $DEST ($(du -h "$DEST" | cut -f1)) · firmada · $dentro diálogos · $partidas partidas de prueba"
	if [ -n "$SUBIR" ]; then git push -q origin pruebas-movil && echo "Rama pruebas-movil subida."; fi
)
