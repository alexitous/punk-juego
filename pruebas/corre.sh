#!/bin/bash
# prueba de una habilidad con capturas. uso: pruebas/corre.sh <nombre> [carpeta] [ancho x alto]
N=$1; D=${2:-/tmp/$N}; R=${3:-1600x720}; cd "$(dirname "$0")/.."; rm -rf "$D"
# como mucho tres pruebas a la vez entre todas las copias del proyecto: espera a que quede un turno libre
# (YA=1 se salta la cola; ES=1 dibuja con OpenGL ES 3, como los moviles y la web)
[ -n "$YA" ] || while :; do for k in 0 1 2; do exec 9>/tmp/punk-turno-$k; flock -n 9 && break 2; done; sleep 0.7; done
ulimit -f 204800      # ningun archivo de mas de 200 MB: un error que se repite en cada cuadro lleno el disco con un registro de 2 GB
timeout 400 nice -n 5 xvfb-run -a -s "-screen 0 ${R}x24" godot --path . --audio-driver Dummy --rendering-driver $([ -n "$ES" ] && echo opengl3_es || echo opengl3) --resolution $R --fixed-fps 60 -- --escenario $N "$D" > "$D.log" 2>&1; C=$?
grep -E "^(OK |FALLO|RESULTADO)|SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR|error:" "$D.log" | grep -vE "ALSA|leaked|never freed|still in use" | head -60; echo "salida=$C"
