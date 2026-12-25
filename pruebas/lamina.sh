#!/bin/bash
# La lamina de una fruta: sus cinco habilidades en una sola pasada con dibujo y en vertical, cada una en su fila (anuncio, golpe y final).
# uso: [SOLO=cazo,fachada] [VILLA=1] pruebas/lamina.sh <fruta> [salida.jpg]        Las fotos sueltas quedan en $TMPDIR/lamina-<fruta>
F=$1; cd "$(dirname "$0")/.." || exit 1
T=${TMPDIR:-/tmp}; S=${2:-../capturas_frutas/$F.jpg}; mkdir -p "$(dirname "$S")"
FRUTA=$F ES=1 pruebas/corre.sh lamina "$T/lamina-$F" 540x1170 || exit 1
/root/rl-venv/bin/python pruebas/lamina.py "$T/lamina-$F" "$S" "$F"
