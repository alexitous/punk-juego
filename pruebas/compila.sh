#!/bin/bash
# registra las clases nuevas y comprueba que todo compila, en unos segundos. uso: pruebas/compila.sh
cd "$(dirname "$0")/.." && python3 pruebas/registra.py && timeout 120 godot --headless --path . -s pruebas/compila.gd 2>&1 | grep -E "SCRIPT ERROR|Parse Error|Compile Error|NO COMPILA|COMPILA|at: .*gd:" | awk '!v[$0]++' | head -40
