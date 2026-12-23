#!/bin/bash
# Caza llamadas a nodos ya borrados. Fuera del editor Godot no las comprueba: en la web y en el movil el juego se queda congelado, y en una prueba
# normal casi siempre pasan sin que se note. Con el depurador puesto cada una sale con su linea y la prueba sigue.
# uso: [FRUTA=<fruta>] [SEMILLA=n] pruebas/caza.sh <escenario> [segundos]        pruebas/caza.sh torneo <carpeta> <duelos> <parte> <de cuantas>
cd "$(dirname "$0")/.." || exit 1
N=$1; L=${TMPDIR:-/tmp}/caza-$(basename "$PWD")-$N-${FRUTA:-todas}-${SEMILLA:-0}-${4:-}.log
if [ "$N" = torneo ]; then set -- -s pruebas/torneo.gd -- --escenario torneo "$2" "$3" "$4" "$5"; T=900; else T=${2:-400}; set -- -- --escenario "$N" "${L%.log}"; fi
yes c | timeout "$T" nice -n 10 godot -d --headless --path . --fixed-fps 60 "$@" > "$L" 2>&1
C=${PIPESTATUS[1]}
M=$(grep -c "previously freed" "$L")
echo "$N ${FRUTA} ${SEMILLA}: salida $C, $(grep -c '^OK' "$L") bien, $(grep -c '^FALLO' "$L") mal, $((M / 2)) llamadas a algo borrado"
# cada parada del depurador: el motivo y donde
grep -A1 "Debugger Break" "$L" | grep -v "^--" | paste - - | sed 's/Debugger Break, Reason: //; s/\*Frame 0 - res:\/\/guiones\///' | sort | uniq -c | sort -rn | cut -c1-260 | sed -n 1,12p
grep "^FALLO" "$L" | cut -c1-200 | sed -n 1,6p
[ "$M" = 0 ]
