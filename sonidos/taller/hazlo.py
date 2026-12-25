"""Hace todos los sonidos: monta cada receta, la deja a su volumen, la pasa a MP3 y lo junta todo en sonidos/efectos.bin, con un indice para quien lo mezcla
(efectos.json) y otro para el juego (guiones/sonido/indice.gd). `hazlo.py` los hace todos; `hazlo.py nombre...`, solo esos: los demas, de la ultima vez y,
si ya no estan en HECHOS, los que haya en efectos.bin.
Hace falta tener los originales (trae.py). Luego, mide.py dice si algo se sale de lo suyo."""
import hashlib, json, os, subprocess, sys, time
import numpy as np
import piezas
from base import FR, _k, altavoz, lee, lufs, lufs_medio
from piezas import altos, bajos, banda, siembra
import creditos, recetas, recetas_frutas, recetas_sitio
from recetas import S

AQUI = os.path.dirname(os.path.abspath(__file__))
SALE = os.path.dirname(AQUI)
HECHOS = os.environ.get("HECHOS", "/root/.hermes/cache/scratch/sonido/hechos")
SUENA = 24000            # a cuanto van los archivos: hasta 12 kHz. Caben el doble que a 44100 y en el altavoz de un movil lo de mas arriba no se oye
PIERDE = 7.5             # dB que como mucho pierde un sonido al salir por el altavoz de un movil
TECHO = 0.76             # lo mas que llega un pico antes de pasarlo a MP3, que luego anade algo


