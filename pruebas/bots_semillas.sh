#!/bin/bash
# la prueba de bots entera con varias semillas, de cuatro en cuatro: sus casos dependen del azar y de una en una no se acaba nunca. uso: pruebas/bots_semillas.sh <carpeta> <semillas...>
cd "$(dirname "$0")/.." || exit 1; S=$1; shift; mkdir -p "$S"; rm -f "$S"/*.log
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'SEMILLA={} timeout 900 godot --headless --path . --fixed-fps 60 -- --escenario bots "'"$S"'/{}" > "'"$S"'/{}.log" 2>&1; true'
echo "$(grep -l "RESULTADO TODO BIEN" "$S"/*.log | wc -l) de $# semillas limpias; $(cat "$S"/*.log | grep -c "SCRIPT ERROR") errores de guion"
grep -H "^FALLO" "$S"/*.log | sed "s#$S/##; s/.log:/ /" | cut -c1-260; date +%T
