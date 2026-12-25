#!/bin/bash
# version web (sin hilos, para que funcione en GitHub Pages). Usa el Godot normal: el de .NET no exporta a web.
# VERSION="Versión 28 · 25 de diciembre" ./exporta_web.sh lo escribe en la pantalla de carga.
# Exporta desde una copia con las texturas en WebP: pesan mucho menos que las comprimidas para la tarjeta grafica.
cd "$(dirname "$0")"; R=$PWD
# En la web el sonido lo mezcla la pagina (web_sonido.js) y no el motor, que lo haria en el mismo hilo que el juego: el suyo, apagado
grep -q '^driver/driver.web="Dummy"' project.godot || { echo "ERROR: la web suena con web_sonido.js: devuelve driver/driver.web=\"Dummy\" a project.godot"; exit 1; }
W=${TMPDIR:-/tmp}/punk-web; G=/opt/godot-web/Godot_v4.7.2-stable_linux.x86_64
rm -rf "$W" salida/web; mkdir -p "$W" salida/web
tar --exclude=./.git --exclude=./.godot --exclude=./salida --exclude=./.github -cf - . | tar -xf - -C "$W"
for f in "$W"/personaje/*.png.import; do sed -i 's#^compress/mode=2#compress/mode=1#; s#^compress/lossy_quality=.*#compress/lossy_quality=0.9#' "$f"; done
rm -rf "$W/sonidos"      # van al lado, no dentro: se bajan con el juego ya en marcha
cd "$W"; $G --headless --import --path . > "$R/salida/exporta_web.log" 2>&1
# Las islas van aparte, una en cada paquete, y se bajan al navegar hacia ellas (guiones/mundo/paquetes.gd); y la gente que no sale en Albada, en otro. JUNTAS=1 lo deja todo dentro
if [ -z "$JUNTAS" ]; then
  $G --headless --path . -s islas/empaqueta.gd -- "$R/salida/web/islas" > "$R/salida/empaqueta.log" 2>&1; grep -E "archivos,|SCRIPT ERROR|PAQUETES" "$R/salida/empaqueta.log"; grep -q "PAQUETES BIEN" "$R/salida/empaqueta.log" || { echo "ERROR: los paquetes de las islas"; exit 1; }
  python3 - <<'E' || { echo "ERROR: export_presets.cfg ha cambiado, revisa los filtros de la web"; exit 1; }
s = open('export_presets.cfg').read(); i = s.index('name="Web"'); a, b = s[:i], s[i:]
import os, re      # y la gente que no sale en Albada, tampoco: va en su paquete (Uniforme.APARTE)
aparte = ''.join(', personaje/%s.%s' % (n, e) for n in re.findall(r'"(\w+)"', re.search(r'const APARTE: Array\[String\] = \[(.*?)\]', open('guiones/marines/uniforme.gd').read())[1]) for e in ('glb', 'png') if os.path.exists('personaje/%s.%s' % (n, e)))
for q, z in (('include_filter="personaje/punk.json"', 'include_filter="personaje/punk.json, islas/paquetes.json"'), ('exclude_filter="pruebas/*, salida/*, tools/*"', 'exclude_filter="pruebas/*, salida/*, tools/*, islas/*/*, islas/empaqueta.gd' + aparte + '"')):
    assert b.count(q) == 1, q; b = b.replace(q, z)
open('export_presets.cfg', 'w').write(a + b)
E
fi
$G --headless --path . --export-release "Web" "$R/salida/web/index.html" >> "$R/salida/exporta_web.log" 2>&1; C=$?
cd "$R"; touch salida/web/.nojekyll; echo "web: $C"
# El motor pinta en un lienzo aparte y al acabar cada cuadro lo copia al de la pagina; en cada copia pregunta a la tarjeta grafica por el recorte y se queda parado
# hasta que contesta. Sin `explicitSwapControl` pinta directamente en el de la pagina: ni copia, ni lienzo de mas, ni espera. Con ?copia=1, como venia, para comparar
V='explicitSwapControl:HEAP8[attributes+25]'; [ "$(grep -oF "$V" salida/web/index.js | wc -l)" = 1 ] || { echo "ERROR: index.js ha cambiado, revisa el arreglo del lienzo"; exit 1; }
sed -i 's#explicitSwapControl:HEAP8\[attributes+25\]#explicitSwapControl:/[?\&]copia=1/.test(location.search)?1:0#' salida/web/index.js; grep -oE 'explicitSwapControl:/.{0,45}' salida/web/index.js; grep -E "ERROR|Parse Error" salida/exporta_web.log | sort | uniq -c | head
# El sonido: quien lo mezcla, dentro de la pagina; los archivos, al lado
python3 - <<'E' || { echo "ERROR: index.html ha cambiado, revisa web_sonido.js"; exit 1; }
p = 'salida/web/index.html'; s = open(p).read(); assert s.count('</head>') == 1
open(p, 'w').write(s.replace('</head>', '<script>\n' + open('web_sonido.js').read() + '</script>\n</head>'))
E
mkdir -p salida/web/sonidos/musica; cp sonidos/efectos.{bin,json} salida/web/sonidos/; cp sonidos/musica/*.mp3 salida/web/sonidos/musica/
echo "sonidos: $(stat -c %s salida/web/sonidos/efectos.bin) los efectos; $(cd salida/web/sonidos/musica && stat -c '%n %s' *.mp3 | tr '\n' ' ')"
# y antes que nada, dentro de la propia pagina, el arreglo de las copias que se dibujaban con datos de otra cosa y el que solo compila los programas que se usan
python3 - <<'E' || { echo "ERROR: index.html ha cambiado, revisa web_refresco.js, web_pereza.js y web/portada.js"; exit 1; }
import os
p = 'salida/web/index.html'; s = open(p).read(); assert s.count('<head>') == 1 and s.count('id="status"') == 1 and s.count('id="status-progress"') == 1
s = s.replace('<head>', '<head>\n<script>\n' + open('web_refresco.js').read() + open('web_pereza.js').read() + '</script>')
# la pantalla de carga, y la ficha para ponerlo en el movil como una aplicacion, sin la barra del navegador
s = s.replace('</head>', '<link rel="manifest" href="manifest.webmanifest">\n<meta name="theme-color" content="#2f9bea">\n<script>\n' + open('web/portada.js').read().replace('@VERSION@', os.environ.get('VERSION') or '@VERSION@') + '</script>\n</head>', 1)
open(p, 'w').write(s)
E
cp web/*.webp web/*.png web/manifest.webmanifest salida/web/; cp web/icono_192.png salida/web/index.apple-touch-icon.png; cp web/icono_192.png salida/web/index.icon.png
for f in salida/web/index.{html,js,wasm,pck}; do echo "$f $(stat -c %s $f) comprimido $(gzip -c $f | wc -c)"; done
