#!/bin/bash
# Las siluetas de las piezas de una fruta, sin pantalla y en segundos: para cuando no se puede dibujar el juego. No ensena movimiento, tamano en la escena ni sombreadores.
# uso: pruebas/mallas.sh <fruta> [salida.png]
cd "$(dirname "$0")/.." || exit 1
T=${TMPDIR:-/tmp}; S=${2:-$T/mallas-$1.png}
FRUTA=$1 SALE=$T/mallas.json nice -n 10 godot --headless --path . -s pruebas/mallas.gd 2>&1 | grep -E "^MALLA|SCRIPT ERROR|Parse Error" | cut -c7-120
nice -n 10 /root/rl-venv/bin/python pruebas/mallas.py "$T/mallas.json" "$S"
