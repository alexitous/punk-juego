#!/bin/bash
# prueba automatica con capturas. uso: pruebas/prueba.sh [carpeta] [ancho x alto]
D=${1:-/tmp/punk}; R=${2:-1600x720}; cd "$(dirname "$0")/.."; rm -rf "$D"
timeout 290 xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution $R --fixed-fps 60 -- --prueba "$D" > "$D.log" 2>&1; C=$?
grep -E "^(OK |FALLO|FOTO|RESULTADO)|SCRIPT ERROR|SHADER ERROR|Parse Error" "$D.log"; echo "salida=$C"
