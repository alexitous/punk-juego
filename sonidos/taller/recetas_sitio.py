"""Lo que suena de continuo: el mar, el viento, el agua en el casco y el organillo de Cascabel. Cada uno dura una vuelta justa y su final casa con su principio:
el ruido se hace por la transformada, que ya da vueltas sola, y lo que sube y baja lo hace un numero entero de veces."""
import numpy as np
from base import FR
from piezas import *
from recetas import S, R


def B(nombre, lufs, vuelta, hace, **op):
    R(nombre, "sitio", lufs, 1, hace, vuelta=vuelta, **op)


def redondo(seg, color, g):
    """Ruido que da la vuelta sin costura, con el filtro g(frecuencias)"""
    m = n(seg)
    f = np.fft.rfftfreq(m, 1 / FR)
    r = np.fft.rfft(ruido(seg)[:m])
    y = np.fft.irfft(r / np.maximum(f, 25) ** (color / 2) * g(f), m)
    return y / np.std(y)


def paso(a, b, orden=2):
    return lambda f: 1 / np.sqrt(1 + (f / b) ** (2 * orden)) / np.sqrt(1 + (a / np.maximum(f, 1e-3)) ** (2 * orden))


def ola(seg, cuando, sube, baja):
    """Una que llega y se retira, y si se sale por el final sigue por el principio"""
    t = (np.arange(n(seg)) / FR - cuando) % seg
    return np.where(t < sube, np.sin(np.pi / 2 * t / sube) ** 2, np.exp(-(t - sube) / baja * 3))


def _orilla(i):
    s = 9.0
    e = 0.7 * ola(s, 0.4, 1.4, 3.0) + ola(s, 4.6, 1.8, 3.2)
    rompe = 0.7 * ola(s, 1.6, 0.5, 2.6) + ola(s, 6.1, 0.6, 2.8)
    return 0.16 * redondo(s, 1.6, paso(60, 500)) + 0.55 * redondo(s, 1.2, paso(90, 900)) * e + 0.30 * redondo(s, 0.5, paso(700, 5200)) * rompe ** 1.4


def _abierto(i):
    s = 7.5
    t = np.arange(n(s)) / FR
    lento = 0.65 + 0.35 * np.sin(2 * np.pi * 2 * t / s + 0.4) * np.sin(2 * np.pi * t / s)
    return 0.8 * redondo(s, 1.8, paso(50, 420)) * lento + 0.22 * redondo(s, 1.0, paso(400, 2400)) * (0.4 + 0.6 * ola(s, 1.0, 1.6, 2.4) + 0.5 * ola(s, 4.8, 1.4, 2.4))


def _casco(i):
    s = 6.0
    y = 0.35 * redondo(s, 1.0, paso(150, 1300))
    m = len(y)
    golpes = np.zeros(m)
    for c, v in ((0.2, 1.0), (1.5, .6), (2.5, .9), (3.7, .7), (4.9, 1.0)):
        x = bajos(altos(ruido(0.9, 1), 180), 1500) * cuerpo(0.9, 0.14, 0.7) * v
        a = int(c * FR)
        golpes[np.arange(a, a + len(x)) % m] += x
    for k in range(30):
        f = az(260, 620)
        x = tono(az(.04, .09), f, f * az(1.4, 2.0)) * az(.05, .22)
        x *= np.hanning(len(x))
        a = int(az(0, s) * FR)
        golpes[np.arange(a, a + len(x)) % m] += x
    return y + 2.4 * golpes


def _viento(i):
    s = 7.5
    t = np.arange(n(s)) / FR
    y = 0.5 * redondo(s, 1.4, paso(80, 700))
    for f, a, fase in ((420, 1, 0.0), (640, 2, 1.9), (980, 3, 4.1)):      # rachas: tres bandas estrechas que suben y bajan cada una a su paso
        y += 0.42 * redondo(s, 0, lambda q, f=f: np.exp(-(np.log2(np.maximum(q, 1) / f) / 0.35) ** 2)) * (0.5 + 0.5 * np.sin(2 * np.pi * a * t / s + fase)) ** 2
    return y


# Un vals nuestro, en sol: [nota, pulsos]. Nota en semitonos desde el la de 440; None, silencio
_VALS = [(-2, 1), (2, 1), (5, 1), (10, 2), (9, 1), (7, 2), (5, 1), (2, 3), (0, 1), (3, 1), (7, 1), (12, 2), (10, 1), (9, 2), (7, 1), (5, 2), (None, 1),
         (10, 1), (9, 1), (10, 1), (14, 2), (10, 1), (7, 1), (5, 1), (7, 1), (12, 3), (9, 1), (5, 1), (3, 1), (2, 1), (5, 1), (0, 1), (-2, 3)]
_BAJOS = [-14, -14, -10, -14, -12, -12, -19, -19, -14, -10, -17, -12, -19, -14]


def _organillo(i):
    p = 60 / 152
    total = sum(d for _, d in _VALS)
    m = n(total * p)
    y = np.zeros(m)

    def tubo(f, seg, v):
        t = reloj(seg)
        x = (np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) + .3 * np.sin(6 * np.pi * f * t) + .12 * np.sin(10 * np.pi * f * t)) * (1 + 0.05 * np.sin(2 * np.pi * 5.5 * t))
        x += banda(ruido(seg), f, f * 3) * 0.12
        return x * cuerpo(seg, 0.02, 0.06) * v

    def pone(x, a):
        a = int(a * FR)
        y[np.arange(a, a + len(x)) % m] += x
    t = 0
    for nota, d in _VALS:
        if nota is not None:
            f = 440 * 2 ** (nota / 12)
            pone(tubo(f, d * p * 0.92, 1.0), t * p)
            pone(tubo(f * 2.004, d * p * 0.9, 0.35), t * p)
        t += d
    for c, b in enumerate(_BAJOS[:total // 3]):
        f = 440 * 2 ** (b / 12)
        pone(tubo(f, p * 0.8, 0.8), 3 * c * p)
        for k in (1, 2):
            for q in (12, 16, 19):
                pone(tubo(f * 2 ** (q / 12), p * 0.42, 0.22), (3 * c + k) * p)
    z = np.concatenate([y, y, y])      # lejos: sin graves ni agudos y con el aire de la plaza
    z = banda(z, 380, 2600) + 0.0
    e = eco(z, 0.7, 0.6, 1800, 0.03)
    return e[m:2 * m]


B("mar_orilla", -31, 0.25, _orilla, calidad=24, suena=24000)
B("mar_abierto", -32, 0.25, _abierto, calidad=16, suena=16000)
B("barco_agua", -32, 0.25, _casco, calidad=16, suena=16000)
B("viento", -31, 0.25, _viento, calidad=16, suena=16000)
B("organillo", -35, 0.25, _organillo, calidad=16, suena=16000)
