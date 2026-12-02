#!/usr/bin/env bash
# Pruebas del juego sin ventana (tests/sistemas/prueba_*.gd). Falla si alguna
# comprobación falla o si Godot escribe un «SCRIPT ERROR».
# Uso: tests/ejecutar.sh [filtro]      (GODOT=/ruta/a/godot si no está en el PATH)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
GODOT="${GODOT:-godot}"
log=$(mktemp)
trap 'rm -f "$log"' EXIT
status=0
"$GODOT" --headless --path . res://tests/ejecutar.tscn -- "${1:-}" 2>&1 | tee "$log" || status=$?
if grep -q "SCRIPT ERROR" "$log"; then
	echo "Hay errores de script (arriba)."
	exit 1
fi
grep -q "fallan: 0" "$log" || exit 1
exit $status
