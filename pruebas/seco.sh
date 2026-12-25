#!/bin/bash
# prueba sin pantalla: la logica, en segundos y sin capturas. uso: [FRUTA=<fruta>] pruebas/seco.sh <nombre>
# Como mucho dos a la vez entre todas las copias del proyecto (YA=1 se salta la cola)
N=$1; cd "$(dirname "$0")/.."; D=${TMPDIR:-/tmp}/seco-$(basename "$PWD")-$N; mkdir -p "$D"
[ -n "$YA" ] || while :; do for k in 0 1; do exec 9>/tmp/punk-seco-$k; flock -n 9 && break 2; done; sleep 0.5; done
timeout 400 nice -n 5 godot --headless --path . --fixed-fps 60 -- --escenario $N "$D" 2>&1 | head -c ${TOPE_LOG:-200000000} > "$D.log"; C=${PIPESTATUS[0]}      # el registro, hasta 200 MB: un error en cada cuadro llego a hacer uno de 2 GB
grep -E "^(OK |FALLO|RESULTADO|COSTE)|SCRIPT ERROR|Parse Error|^ERROR|error:|at: .*gd:" "$D.log" | grep -vE "ALSA|leaked|never freed|still in use" | awk '++v[$0]<3' | cut -c1-300 | awk 'NR<=70 || /^(FALLO|RESULTADO)/'; echo "salida=$C  registro: $D.log"
