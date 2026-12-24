"""Pinta las dos laminas de las heridas del escenario. uso: python3 pruebas/pinta_heridas.py
sombreadores/heridas_grietas.png  512: grietas que salen del centro (el disco llega a 1). R distancia a la mas cercana (1 = LEJOS), G lo recorrido de la raiz a la punta, B ruido que se repite
sombreadores/heridas_crater.png  1024: cuatro crateres de 512 (losas rajadas, empedrado, empedrado grande, tierra) que abarcan +-ANCHO radios.
    R altura (0.5 a ras de suelo; por debajo, parte de la hondura; por encima, parte de lo que se levanta el borde), G distancia a la tinta, B 0 tierra y de 0.5 a 1 losa con su numero, A fuerza de la tinta"""
import math, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

AQUI = os.path.dirname(os.path.abspath(__file__)) + '/../sombreadores/'
LEJOS = 0.10      # distancia a la que la tinta deja de contar, en radios
ANCHO = 1.75      # medio lado del dibujo de un crater, en radios


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def ruido(n, celdas, semilla, octavas=4, cae=0.5):
    """en [0, 1] y periodico"""
    r = np.random.default_rng(semilla); y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n; s = np.zeros((n, n), np.float32); a = 1.0
    for o in range(octavas):
        c = celdas * 2 ** o
        if c > n // 2: break
        s += a * nd.map_coordinates(r.random((c, c)).astype(np.float32), [y * c, x * c], order=3, mode='grid-wrap'); a *= cae
    lo, hi = np.percentile(s, [1, 99]); return np.clip((s - lo) / (hi - lo), 0, 1)


def grieta(r, p, ang, largo, t0, nivel, sale, L):
    """camina en zigzag alejandose de `sale`; L junta tramos (a, b, ta, tb, fuerza)"""
    paso = 0.036 * (1.0 if nivel == 0 else 0.8); n = max(3, int(largo / paso)); p = np.array(p, float); lado = r.choice([-1, 1]); hijas = []
    for i in range(n):
        rad = math.atan2(p[1] - sale[1], p[0] - sale[0]); d = (rad - ang + math.pi) % (2 * math.pi) - math.pi
        ang += d * (0.30 if nivel == 0 else 0.08); lado = -lado if r.random() < .62 else lado; a = ang + lado * r.uniform(.15, .78); s = paso * r.uniform(.6, 1.7)
        q = p + s * np.array([math.cos(a), math.sin(a)]); ta, tb = t0 + (1 - t0) * i / n, t0 + (1 - t0) * (i + 1) / n
        L.append((p.copy(), q.copy(), ta, tb, [1.0, .72, .5][nivel])); p = q
        if nivel < 2 and 0 < i < n - 1 and r.random() < (.30 if nivel == 0 else .16): hijas.append((p.copy(), a + r.choice([-1, 1]) * r.uniform(.55, 1.15), (1 - tb) * largo * r.uniform(.35, .7) + .05, tb))
    for q, a, l, t in hijas: grieta(r, q, a, l, t, nivel + 1, sale, L)


def distancias(L, X, Y, denso=.0016):
    """distancia, recorrido y fuerza del tramo mas cercano a cada punto"""
    P, T, F = [], [], []
    for a, b, ta, tb, f in L:
        k = max(2, int(np.hypot(*(b - a)) / denso)); s = np.linspace(0, 1, k)[:, None]; P.append(a + (b - a) * s); T.append(ta + (tb - ta) * s[:, 0]); F.append(np.full(k, f))
    P, T, F = np.concatenate(P), np.concatenate(T), np.concatenate(F); d, i = cKDTree(P).query(np.stack([X.ravel(), Y.ravel()], -1), k=1)
    return d.reshape(X.shape), T[i].reshape(X.shape), F[i].reshape(X.shape)


def lamina_grietas(n=512):
    r = np.random.default_rng(14); L = []; k = 9
    for i in range(k):
        a = 2 * math.pi * (i + r.uniform(-.28, .28)) / k; grieta(r, (.10 * math.cos(a), .10 * math.sin(a)), a, [.80, .50, .66][i % 3] * r.uniform(.9, 1.1), 0.0, 0, (0, 0), L)
    y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; d, t, f = distancias(L, x, y)
    fuera = suave(.93, 1.0, np.hypot(x, y)); t = 1 - (1 - t) * (.45 + .55 * f)
    ru = .62 * ruido(n, 9, 3, 4) + .38 * np.abs(2 * ruido(n, 14, 5, 3) - 1)
    q = np.stack([np.maximum(np.clip(d / LEJOS, 0, 1), fuera), np.maximum(t, fuera), (ru - ru.min()) / np.ptp(ru)], -1)
    Image.fromarray((q * 255 + .5).astype(np.uint8)).save(AQUI + 'heridas_grietas.png', optimize=True); return len(L)


