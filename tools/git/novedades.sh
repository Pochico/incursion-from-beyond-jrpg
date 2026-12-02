#!/usr/bin/env bash
# Qué se ha subido últimamente: commits con fecha, hora y autor, y las carpetas
# que tocan. Los guardados de los editores web (un commit por guardado) se
# resumen en una línea por archivo.
# Uso: tools/git/novedades.sh ["desde"] [rama]   (por defecto: "24 hours ago", main)
#   ej.: tools/git/novedades.sh "yesterday 18:00"   tools/git/novedades.sh "3 days ago" pruebas-movil
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
DESDE="${1:-24 hours ago}"
RAMA="${2:-main}"
git fetch -q origin "$RAMA" 2>/dev/null || true
REF="origin/$RAMA"
echo "== Commits en $RAMA desde «$DESDE»"
git log "$REF" --since="$DESDE" --date=format:"%d/%m %H:%M" --format="%ad  %an  %s" \
	| grep -vE "^.{0,40}(Diálogos|Mazmorra|Mapa): [^ ]+ \[contexto-ok\]$" || echo "(ninguno aparte de guardados de editores)"
guardados=$(git log "$REF" --since="$DESDE" --format="%s" | grep -cE "^(Diálogos|Mazmorra|Mapa): [^ ]+ \[contexto-ok\]$" || true)
if [ "$guardados" -gt 0 ]; then
	echo
	echo "== Guardados desde los editores web: $guardados"
	git log "$REF" --since="$DESDE" --format="%s" | grep -E "^(Diálogos|Mazmorra|Mapa): " | sed 's/ \[contexto-ok\]//' | sort | uniq -c | sort -rn
fi
primero=$(git log "$REF" --since="$DESDE" --format="%H" | tail -1)
if [ -n "$primero" ]; then
	echo
	echo "== Carpetas tocadas"
	git diff --name-only "$primero^" "$REF" 2>/dev/null | xargs -I{} dirname {} | sort | uniq -c | sort -rn | head -25
fi
