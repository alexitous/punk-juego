#!/bin/bash
# prueba de una habilidad con capturas. uso: pruebas/corre.sh <nombre> [carpeta] [ancho x alto]
N=$1; D=${2:-/tmp/$N}; R=${3:-1600x720}; cd "$(dirname "$0")/.."; rm -rf "$D"
# como mucho dos pruebas a la vez entre todas las copias del proyecto
exec 9>/tmp/punk-turno-$((RANDOM % 2)); flock 9
timeout 290 xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution $R --fixed-fps 60 -- --escenario $N "$D" > "$D.log" 2>&1; C=$?
grep -E "^(OK |FALLO|RESULTADO)|SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR|error:" "$D.log" | grep -vE "ALSA|leaked|never freed|still in use" | head -60; echo "salida=$C"
