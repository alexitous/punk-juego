"""Las musicas: busca en cada original el trozo largo que mejor vuelve sobre si mismo, funde su final con su principio y lo deja en sonidos/musica/<nombre>.mp3, por debajo de
los golpes. Las que hay, en musicas.json; con "desde" y "hasta" puestos (segundos), se usa ese trozo y no se busca. `musica.py [nombre...]`"""
import glob, json, os, subprocess, sys
import numpy as np
from base import FR, lee, lufs, lufs_medio
from hazlo import tope
from piezas import altos

AQUI = os.path.dirname(os.path.abspath(__file__))
SALE = os.path.dirname(AQUI) + "/musica"
MUS = os.environ.get("MUS", "/root/.hermes/cache/scratch/sonido/mus")
ENTRE = (62.0, 104.0)        # segundos de una vuelta: larga, pero que descodificada quepa
CASA = 6.0                   # segundos que se comparan a un lado y a otro
FUNDE = (0.5, 2.6)           # segundos en que se funde el final con el principio: cuando son iguales, y cuando solo se parecen
SOBRA = 0.12                 # lo que se repite por fuera de la vuelta, para que el MP3 no estropee la union
BITS = 80


def rasgos(x, fr):
    v, paso = 2048, fr // 50
    t = np.lib.stride_tricks.sliding_window_view(np.pad(x, (v // 2, v)), v)[::paso] * np.hanning(v)
    p = np.abs(np.fft.rfft(t, axis=1))
    f = np.fft.rfftfreq(v, 1 / fr)
    e = np.geomspace(60, 9000, 41)
    l = np.log(np.stack([p[:, max(1, np.searchsorted(f, e[i])):max(np.searchsorted(f, e[i]) + 1, np.searchsorted(f, e[i + 1]))].mean(1) for i in range(40)], 1) + 1e-2)
    return (l - l.mean(0)) / l.std(0)


def busca(x, fr):
    """[parecido, desde, hasta]: donde lo que viene despues del final se parece mas a lo que viene despues del principio, y lo de antes tambien"""
    l = rasgos(x, fr)
    w = int(CASA * 50)
    mejor = []
    for lag in range(int(ENTRE[0] * 50), min(int(ENTRE[1] * 50), len(l) - 2 * w)):
        a, b = l[:-lag], l[lag:]
        c = np.cumsum(np.concatenate([[0], (a * b).mean(1)]))
        n = np.cumsum(np.concatenate([[0], (a * a).mean(1)])) + np.cumsum(np.concatenate([[0], (b * b).mean(1)]))
        s = 2 * (c[w:] - c[:-w]) / (n[w:] - n[:-w])
        s = s[int(4 * 50):max(int(4 * 50) + 1, len(s) - int(6 * 50))]      # ni la entrada ni el final, que se apaga
        i = int(np.argmax(s))
        mejor.append((float(s[i]), (i + int(4 * 50) + w // 2) / 50, lag / 50))
    s, a, lag = max(mejor)
    # al milisegundo, con la propia onda
    k, m = int(a * fr), int(lag * fr)
    q = x[k - fr:k + fr]
    r = [(float(np.corrcoef(q, x[k + m + d - fr:k + m + d + fr])[0, 1]), d) for d in range(-int(0.05 * fr), int(0.05 * fr), 4)]
    c, d = max(r)
    c, d = max((float(np.corrcoef(q, x[k + m + e - fr:k + m + e + fr])[0, 1]), e) for e in range(d - 6, d + 7))
    return s, c, a, a + (m + d) / fr


def hace(nombre, q):
    f = [z for z in glob.glob("%s/%s/*" % (MUS, q["pagina"].split("/")[-1])) if not z.endswith(".json")][0]
    x = lee(f, FR, 2)
    if "desde" in q:
        s, c, a, b = 0, 0, q["desde"], q["hasta"]
    else:
        s, c, a, b = busca(lee(f, 22050), 22050)
    igual = c > 0.6
    i, j, n = int(a * FR), int(round(b * FR)), int(FUNDE[0 if igual else 1] * FR)
    y = x[i:j].copy()
    u = np.linspace(0, 1, n)[:, None]
    v = (u, 1 - u) if igual else (np.sin(u * np.pi / 2), np.cos(u * np.pi / 2))
    y[:n] = x[i:i + n] * v[0] + x[j:j + n] * v[1]      # empieza donde acababa: lo de despues del final se va mientras entra lo del principio
    e = int(SOBRA * FR)
    y = np.stack([altos(np.concatenate([y[-FR:, k], y[:, k], y[:FR, k]]), 45)[FR:-FR] for k in (0, 1)], 1)
    y *= 10 ** ((q["volumen"] - lufs_medio(y)) / 20)
    g = np.concatenate([y[-e:], y, y[:e]])
    m = np.abs(g).max()
    os.makedirs(SALE, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(FR), "-ac", "2", "-i", "-", "-ar", "32000", "-c:a", "libmp3lame", "-abr", "1", "-b:a", "%dk" % BITS, "-compression_level", "0", "-id3v2_version", "0",
                    "-map_metadata", "-1", "%s/%s.mp3" % (SALE, nombre)], input=g.astype(np.float32).tobytes(), check=True)
    print("%-7s de %.2f a %.2f s (%.1f s), se parece %.3f y la onda %.3f; pico %.2f, %.1f LUFS, %d bytes" % (nombre, a, b, len(y) / FR, s, c, m, lufs_medio(y), os.path.getsize("%s/%s.mp3" % (SALE, nombre))), flush=True)
    return [round(SOBRA * 0.6, 4), round(SOBRA * 0.6 + len(y) / FR, 6)]


if __name__ == "__main__":
    todas = json.load(open(AQUI + "/musicas.json"))
    f = SALE + "/vueltas.json"
    v = json.load(open(f)) if os.path.exists(f) else {}
    for k in sys.argv[1:] or todas:
        v[k] = hace(k, todas[k])
    json.dump({k: v[k] for k in todas if k in v}, open(f, "w"))
