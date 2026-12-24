#!/bin/bash
# Equilibrio de los talentos: ramas distintas con la misma puntuacion, el doble de puntuacion contra la mitad y el ritmo de experiencia.
# pruebas/equilibrio.sh <carpeta> [duelos por pareja] [procesos a la vez] [ramas|doble|ritmo|islas] [usos]
cd "$(dirname "$0")/.." || exit 1
SAL="$1"; N="${2:-12}"; P="${3:-2}"; Q="$4"
mkdir -p "$SAL"; rm -f "$SAL"/*.jsonl "$SAL"/log_*.txt
seq 0 $((P - 1)) | xargs -P "$P" -I{} sh -c 'nice -n 10 godot --headless --disable-crash-handler --path . --fixed-fps 60 -s pruebas/equilibrio.gd -- --escenario equilibrio "$1" "$2" {} "$3" $4 > "$1/log_{}.txt" 2>&1 || echo "parte {}: salida $?"' _ "$SAL" "$N" "$P" "$Q"
godot --headless --path . -s pruebas/equilibrio.gd -- --escenario equilibrio "$SAL" resumen $5 2>/dev/null | grep -v -E "^Godot" | tee "$SAL/resumen.txt"
echo "errores de script: $(cat "$SAL"/log_*.txt | grep -c 'SCRIPT ERROR')"
