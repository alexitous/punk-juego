#!/bin/bash
# prueba de la fruta Panal con capturas. uso: pruebas/domo.sh [carpeta] [ancho x alto]
D=${1:-/tmp/domo}; R=${2:-1600x720}; cd "$(dirname "$0")/.."; rm -rf "$D"
timeout 290 xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution $R --fixed-fps 60 -- --domo "$D" > "$D.log" 2>&1; C=$?
grep -E "^(OK |FALLO|RESULTADO)|SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR|error:" "$D.log" | grep -v ALSA | head -60; echo "salida=$C"
