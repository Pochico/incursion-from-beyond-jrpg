#!/usr/bin/env bash
# Todo lo que hay que comprobar antes de dar un cambio por bueno, de una vez:
# importar, arrancar sin errores, las pruebas (tests/) y, si está el editor de
# escenas en local (tools/herramientas/traer.sh), la paridad con el juego.
# Uso: tools/comprobar.sh [N_CASOS_PARIDAD]      (GODOT=/ruta/a/godot si no está en el PATH)
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"
GODOT="${GODOT:-godot}"
export GODOT
fallos=0
log=$(mktemp); trap 'rm -f "$log"' EXIT
echo "1/4 Importar…"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . --import > "$log" 2>&1
if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then grep -E "SCRIPT ERROR|Parse Error" -A2 "$log" | head -20; fallos=$((fallos+1)); else echo "    bien"; fi
echo "2/4 Arrancar…"
"$GODOT" --headless --path . --quit-after 200 > "$log" 2>&1
if grep -q "SCRIPT ERROR" "$log"; then grep "SCRIPT ERROR" -A3 "$log" | head -20; fallos=$((fallos+1)); else echo "    bien"; fi
echo "3/4 Pruebas…"
if tests/ejecutar.sh > "$log" 2>&1; then grep "pruebas:" "$log" | sed 's/^/    /'; else grep -E "FALLA|^\s+- |SCRIPT ERROR|pruebas:" "$log" | head -30; fallos=$((fallos+1)); fi
echo "4/4 Paridad con el editor de escenas…"
if [ -f docs/editor-dialogos/motor.js ]; then
	if tools/editor_dialogos/paridad.sh "${1:-400}" > "$log" 2>&1 && grep -q "diferencias: 0" "$log"; then tail -1 "$log" | sed 's/^/    /'; else tail -5 "$log"; fallos=$((fallos+1)); fi
else
	echo "    (sin el editor en local: tools/herramientas/traer.sh; la publicación la pasa igualmente)"
fi
[ $fallos -eq 0 ] && echo "Todo bien." || echo "Hay $fallos comprobaciones con problemas."
exit $fallos
