"""Las piezas con que se hacen los sonidos. Todo devuelve una lista de numeros a 44100 Hz. Nada de aqui es una grabacion: las grabaciones entran con orig()."""
import glob, os, zlib
import numpy as np
from base import FR, ORIG, lee

_azar = np.random.default_rng(1)


def siembra(nombre):
    """Cada sonido sale siempre igual, se haga cuando se haga"""
    global _azar
    _azar = np.random.default_rng(zlib.crc32(nombre.encode()))


def az(a=0.0, b=1.0):
    return float(_azar.uniform(a, b))


def n(seg):
    return max(1, int(seg * FR))


def reloj(seg):
    return np.arange(n(seg)) / FR


# ---------------------------------------------------------------- envolventes

def cae(seg, vida, sube=0.001):
    """Sube en `sube` y se apaga: a los `vida` segundos queda la milesima parte (60 dB)"""
    t = reloj(seg)
    e = np.exp(-6.9 * t / vida)
    s = n(sube)
    e[:s] *= np.linspace(0, 1, min(s, len(e)))[:len(e)]
    return e


def cuerpo(seg, sube, baja, forma=1.0):
    """Sube, se queda y baja"""
    e = np.ones(n(seg))
    a, b = min(n(sube), len(e)), min(n(baja), len(e))
    e[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    e[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** (2 * forma)
    return e


def curva(seg, puntos):
    """Una linea quebrada: [(parte de 0 a 1, valor), ...]"""
    p = np.array(puntos, float)
    return np.interp(np.linspace(0, 1, n(seg)), p[:, 0], p[:, 1])


# ---------------------------------------------------------------- filtros, por la transformada: sin retraso

def _espectro(x, g):
    m = 1 << int(np.ceil(np.log2(len(x) + 2048)))
    f = np.fft.rfftfreq(m, 1 / FR)
    return np.fft.irfft(np.fft.rfft(x, m) * g(f), m)[:len(x)]


def bajos(x, f0, orden=2):
    return _espectro(x, lambda f: 1 / np.sqrt(1 + (f / f0) ** (2 * orden)))


def altos(x, f0, orden=2):
    return _espectro(x, lambda f: 1 / np.sqrt(1 + (f0 / np.maximum(f, 1e-3)) ** (2 * orden)))


def banda(x, a, b, orden=2):
    return altos(bajos(x, b, orden), a, orden)


def pico(x, f0, db, q=1.0):
    """Realza o quita alrededor de una frecuencia"""
    k = 10 ** (db / 20) - 1
    return _espectro(x, lambda f: 1 + k * np.exp(-(np.log2(np.maximum(f, 1) / f0) * q) ** 2 * 2))


def barre(x, f0, f1, ancho=0.6, forma=1.0, trozo=1024):
    """Un filtro de banda que se mueve de f0 a f1: por trozos que se solapan. `f0`, `f1` o una curva entera en f0"""
    paso = trozo // 4
    v = np.hanning(trozo)
    y = np.zeros(len(x) + trozo)
    x = np.concatenate([x, np.zeros(trozo)])
    f = np.fft.rfftfreq(trozo, 1 / FR)
    tot = max(1, (len(x) - trozo) // paso)
    for i in range(tot):
        u = (i / tot) ** forma
        c = f0(u) if callable(f0) else f0 * (f1 / f0) ** u
        g = np.exp(-(np.log2(np.maximum(f, 1) / c) / ancho) ** 2 * 2)
        a = i * paso
        y[a:a + trozo] += np.fft.irfft(np.fft.rfft(x[a:a + trozo] * v) * g, trozo) * v
    return y[:len(x) - trozo] / 1.5


# ---------------------------------------------------------------- fuentes

def ruido(seg, color=0.0):
    """0 blanco, 1 rosa, 2 marron"""
    x = _azar.standard_normal(n(seg) + 64)
    if color:
        m = len(x)
        f = np.fft.rfftfreq(m, 1 / FR)
        x = np.fft.irfft(np.fft.rfft(x) / np.maximum(f, 20) ** (color / 2), m)
        x /= np.std(x)
    return x[:n(seg)] * 0.3


def tono(seg, f0, f1=None, forma="seno", curva_=1.0, fase=0.0):
    """Un tono que va de f0 a f1. f0 puede ser una curva ya hecha"""
    m = n(seg)
    f = np.asarray(f0)[:m] if np.ndim(f0) else (np.full(m, float(f0)) if f1 is None else f0 * (f1 / f0) ** (np.linspace(0, 1, m) ** curva_))
    p = fase + np.cumsum(f) / FR
    if forma == "seno":
        return np.sin(2 * np.pi * p)
    if forma == "tri":
        return 2 * np.abs(2 * (p % 1) - 1) - 1
    # sierra y cuadrada sin aliasing a lo bruto: sumando armonicos hasta 14 kHz
    alto = max(1, int(14000 / max(f.max(), 1)))
    y = np.zeros(m)
    for k in range(1, min(alto, 60) + 1):
        if forma == "cuadrada" and k % 2 == 0:
            continue
        y += np.sin(2 * np.pi * p * k) / k
    return y * 0.6


def pum(seg, f0, f1, vida, baja=0.35):
    """El peso de un golpe: un tono grave que cae de f0 a f1"""
    t = reloj(seg)
    f = f1 + (f0 - f1) * np.exp(-t / (baja * vida / 3))
    return np.sin(2 * np.pi * np.cumsum(f) / FR) * cae(seg, vida, 0.002)


def modos(seg, lista, sube=0.0005):
    """Algo que vibra al golpearlo: [(frecuencia, volumen, vida), ...]"""
    t = reloj(seg)
    y = np.zeros(len(t))
    for f, v, d in lista:
        if f < 15000:
            y += v * np.sin(2 * np.pi * f * t + az(0, 6.28)) * np.exp(-6.9 * t / d)
    s = n(sube)
    y[:s] *= np.linspace(0, 1, s)
    return y


def campana(seg, f, vida, brillo=1.0):
    return modos(seg, [(f * k, v * brillo ** i, vida * d) for i, (k, v, d) in enumerate([(0.5, .55, 1.0), (1, 1, .85), (1.19, .55, .6), (1.5, .35, .5), (2, .6, .45), (2.51, .3, .3), (2.66, .25, .28), (3.01, .3, .22), (4.1, .2, .15), (5.4, .12, .1)])], 0.001)


def gong(seg, f, vida):
    """Muchos modos que no casan, y los altos tardan en salir"""
    t = reloj(seg)
    y = np.zeros(len(t))
    for i in range(26):
        k = 1 + i * 0.41 + az(-.08, .08)
        s = np.minimum(1, t / (0.004 + 0.016 * i))
        y += np.sin(2 * np.pi * f * k * t * (1 + 0.0015 * np.sin(2 * np.pi * az(2, 5) * t)) + az(0, 6)) * s * np.exp(-6.9 * t / (vida / (1 + i * 0.14))) / (1 + i * 0.32)
    return y * 0.4


def cristal(seg, f, vida, cuantos=7):
    """Vidrio: modos altos y separados, que se apagan pronto"""
    return modos(seg, [(f * (1 + i * 0.83 + az(-.1, .1)), 1 / (1 + i * .5), vida / (1 + i * .45)) for i in range(cuantos)], 0.0004)


def metal(seg, f, vida, cuantos=12):
    return modos(seg, [(f * (1 + i * 0.57 + az(-.12, .12)), 1 / (1 + i * .28), vida / (1 + i * .22)) for i in range(cuantos)], 0.0004)


def madera(seg, f, vida=0.12):
    return modos(seg, [(f, 1, vida), (f * 2.57, .5, vida * .6), (f * 4.2, .3, vida * .4), (f * 6.1, .18, vida * .3)], 0.0004) + banda(ruido(seg), f * 2, f * 9) * cae(seg, vida * .35) * .5


def granos(seg, cuantos, hace, reparte=None):
    """Muchos trocitos repartidos: hace(i, u) da cada uno y `reparte(u)` donde cae, de 0 a 1"""
    y = np.zeros(n(seg) + n(0.6))
    for i in range(cuantos):
        u = az()
        d = reparte(u) if reparte else u
        x = hace(i, d)
        a = int(d * n(seg) * 0.98)
        y[a:a + len(x)] += x[:len(y) - a]
    return y[:n(seg)]


def soplo(seg, f0, f1, sube=0.3, ancho=0.7, color=0.5):
    """Algo que pasa deprisa por el aire"""
    return barre(ruido(seg, color), f0, f1, ancho) * cuerpo(seg, seg * sube, seg * (1 - sube), 1.3)


def soplido(seg, f, pico_en=0.4, ancho=0.8, color=0.5):
    """Lo mismo, subiendo hasta f y volviendo: pasa al lado"""
    return barre(ruido(seg, color), lambda u: f * (0.35 + 0.65 * np.exp(-((u - pico_en) / 0.28) ** 2)), None, ancho) * cuerpo(seg, seg * pico_en, seg * (1 - pico_en), 1.2)


def vocal(seg, f, formantes, aire=0.03, vibra=0.0):
    """Una garganta: pulsos y las resonancias de una boca. f y cada formante, un numero o una curva. formantes: [(frecuencia, ancho, volumen), ...]"""
    m = n(seg)
    f = np.asarray(f, float) if np.ndim(f) else np.full(m, float(f))
    f = f[:m] * (1 + vibra * np.sin(2 * np.pi * 5.2 * reloj(seg)[:len(f)]))
    p = np.cumsum(f) / FR
    y = np.zeros(m)
    for k in range(1, 46):
        fk = f * k
        g = np.zeros(m)
        for c, b, v in formantes:
            c = np.asarray(c)[:m] if np.ndim(c) else c
            g += v / (1 + ((fk - c) / b) ** 2)
        y += np.sin(2 * np.pi * p * k) * g / k ** 0.55 * (fk < 13000)
    return y + ruido(seg, 0.5) * aire * np.abs(y).max()


# ---------------------------------------------------------------- arreglar y juntar

def capas(*l):
    """(sonido, volumen, cuando empieza)"""
    l = [(q[0], q[1], q[2] if len(q) > 2 else 0.0) for q in l]
    y = np.zeros(max(int(a * FR) + len(x) for x, _, a in l))
    for x, v, a in l:
        i = int(a * FR)
        y[i:i + len(x)] += x * v
    return y


def a1(x):
    """Al maximo de uno"""
    m = np.abs(x).max()
    return x / m if m > 0 else x


def satura(x, k):
    return np.tanh(x * k) / np.tanh(k)


def afina(x, k):
    """Mas agudo y mas corto (k > 1) o mas grave y mas largo"""
    m = int(len(x) / k)
    y = bajos(x, 0.45 * FR / k, 6) if k > 1.02 else x
    return np.interp(np.arange(m) * k, np.arange(len(y)), y)


def eco(x, seg, cuanto, tono_=3000.0, tarda=0.0):
    """Una cola de sala: ruido que se apaga. Sin exagerar: en un altavoz pequeno embarra"""
    r = bajos(ruido(seg), tono_) * cae(seg, seg)
    r = altos(r, 120)
    r /= np.sqrt((r ** 2).sum())
    m = len(x) + len(r)
    k = 1 << int(np.ceil(np.log2(m)))
    y = np.fft.irfft(np.fft.rfft(x, k) * np.fft.rfft(r, k), k)[:m]
    z = np.zeros(m + n(tarda))
    z[:len(x)] = x
    z[n(tarda):n(tarda) + m] += y * cuanto
    return z


def tiembla(x, f, cuanto):
    return x * (1 - cuanto * 0.5 * (1 + np.sin(2 * np.pi * f * np.arange(len(x)) / FR)))


def reves(x):
    return x[::-1].copy()


def corta(x, seg, baja=0.05):
    y = x[:n(seg)].copy()
    b = min(n(baja), len(y))
    y[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return y


_vistos = {}


def _busca(f):
    if not _vistos:
        for q in glob.glob(ORIG + "/**/*.*", recursive=True):
            b = os.path.basename(q)
            if b.rsplit(".", 1)[-1].lower() in ("ogg", "wav", "mp3", "flac"):
                _vistos.setdefault(b.rsplit(".", 1)[0].replace(".mp3", ""), q)
    return _vistos[f]


usados = {}        # original -> los sonidos que lo llevan: de aqui sale CREDITOS.md
_para = [""]


def orig(f, k=1.0, seg=None, desde=0.0, baja=0.05):
    """Una grabacion, desde que empieza a sonar. k: tono. seg: lo que se coge"""
    q = _busca(f)
    usados.setdefault(q, set()).add(_para[0])
    x = lee(q)
    x = x - np.mean(x)
    m = np.abs(x).max()
    x = x[max(0, int(np.argmax(np.abs(x) > m * 0.03)) - 40):] / m
    if desde:
        x = x[n(desde):]
        x[:200] *= np.linspace(0, 1, len(x[:200]))
    if k != 1.0:
        x = afina(x, k)
    return corta(x, seg, baja) if seg else x
