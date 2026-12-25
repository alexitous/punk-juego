#!/bin/bash
# Cuanto se tarda en subir de nivel a lo largo del primer mar, con el boton Auto y los encargos (pruebas/prueba_ritmo.gd).
# uso: [P=2] [MINUTOS=6] [CASOS="albada:1 cascabel:6"] pruebas/ritmo.sh <carpeta>
cd "$(dirname "$0")/.." || exit 1
export S="$1" MINUTOS="${MINUTOS:-6}"; mkdir -p "$S"
C=${CASOS:-albada:1 albada:3 migas:3 cascabel:5 cascabel:7 albada:8 luna_nacar:9 luna_nacar:11 cuartilla:12 cuartilla:14}
printf '%s\n' $C | xargs -P "${P:-2}" -I{} bash -c 'N={}; ISLA=${N%:*} NIVEL=${N#*:} timeout 900 nice -n 12 godot --headless --path . --fixed-fps 60 -- --escenario ritmo "$S/f" > "$S/$N.log" 2>&1; grep "^RITMO" "$S/$N.log" || echo "$N no acaba"'