def placas(r, X, Y, dentro, fuera, cuantas):
    """trozos de pavimento en corona: numero de placa, distancia al canto con la de al lado y centro de cada una"""
    C = []
    for i in range(cuantas): a = 2 * math.pi * (i + r.uniform(-.46, .46)) / cuantas; q = dentro + (fuera - dentro) * r.uniform(.05, .95); C.append((q * math.cos(a), q * math.sin(a)))
    C = np.array(C); P = np.stack([X.ravel(), Y.ravel()], -1); d, i = cKDTree(C).query(P, k=2); a, b = C[i[:, 0]], C[i[:, 1]]
    canto = np.einsum('ij,ij->i', (a + b) / 2 - P, (b - a) / np.maximum(1e-9, np.linalg.norm(b - a, axis=1))[:, None])
    return i[:, 0].reshape(X.shape), canto.reshape(X.shape), C


class Lamina:
    """un crater: altura, distancia a la tinta, de que es (0 tierra, de 0.5 a 1 losa) y fuerza de la tinta"""
    def __init__(s, n, sem, temblor=.20):
        s.r = np.random.default_rng(sem); s.n = n; s.y, s.x = ((np.mgrid[0:n, 0:n] + .5) / n * 2 - 1) * ANCHO; r = lambda c, k, o=3: ruido(n, c, sem + k, o) - .5
        s.wx = s.x + temblor * r(4, 1, 2) + .09 * r(9, 2); s.wy = s.y + temblor * r(4, 3, 2) + .09 * r(9, 4); s.rho = np.hypot(s.wx, s.wy); s.real = np.hypot(s.x, s.y)
        s.H = np.zeros((n, n)); s.mat = np.full((n, n), .75); s.d = np.full((n, n), 9.0); s.f = np.zeros((n, n)); s.bola = ruido(n, 13, sem + 5, 4); s.grumo = ruido(n, 30, sem + 6, 3)

    def raya(s, d, f, donde=None):
        m = (d < s.d) if donde is None else (d < s.d) & donde; s.f = np.where(m, f, s.f); s.d = np.where(m, d, s.d)

    def tapa(s, m, H, mat):
        """lo que hay debajo deja de verse, con su tinta"""
        s.H = np.where(m, H, s.H); s.mat = np.where(m, mat, s.mat); s.d = np.where(m, 9.0, s.d); s.f = np.where(m, 0.0, s.f)

    def altura(s, x, y): return float(s.H[min(s.n - 1, max(0, int((y / ANCHO + 1) / 2 * s.n))), min(s.n - 1, max(0, int((x / ANCHO + 1) / 2 * s.n)))])

    def grietas(s, cuantas, desde, largo, fuerza=1.0):
        L = []
        for i in range(cuantas): a = 2 * math.pi * (i + s.r.uniform(-.3, .3)) / cuantas; grieta(s.r, (desde * math.cos(a), desde * math.sin(a)), a, largo * [1.0, .55, .8][i % 3] * s.r.uniform(.9, 1.1), 0.0, 0, (0, 0), L)
        d, t, f = distancias(L, s.x, s.y, .003); s.raya(d, np.clip((1 - np.clip(t, 0, 1)) ** .6 * (.4 + .6 * f), 0, 1) * fuerza)

    def taza(s, prof, hasta=1.0):
        q = np.clip(s.rho / prof, 0, 2); h = -np.clip(1 - q ** 2.6, 0, 1) ** .70; h = h * (1 - .14 * (s.bola - .5)) - .09 * (s.grumo - .5) * suave(1.0, .7, q) - .12 * np.exp(-((q - .55) / .09) ** 2) * (s.bola - .2)
        s.tapa(q < 1, h, 0.0)

    def corona(s, a, b, cuantas, junta, alto, inclina, quedan=1.0, apoya=False):
        """losas partidas entre los radios a y b; alto e inclina: (de, a). Lo mas alto, el canto que da al agujero"""
        r = s.r; i, canto, C = placas(r, s.wx, s.wy, a, b, cuantas); k = len(C); q = np.hypot(*C.T); u = C / q[:, None]; e0 = a + (b - a) * .55 * r.uniform(-.5, .5, k); e1 = b + (b - a) * .55 * r.uniform(-.5, .5, k); hay = r.random(k) < quedan
        sale = (s.wx - C[i, 0]) * u[i, 0] + (s.wy - C[i, 1]) * u[i, 1]; lado = -(s.wx - C[i, 0]) * u[i, 1] + (s.wy - C[i, 1]) * u[i, 0]; base = np.array([s.altura(*c) for c in C]) if apoya else np.zeros(k)
        c = np.minimum(canto - junta * (.35 + 1.3 * s.bola), np.minimum(s.rho - e0[i], e1[i] - s.rho)); m = (c > 0) & hay[i]
        H = (base + r.uniform(*alto, k))[i] - r.uniform(*inclina, k)[i] * sale + (r.uniform(-.5, .5, k) * inclina[1])[i] * lado; H = np.clip(H, -1, 1) if apoya else np.clip(H, .015, 1)
        zanja = (s.rho > e0[i]) & (s.rho < e1[i]) & ~m & (canto < junta * 3) & hay[i] & (not apoya); s.tapa(zanja, np.minimum(s.H, -.30), 0.0); s.tapa(m, H, (.55 + .40 * r.random(k))[i]); s.raya(np.abs(c), 1.0, (np.abs(c) < .05) & hay[i])

    def piedras(s, cuantas, a, b, talla, losa=True):
        r = s.r
        for _ in range(cuantas):
            g = r.random() * 2 * math.pi; q = math.sqrt(r.uniform(a * a, b * b)); cx, cy = q * math.cos(g), q * math.sin(g); w = r.uniform(*talla); h = w * r.uniform(.55, .95); g = r.random() * math.pi; X = (s.x - cx) * math.cos(g) + (s.y - cy) * math.sin(g); Y = -(s.x - cx) * math.sin(g) + (s.y - cy) * math.cos(g)
            an = np.arctan2(Y / h, X / w); m_ = 5 + int(r.integers(3)); fa = r.random() * 6; e = np.hypot(X / w, Y / h) * np.cos(((an * m_ / (2 * math.pi) + fa) % 1 - .5) * 2 * math.pi / m_) / math.cos(math.pi / m_) * (1 + .10 * np.sin(2 * an + fa)); base = s.altura(cx, cy); tx, ty = r.uniform(-1.4, 1.4, 2)
            s.tapa(e < 1, np.clip(base + .20 + .10 * r.random() + tx * X + ty * Y, -1, 1), .55 + .40 * r.random() if losa else 0.0); s.raya(np.abs(e - 1) * min(w, h), .9 if losa else .7, np.abs(e - 1) < 1.2)

    def fin(s):
        e = suave(ANCHO * .93, ANCHO * .985, np.maximum(np.abs(s.x), np.abs(s.y)))[..., None]; q = np.stack([np.clip(nd.gaussian_filter(s.H, 1.15), -1, 1) * .5 + .5, np.clip(s.d / LEJOS, 0, 1), s.mat, np.clip(s.f, 0, 1)], -1); return q * (1 - e) + np.array([.5, 1, .75, 0]) * e


