#!/usr/bin/env bash
# Quita del historial de TODAS las ramas y etiquetas una ruta que pesa mucho y no
# debería estar (por defecto, el juego web de pruebas: docs/pruebas/web/, ~85 MB
# por exportación). Reescribe el historial: hay que forzar la subida y, después,
# poner al día cada copia local (ver el final).
#
# Uso (desde cualquier carpeta, en el Mac):
#   brew install git-filter-repo        # una vez
#   tools/git/limpiar_historial.sh [ruta]          # prepara y enseña qué hará
#   tools/git/limpiar_historial.sh [ruta] --subir  # además, fuerza la subida
#
# Antes de subir: que nadie (ni los editores web) esté guardando en ese momento.
set -euo pipefail
RUTA="${1:-docs/pruebas/web}"
SUBIR="${2:-}"
[ "$RUTA" = "--subir" ] && { RUTA="docs/pruebas/web"; SUBIR="--subir"; }
REPO="https://github.com/Pochico/incursion-from-beyond-jrpg.git"
command -v git-filter-repo >/dev/null || { echo "Falta git-filter-repo: brew install git-filter-repo"; exit 1; }
TMP=$(mktemp -d)
echo "Copia espejo en $TMP/limpio.git…"
git clone -q --mirror "$REPO" "$TMP/limpio.git"
cd "$TMP/limpio.git"
git for-each-ref --format="%(objectname) %(refname)" refs/heads refs/tags > ../antes.txt
echo "Tamaño antes: $(du -sh . | cut -f1)"
git filter-repo --path "$RUTA" --invert-paths --force
git gc -q --prune=now
echo "Tamaño después: $(du -sh . | cut -f1)"
if [ "$SUBIR" != "--subir" ]; then
	echo "Listo para subir. Vuelve a lanzarlo con --subir para forzar la subida."
	exit 0
fi
# Solo si nadie ha subido nada desde la copia (si no, la subida se rechaza).
args=()
while read -r old ref; do args+=("--force-with-lease=$ref:$old"); done < ../antes.txt
git push "${args[@]}" "$REPO" 'refs/heads/*:refs/heads/*' 'refs/tags/*:refs/tags/*'
cat <<MSG

Hecho. En cada copia local del proyecto (sin cambios pendientes):
  git fetch origin --prune --force
  git checkout main && git reset --hard origin/main
  (y lo mismo en otras ramas que tengas: git checkout <rama> && git reset --hard origin/<rama>)
Si tenías commits sin subir, guárdalos antes (git format-patch) y vuelve a aplicarlos.
MSG