def tope(x, techo=TECHO):
    """Baja lo justo alrededor de cada pico, viendolo venir: no recorta ni bombea"""
    k = int(0.002 * FR)
    e = np.abs(np.pad(x, (k, k)))
    m = np.lib.stride_tricks.sliding_window_view(e, 2 * k + 1).max(axis=1)
    g = np.minimum(1.0, techo / np.maximum(m, 1e-9))
    v = np.hanning(2 * (k // 2) + 1)
    g = np.convolve(np.pad(g, (k // 2, k // 2), mode="edge"), v / v.sum(), mode="valid")
    return np.clip(x * g[:len(x)], -techo, techo)


def que_se_oiga(x):
    """Un golpe que solo es grave no existe en un movil. El oido pone el grave que falta si oye sus armonicos: se sacan de lo grave, retorciendolo, y se suman los justos para
    que ahi no pierda mas de PIERDE"""
    y = bajos(x, 260, 3)
    e = np.sqrt(bajos(y * y, 25, 2).clip(0)) + 1e-4
    k = y / e
    h = banda((np.tanh(9.0 * k) + 0.5 * np.abs(k)) * e, 400, 2200, 2)
    a, b = 0.0, 6.0          # cuanto: el menor que llega
    if lufs(x) - lufs(altavoz(x)) <= PIERDE + 1:
        return x
    for _ in range(7):
        g = (a + b) / 2
        a, b = (a, g) if lufs(x + g * h) - lufs(altavoz(x + g * h)) <= PIERDE else (g, b)
    return x + b * h


def remata(x, q):
    """Sin continua ni lo que no se oye, empezando ya, con la cola justa y a su volumen"""
    x = bajos(altos(x - x.mean(), 30, 2), 11000, 6)
    m = np.abs(x).max()
    x = x[max(0, int(np.argmax(np.abs(x) > m * 0.06)) - 60):].copy()
    x[:60] *= np.linspace(0, 1, 60)
    k = int(0.006 * FR)
    e = np.sqrt((x[:len(x) // k * k].reshape(-1, k) ** 2).mean(axis=1))
    hay = np.nonzero(e > e.max() * 10 ** (-(q.get("cola", COLA.get(q["familia"], 38))) / 20))[0][-1] + 2
    x = x[:min(len(x), hay * k)]
    b = min(int(0.05 * FR), len(x) // 3)
    x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    if q["familia"] != "sitio":
        x = que_se_oiga(x)
    for _ in range(4):
        x = tope(x * 10 ** ((q["lufs"] - lufs(x)) / 20))
    return x


def brillo(x):
    """La frecuencia por debajo de la que esta casi todo lo que se oye"""
    p = np.cumsum(np.abs(np.fft.rfft(_k(x))) ** 2)
    return float(np.searchsorted(p, p[-1] * 0.96) * FR / len(x))


def a_mp3(x, f, q):
    """A lo oscuro le sobra la mitad. Sin la cabecera que dice lo que dura: son cientos de trozos y en cada uno ocupa; donde empieza de verdad va en el indice"""
    b = brillo(x)
    calidad = q.get("calidad", 40 if q["familia"] == "golpes" else 20 if b < 2600 else 24 if b < 4500 else 32)
    suena = q.get("suena", SUENA if b >= 2600 or q["familia"] == "golpes" else 16000)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(FR), "-ac", "1", "-i", "-", "-af", "aresample=resampler=swr:filter_size=64", "-ar", str(suena), "-c:a", "libmp3lame", "-abr", "1", "-b:a", "%dk" % calidad,
                    "-compression_level", "0", "-write_xing", "0", "-id3v2_version", "0", "-map_metadata", "-1", f], input=x.astype(np.float32).tobytes(), check=True)


def hace(nombre, i):
    q = S[nombre]
    siembra("%s %d" % (nombre, i))
    piezas._para[0] = nombre
    f = "%s/%s_%d" % (HECHOS, nombre, i)
    if "vuelta" in q:            # lo que se repite: justo lo que dura una vuelta, y un trozo mas por cada lado para que el MP3 no estropee la union
        x = q["hace"](i)
        n = len(x)
        x = altos(np.concatenate([x, x, x]) - x.mean(), 30, 2)[n:2 * n]
        x = x * 10 ** ((q["lufs"] - lufs_medio(np.concatenate([x, x]))) / 20)
        e = int(q["vuelta"] * FR)
        x = tope(np.concatenate([x[-e:], x, x[:e]]))
    else:
        x = remata(q["hace"](i), q)
    np.save(f + ".npy", x.astype(np.float32))
    a_mp3(x, f + ".mp3", q)
    json.dump(sorted(k for k, v in piezas.usados.items() if nombre in v), open(f + ".de", "w"))


COLA = {"golpes": 40, "grande": 40, "habilidad": 34, "sitio": 34}      # cuantos dB por debajo se corta la cola


def donde_empieza(f):
    """Lo que el MP3 lleva en blanco delante"""
    x = lee(f, SUENA)
    m = np.abs(x).max()
    return max(0.0, (int(np.argmax(np.abs(x) > m * 0.03)) - 24) / SUENA), len(x) / SUENA


def recupera():
    """Los que no estan hechos aqui se sacan de lo que ya hay en el repositorio"""
    if not os.path.exists(SALE + "/efectos.json"):
        return
    d, b, van = json.load(open(SALE + "/efectos.json")), open(SALE + "/efectos.bin", "rb").read(), {}
    for de, largo, nombre, _, _ in d["tomas"]:
        i = van[nombre] = van.get(nombre, -1) + 1
        f = "%s/%s_%d.mp3" % (HECHOS, nombre, i)
        if nombre in S and not os.path.exists(f):
            open(f, "wb").write(b[de:de + largo])


def junta():
    todo, tomas, sonidos, bucles = b"", [], {}, {}
    musica = json.load(open(SALE + "/musica/vueltas.json")) if os.path.exists(SALE + "/musica/vueltas.json") else {}
    for nombre, q in S.items():
        dura, prim = 0.0, len(tomas)
        for i in range(q["tomas"]):
            f = "%s/%s_%d.mp3" % (HECHOS, nombre, i)
            b = open(f, "rb").read()
            de, largo = donde_empieza(f)
            tomas.append([len(todo), len(b), nombre, 1 if q.get("fuerte") else 0, round(de, 4)])
            todo += b
            dura = max(dura, largo - de)
            if "vuelta" in q and not os.path.exists("%s/%s_%d.npy" % (HECHOS, nombre, i)):
                bucles[nombre] = [prim] + json.load(open(SALE + "/efectos.json"))["bucles"][nombre][1:]
            elif "vuelta" in q:
                x = len(np.load("%s/%s_%d.npy" % (HECHOS, nombre, i))) / FR - 2 * q["vuelta"]
                bucles[nombre] = [prim, round(q["vuelta"] * 0.8, 4), round(q["vuelta"] * 0.8 + x, 6)]
        if "vuelta" not in q:
            sonidos[nombre] = [prim, q["tomas"], q["familia"], round(dura, 2), round(10 ** ((q["lufs"] + 20) / 20), 3)]
    version = hashlib.sha1(todo).hexdigest()[:8]
    open(SALE + "/efectos.bin", "wb").write(todo)
    json.dump({"version": version, "tomas": tomas, "bucles": bucles, "musica": musica}, open(SALE + "/efectos.json", "w"), separators=(",", ":"))
    with open(os.path.dirname(SALE) + "/guiones/sonido/indice.gd", "w") as g:
        g.write("class_name IndiceSonidos\nextends RefCounted\n## Los nombres que existen. Lo escribe sonidos/taller/hazlo.py: no se toca a mano\n\n")
        g.write('const VERSION := "%s"\n' % version)
        g.write("## nombre -> [su primera toma en efectos.bin, cuantas tiene, familia, segundos, lo fuerte que es (1: -20 LUFS)]\nconst SONIDOS := {\n")
        for k, v in sonidos.items():
            g.write('\t"%s": [%d, %d, "%s", %.2f, %.3f],\n' % (k, *v))
        g.write("}\n## Lo que suena de continuo: [su toma, desde que segundo da la vuelta, hasta cual]\nconst BUCLES := {\n")
        for k, v in bucles.items():
            g.write('\t"%s": [%d, %.4f, %.6f],\n' % (k, *v))
        g.write("}\nconst MUSICAS := [%s]\n" % ", ".join('"%s"' % k for k in musica))
    return len(todo), len(tomas), version


if __name__ == "__main__":
    os.makedirs(HECHOS, exist_ok=True)
    pedidos = sys.argv[1:] or list(S)
    if pedidos == ["junta"]:               # solo juntar lo ya hecho
        pedidos = []
    if pedidos == ["codifica"]:            # otra vez a MP3 lo ya hecho, y a juntarlo
        pedidos = []
        for k, q in S.items():
            for i in range(q["tomas"]):
                a_mp3(np.load("%s/%s_%d.npy" % (HECHOS, k, i)).astype(float), "%s/%s_%d.mp3" % (HECHOS, k, i), q)
    t0 = time.time()
    lento = []
    for k in pedidos:
        for i in range(S[k]["tomas"]):
            t = time.time()
            hace(k, i)
            lento.append((time.time() - t, k))
    print("hechos %d nombres en %.0f s; los mas lentos: %s" % (len(pedidos), time.time() - t0, " ".join("%s %.1f" % (k, t) for t, k in sorted(lento)[-5:])))
    recupera()
    peso, n, version = junta()
    viejos = sum(not os.path.exists("%s/%s_%d.de" % (HECHOS, k, i)) for k, q in S.items() for i in range(q["tomas"]))
    if viejos:
        print("%d tomas salen de efectos.bin; CREDITOS.md, como estaba: si lo nuevo lleva grabaciones hay que hacerlos todos" % viejos)
        print("efectos.bin: %d bytes, %d tomas, %d nombres, version %s" % (peso, n, len(S), version))
        sys.exit()
    print("grabaciones de:", ", ".join(sorted(creditos.escribe(S, HECHOS, json.load(open(AQUI + "/musicas.json")) if os.path.exists(AQUI + "/musicas.json") else {}))))
    fam = {}
    for k, q in S.items():
        for i in range(q["tomas"]):
            v = fam.setdefault(q["familia"], [0, 0, 0.0])
            v[0] += 1
            v[1] += os.path.getsize("%s/%s_%d.mp3" % (HECHOS, k, i))
            v[2] += len(np.load("%s/%s_%d.npy" % (HECHOS, k, i))) / FR
    for k, v in fam.items():
        print("%-10s %3d tomas %6.1f s %7d bytes" % (k, v[0], v[2], v[1]))
    print("efectos.bin: %d bytes, %d tomas, %d nombres, version %s" % (peso, n, len(S), version))
