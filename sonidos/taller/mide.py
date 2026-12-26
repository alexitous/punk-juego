"""Nadie puede oirlos desde aqui: se miden. Abre cada toma tal como va en efectos.bin y dice si empieza ya (10 ms), si se pasa de alta, si acaba en silencio, si lleva
continua, si suena a lo que le toca a su familia, si los golpes fuertes pesan por abajo y los flojos no, y si no se pierde en el altavoz de un movil, que no da graves. Escribe la tabla en sonidos/medidas.txt y falla si algo se sale.
`mide.py hojas <carpeta>` dibuja ademas las frecuencias de todos, una hoja por familia, y `mide.py parecidos` dice que nombres se parecen demasiado."""
import json, os, subprocess, sys, tempfile
import numpy as np
from base import altavoz, centro, db, empieza, graves, lee, lufs, lufs_medio

AQUI = os.path.dirname(os.path.abspath(__file__))
SALE = os.path.dirname(AQUI)
FR = 44100
# familia -> LUFS del trozo mas fuerte: entre cuanto y cuanto. Los pasos y las voces, muy por debajo de los golpes
ENTRE = {"golpes": (-26, -14), "rompe": (-27.5, -16), "grande": (-19, -13), "habilidad": (-28, -12.5), "armas": (-29.5, -14), "cuerpo": (-30, -25), "pasos": (-33.5, -28.5),
         "interfaz": (-30.5, -19), "voces": (-32.5, -18.5), "sitio": (-37, -29)}
PESAN = {"derrumbe": 0.4, "golpe_fuerte": 0.5, "remate": 0.5, "mandato": 0.5, "crater": 0.5, "explosion": 0.4, "pisoton": 0.5, "idolo_palma": 0.5, "orbita_estalla": 0.5, "abismo_ballena": 0.5, "gambito_jaque": 0.5}
PIERDE = 9.5       # dB que como mucho puede perder en el altavoz de un movil (hazlo.py los deja en 8,5)
LIGEROS = {"golpe_flojo": 0.12, "golpe_aire": 0.12, "pliego_da": 0.2, "toque": 0.2}


def tomas():
    d = json.load(open(SALE + "/efectos.json"))
    b = open(SALE + "/efectos.bin", "rb").read()
    familia = {}
    for l in open(os.path.dirname(SALE) + "/guiones/sonido/indice.gd"):
        if l.startswith('\t"') and l.count(",") > 4:
            n, r = l.strip().rstrip(",").split(": ", 1)
            familia[json.loads(n)] = json.loads(r)[2]
    van = {}
    with tempfile.TemporaryDirectory(dir=os.environ.get("TMPDIR")) as t:
        for i, (de, n, nombre, fuerte, desde) in enumerate(d["tomas"]):
            open(t + "/x.mp3", "wb").write(b[de:de + n])
            x = lee(t + "/x.mp3", FR)
            k = van.get(nombre, 0)
            van[nombre] = k + 1
            yield nombre, k, familia.get(nombre, "sitio"), fuerte, x[int(desde * FR):], nombre in d["bucles"], n


def ficha(nombre, familia, x, bucle):
    m = np.abs(x).max()
    r = dict(dura=len(x) / FR, empieza=empieza(x, 0.02) * 1000, pico=db(m), cola=db(np.sqrt((x[-220:] ** 2).mean())), continua=abs(float(x.mean())), lufs=lufs_medio(x) if bucle else lufs(x), graves=graves(x), centro=centro(x),
             movil=(lufs_medio if bucle else lufs)(altavoz(x)))
    mal = []
    if r["pico"] > -1.0:
        mal.append("satura")
    if not bucle:
        if r["empieza"] > 10:
            mal.append("tarda en empezar")
        if r["cola"] > -48:
            mal.append("no acaba en silencio")
    if r["continua"] > 0.002:
        mal.append("continua")
    a, b = ENTRE[familia]
    if not a <= r["lufs"] <= b:
        mal.append("volumen fuera de %s" % (ENTRE[familia],))
    if r["graves"] < PESAN.get(nombre, 0):
        mal.append("no pesa")
    if r["graves"] > LIGEROS.get(nombre, 1):
        mal.append("pesa de mas")
    if familia != "sitio" and r["lufs"] - r["movil"] > PIERDE:
        mal.append("en un movil no se oye")
    return r, mal


