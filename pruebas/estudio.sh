#!/bin/bash
D=${1:-/tmp/estudio}; cd "$(dirname "$0")/.."; rm -rf "$D"
timeout 290 xvfb-run -a -s "-screen 0 900x1100x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 900x1100 --fixed-fps 60 -- --estudio "$D" > "$D.log" 2>&1; echo "salida=$?"; grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|ERROR: .*res" "$D.log" | head; ls "$D"
