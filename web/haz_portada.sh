#!/bin/bash
# rehace los dos dibujos de la pantalla de carga (web/portada.js) y el icono de la version instalada: el protagonista en el muelle de Faro Tuerto. Otra toma: cambia TOMAS (pruebas/prueba_portada.gd)
cd "$(dirname "$0")/.." || exit 1; D=${TMPDIR:-/tmp}/portada; mkdir -p "$D"
export TOMAS="v faro_tuerto 4.75,50.4 0.2 4.1,0.8,53.8 4.55,1.95,48.0 56"; YA=1 pruebas/corre.sh portada "$D/v" 1080x2160
export TOMAS="h faro_tuerto 4.9,50.4 0.2 4.1,1.05,52.9 3.7,1.7,46.0 44"; YA=1 pruebas/corre.sh portada "$D/h" 1920x1080
ffmpeg -loglevel error -y -i "$D/v/v.png" -vf scale=900:1800:flags=lanczos -quality 74 web/portada_v.webp
ffmpeg -loglevel error -y -i "$D/h/h.png" -vf scale=1600:900:flags=lanczos -quality 74 web/portada_h.webp
export TOMAS="i faro_tuerto 4.2,50.4 0.5 4.2,1.32,52.0 4.29,1.58,50.4 32"; YA=1 pruebas/corre.sh portada "$D/i" 1024x1024
for n in 192 512; do ffmpeg -loglevel error -y -i "$D/i/i.png" -vf "scale=$n:$n:flags=lanczos,split[a][b];[a]palettegen=192[p];[b][p]paletteuse=dither=none" web/icono_$n.png; done
ls -l web