def union(x, fr):
    """La vuelta: cuanto cambia el sonido justo ahi, en comparacion con lo que cambia de por si. Hasta 1, no se sale de lo suyo"""
    v = fr // 25
    t = np.lib.stride_tricks.sliding_window_view(np.concatenate([x, x[:v * 6]]), v)[::v // 2] * np.hanning(v)
    l = np.log(np.abs(np.fft.rfft(t, axis=1))[:, 2:] + np.abs(x).max() * v * 1e-4)
    d = np.abs(l[2:] - l[:-2]).mean(1)
    k = len(x) // (v // 2)
    return float(d[k - 4:k + 3].max() / np.percentile(d[:k - 4], 99))


def de_vuelta(f, de, a, canales, fr=32000):
    """El trozo que se repite, y cuanto casa (1, igual) lo que hay alrededor de donde se vuelve con lo de donde se viene"""
    x = lee(f, fr, canales)
    i, j, m = int(round(de * fr)), int(round(a * fr)), int(0.045 * fr)
    y = x if x.ndim == 1 else x.mean(1)
    return x[i:j], float(np.corrcoef(y[i - m:i + m], y[j - m:j + m])[0, 1])


def espectro(x, bandas=96, columnas=None, seg=None):
    """Volumen en cada banda (de 50 a 11000 Hz, repartidas como se oyen) y en cada momento, en dB"""
    v, paso = 1024, 256
    if seg:
        x = np.pad(x, (0, max(0, int(seg * FR) - len(x))))[:int(seg * FR)]
    x = np.pad(x, (v // 2, v))
    t = np.lib.stride_tricks.sliding_window_view(x, v)[::paso] * np.hanning(v)
    p = np.abs(np.fft.rfft(t, 4096, axis=1)) ** 2
    f = np.fft.rfftfreq(4096, 1 / FR)
    e = np.geomspace(50, 11000, bandas + 1)
    s = np.stack([p[:, max(1, np.searchsorted(f, e[i])):max(np.searchsorted(f, e[i]) + 1, np.searchsorted(f, e[i + 1]))].mean(1) * (e[i + 1] - e[i]) for i in range(bandas)])
    return 10 * np.log10(s + 1e-9)


def hojas(carpeta):
    from PIL import Image, ImageDraw, ImageFont
    letra = ImageFont.load_default(13)
    por = {}
    for nombre, k, familia, fuerte, x, bucle, n in tomas():
        if familia == "habilidad":
            familia = "habilidad_" + nombre.split("_")[0]
        por.setdefault(familia, []).append((nombre, k, x))
    # las frutas, de cuatro en cuatro para verlas juntas
    juntas = {}
    frutas = sorted(q for q in por if q.startswith("habilidad_"))
    for i, q in enumerate(frutas):
        juntas.setdefault("frutas_%d" % (i // 3 + 1), []).extend(por.pop(q))
    por.update(juntas)
    os.makedirs(carpeta, exist_ok=True)
    A, B, L = 150, 96, 18
    for familia, l in por.items():
        columnas = 8
        filas = (len(l) + columnas - 1) // columnas
        im = Image.new("RGB", (columnas * (A + 6), filas * (B + L + 6)), (24, 22, 26))
        d = ImageDraw.Draw(im)
        for i, (nombre, k, x) in enumerate(l):
            seg = max(0.35, min(len(x) / FR, 3.0))
            s = espectro(x, B, seg=seg)
            s = np.clip((s - s.max() + 60) / 60, 0, 1)[::-1]
            c = (np.stack([np.clip(s * 1.9 - .55, 0, 1), np.clip(s * 1.5 - .75, 0, 1) + .1 * s, np.clip(s * 1.5, 0, .55) + .3 * np.clip(s - .75, 0, 1)], -1) * 255).clip(0, 255).astype(np.uint8)
            q = Image.fromarray(c).resize((A, B), Image.BILINEAR)
            px, py = (i % columnas) * (A + 6) + 3, (i // columnas) * (B + L + 6) + 3
            im.paste(q, (px, py + L))
            for h in (200, 1000, 5000):      # rayas de 200, 1000 y 5000 Hz
                y = py + L + B - 1 - int(np.log(h / 50) / np.log(11000 / 50) * B)
                d.line([(px, y), (px + 5, y)], fill=(255, 255, 255))
            d.text((px, py + 1), "%s.%d %.1fs" % (nombre[:19], k, len(x) / FR), fill=(235, 232, 222), font=letra)
        im.save("%s/%s.png" % (carpeta, familia))
        print("%s/%s.png" % (carpeta, familia), im.size)


def parecidos(tope=0.9):
    """La primera toma de cada nombre contra las demas: el dibujo de los primeros 0,8 s y como se apaga"""
    l = []
    for nombre, k, familia, fuerte, x, bucle, n in tomas():
        if k == 0 and not bucle and not nombre.startswith("paso_"):
            s = np.clip(espectro(x, 40, seg=0.8), -1e9, None)
            s = np.clip(s - s.max() + 50, 0, None)
            l.append((nombre, (s - s.mean()).ravel()))
    r = []
    for i in range(len(l)):
        for j in range(i):
            a, b = l[i][1], l[j][1]
            r.append((float(a @ b / np.sqrt((a @ a) * (b @ b))), l[j][0], l[i][0]))
    return sorted(r, reverse=True)


if __name__ == "__main__":
    if sys.argv[1:2] == ["hojas"]:
        hojas(sys.argv[2])
        sys.exit()
    if sys.argv[1:2] == ["parecidos"]:
        for q in parecidos()[:int(sys.argv[2]) if len(sys.argv) > 2 else 60]:
            print("%.2f %s %s" % q)
        sys.exit()
    fallos, lineas, peso, n, resumen = [], [], 0, 0, {}
    for nombre, k, familia, fuerte, x, bucle, b in tomas():
        r, mal = ficha(nombre, familia, x, bucle)
        n += 1
        peso += b
        resumen.setdefault(familia, []).append(r["lufs"])
        lineas.append("%-22s %-10s %5.2f %6.1f %6.1f %6.1f %6.1f %6.1f %5.0f %6.0f %6d  %s" % ("%s.%d" % (nombre, k), familia, r["dura"], r["empieza"], r["pico"], r["cola"], r["lufs"], r["movil"], r["graves"] * 100, r["centro"], b, ", ".join(mal)))
        if mal:
            fallos.append("%s.%d: %s (empieza %.1f ms, pico %.1f, cola %.1f, %.1f LUFS, graves %.0f %%)" % (nombre, k, ", ".join(mal), r["empieza"], r["pico"], r["cola"], r["lufs"], r["graves"] * 100))
    with open(SALE + "/medidas.txt", "w") as f:
        f.write("Lo escribe sonidos/taller/mide.py. Cada toma, tal como va en efectos.bin: segundos, milisegundos hasta que suena, pico y cola en dBFS, volumen del trozo mas fuerte en LUFS\n")
        f.write("(en lo que se repite, el medio), el que le queda en el altavoz de un movil, parte de la energia por debajo de 200 Hz, centro en Hz y bytes.\n\n")
        f.write("%-22s %-10s %5s %6s %6s %6s %6s %6s %5s %6s %6s\n" % ("toma", "familia", "dura", "empieza", "pico", "cola", "LUFS", "movil", "<200", "centro", "bytes"))
        f.write("\n".join(lineas) + "\n")
    d = json.load(open(SALE + "/efectos.json"))
    b = open(SALE + "/efectos.bin", "rb").read()
    with tempfile.TemporaryDirectory(dir=os.environ.get("TMPDIR")) as t, open(SALE + "/medidas.txt", "a") as f:
        f.write("\nLo que da la vuelta: segundos, volumen medio en LUFS, pico en dBFS, cuanto casa el final con el principio (1, igual), lo que cambia ahi\n(1, lo mas que cambia de por si; en el ruido puro no dice nada) y bytes.\n\n")
        for nombre, v in list(d["bucles"].items()) + list(d["musica"].items()):
            if len(v) == 3:
                q = d["tomas"][v[0]]
                ruta = t + "/x.mp3"
                open(ruta, "wb").write(b[q[0]:q[0] + q[1]])
            else:
                ruta = SALE + "/musica/%s.mp3" % nombre
                if os.path.getsize(ruta) > 1200000:
                    fallos.append("%s pesa mas de 1,2 MB" % nombre)
            x, casa = de_vuelta(ruta, v[-2], v[-1], 1 if len(v) == 3 else 2)
            u = union(x if x.ndim == 1 else x.mean(1), 32000)
            linea = "%-14s %6.1f %6.1f %6.1f %6.3f %5.2f %8d" % (nombre, len(x) / 32000, lufs_medio(x, 32000), db(np.abs(x).max()), casa, u, os.path.getsize(ruta))
            f.write(linea + "\n")
            print(linea)
            if casa < 0.9 or len(v) == 2 and u > 1.0:
                fallos.append("se nota la vuelta de %s: casa %.2f, cambia %.2f" % (nombre, casa, u))
    for k, v in resumen.items():
        print("%-10s %3d tomas, de %.1f a %.1f LUFS" % (k, len(v), min(v), max(v)))
    print("\n".join(fallos))
    print("%d tomas, %d bytes" % (n, peso))
    if peso > 1450000:
        fallos.append("pesan de mas")
        print("FALLO pesan mas de 1.450 KB")
    print("RESULTADO %s" % ("TODO BIEN" if not fallos else "%d FALLOS" % len(fallos)))
    sys.exit(1 if fallos else 0)
