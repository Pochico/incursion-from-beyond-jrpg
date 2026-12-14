#!/usr/bin/env bash
# Traduce los textos nuevos del juego (ver traducir.py --help). En la nube lo
# hace solo .github/workflows/traducir.yml; esto es para lanzarlo en local.
# Necesita Python 3 con el SDK («pip install anthropic»), Godot (variable GODOT o
# «godot» en el PATH) y credenciales: «ant auth login» o ANTHROPIC_API_KEY.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
exec python3 tools/traduccion/traducir.py "$@"
