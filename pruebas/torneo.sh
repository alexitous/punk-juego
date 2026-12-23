#!/bin/bash
# Torneo de frutas: un proceso por pareja, para que si uno se cae no se lleve a las demas.
# pruebas/torneo.sh <carpeta> [duelos por pareja] [procesos a la vez]
# Sale con error si alguna pareja no ha terminado sus duelos.
cd "$(dirname "$0")/.." || exit 1
SAL="$1"; N="${2:-30}"; P="${3:-3}"
# siete de antes y las nuevas que ya se pueden jugar; una parte por pareja
F=$((7 + $(grep -l "^const LISTA := true" guiones/frutas/*/fruta_*.gd | wc -l))); K=$((F * (F - 1) / 2)); echo "$F frutas, $K parejas, $N duelos cada una"
mkdir -p "$SAL"; rm -f "$SAL"/duelos_*.jsonl "$SAL"/log_*.txt
seq 0 $((K - 1)) | xargs -P "$P" -I{} sh -c 'nice -n 6 godot --headless --disable-crash-handler --path . --fixed-fps 60 -s pruebas/torneo.gd -- --escenario torneo "$1" "$2" {} "$3" > "$1/log_{}.txt" 2>&1 || echo "parte {}: salida $?"' _ "$SAL" "$N" "$K"
MAL=0
for i in $(seq 0 $((K - 1))); do
	n=$(cat "$SAL/duelos_$i.jsonl" 2>/dev/null | wc -l)
	[ "$n" -eq "$N" ] || { echo "parte $i: $n duelos de $N"; MAL=1; }
done
godot --headless --path . -s pruebas/torneo.gd -- --escenario torneo "$SAL" resumen 2>/dev/null | grep -v -E "Godot|^$" | tee "$SAL/resumen.txt"
echo "errores de script: $(cat "$SAL"/log_*.txt | grep -c 'SCRIPT ERROR')"
exit $MAL
