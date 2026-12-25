#!/usr/bin/env python3
"""Junta las fotos de prueba_lamina en una hoja: una fila por habilidad, con su nombre. uso: lamina.py <carpeta> <salida.jpg> <fruta> [ancho de cada foto]"""
import glob, os, re, sys
from PIL import Image, ImageDraw, ImageFont

de, sale, fruta = sys.argv[1:4]
ancho = int(sys.argv[4]) if len(sys.argv) > 4 else 300
filas = {}
for f in sorted(glob.glob(de + "/*.png")):
    m = re.match(r"(\d+_\w+?)_(\d+)\.png$", os.path.basename(f))
    if m:
        filas.setdefault(m.group(1), []).append((int(m.group(2)), f))
if not filas:
    sys.exit("no hay fotos en " + de)
letra = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 24)
RECORTA = (0.10, 0.84)      # sin los mandos de abajo ni el marcador de arriba
tiras = []
for k in sorted(filas):
    fotos = []
    for _, f in sorted(filas[k]):
        i = Image.open(f).convert("RGB")
        i = i.crop((0, int(i.height * RECORTA[0]), i.width, int(i.height * RECORTA[1])))
        fotos.append(i.resize((ancho, round(i.height * ancho / i.width)), Image.Resampling.LANCZOS))
    t = Image.new("RGB", (len(fotos) * (ancho + 6), fotos[0].height + 36), "white")
    ImageDraw.Draw(t).text((6, 4), k.split("_", 1)[1], fill="black", font=letra)
    for n, i in enumerate(fotos):
        t.paste(i, (n * (ancho + 6), 36))
    tiras.append(t)
hoja = Image.new("RGB", (max(t.width for t in tiras), sum(t.height for t in tiras)), "white")
y = 0
for t in tiras:
    hoja.paste(t, (0, y))
    y += t.height
hoja.save(sale, quality=86)
print(sale, hoja.size, "%d KB" % (os.path.getsize(sale) // 1024))
