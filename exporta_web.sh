#!/bin/bash
# version web (sin hilos, para que funcione en GitHub Pages). Usa el Godot normal: el de .NET no exporta a web.
# Exporta desde una copia con las texturas en WebP: pesan mucho menos que las comprimidas para la tarjeta grafica.
cd "$(dirname "$0")"; R=$PWD; W=${TMPDIR:-/tmp}/punk-web; G=/opt/godot-web/Godot_v4.7.2-stable_linux.x86_64
rm -rf "$W" salida/web; mkdir -p "$W" salida/web
tar --exclude=./.git --exclude=./.godot --exclude=./salida --exclude=./.github -cf - . | tar -xf - -C "$W"
for f in "$W"/personaje/*.png.import; do sed -i 's#^compress/mode=2#compress/mode=1#; s#^compress/lossy_quality=.*#compress/lossy_quality=0.9#' "$f"; done
cd "$W"; $G --headless --import --path . > "$R/salida/exporta_web.log" 2>&1
$G --headless --path . --export-release "Web" "$R/salida/web/index.html" >> "$R/salida/exporta_web.log" 2>&1; C=$?
cd "$R"; touch salida/web/.nojekyll; echo "web: $C"; grep -E "ERROR|Parse Error" salida/exporta_web.log | sort | uniq -c | head
for f in salida/web/index.{html,js,wasm,pck}; do echo "$f $(stat -c %s $f) comprimido $(gzip -c $f | wc -c)"; done