def rajada(n):      # las losas se hunden un poco y se rajan
    s = Lamina(n, 3, .25); s.grietas(9, .55, 1.05); s.corona(.30, .92, 7, .010, (-.30, -.05), (-.5, .5), 1.0, True); s.corona(-.2, .34, 3, .012, (-.75, -.45), (-.4, .4), 1.0, True); s.piedras(5, .1, .8, (.05, .09)); return s.fin()


def mediana(n):
    s = Lamina(n, 8); s.grietas(9, .95, .80); s.taza(.93); s.corona(.60, .88, 9, .018, (.10, .22), (-.5, .9), .72, True); s.corona(.86, 1.26, 10, .014, (.22, .60), (1.2, 2.6)); s.piedras(9, .05, .60, (.05, .11)); s.piedras(5, 1.2, 1.5, (.03, .055)); return s.fin()


def grande(n):
    s = Lamina(n, 21, .24); s.grietas(13, 1.10, .62); s.taza(.93); s.corona(.60, .80, 15, .012, (.10, .22), (-.6, 1.0), .66, True); s.corona(1.02, 1.36, 15, .009, (.05, .24), (.4, 1.2), .86); s.corona(.80, 1.08, 14, .012, (.34, .80), (1.6, 3.2), .93); s.piedras(26, .03, .66, (.025, .07)); s.piedras(12, 1.05, 1.55, (.016, .036)); return s.fin()


def tierra(n):      # sin losas: un caballon de tierra alrededor y terrones
    s = Lamina(n, 5, .26); r = s.r; s.grietas(8, .98, .50, .8); alto = np.exp(-((s.rho - 1.04) / .12) ** 2) * (.42 + .70 * s.bola); borde = 1.18 + .22 * (s.bola - .5) + .10 * (s.grumo - .5); m = (s.rho < borde) & (s.rho > .86); s.tapa(m, np.maximum(alto, .02), 0.0); s.taza(.90); H = s.H
    s.H = np.where(s.rho < .90, np.maximum(H, H + alto * suave(.82, .92, s.rho)), H); s.raya(np.abs(s.rho - borde), .75 * suave(.30, .6, ruido(n, 9, 14, 2)), np.abs(s.rho - borde) < .06); s.piedras(16, .05, .80, (.03, .075), False); s.piedras(20, 1.05, 1.60, (.018, .050), False); return s.fin()


if __name__ == '__main__':
    print('grietas', lamina_grietas()); a = [f(512) for f in (rajada, mediana, grande, tierra)]
    q = np.concatenate([np.concatenate(a[:2], 1), np.concatenate(a[2:], 1)], 0); Image.fromarray((q * 255 + .5).astype(np.uint8), 'RGBA').save(AQUI + 'heridas_crater.png', optimize=True)
    print({f: os.path.getsize(AQUI + f) // 1024 for f in ('heridas_grietas.png', 'heridas_crater.png')})
