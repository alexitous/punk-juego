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


def placas(r, X, Y, dentro, fuera, cuantas, anillos):
    """trozos de pavimento en corona: numero de placa, distancia al canto y centro de cada una"""
    C = []
    for j in range(anillos):
        rr = dentro + (fuera - dentro) * (j + .5) / anillos; m = int(round(cuantas * (1 + .35 * j)))
        for i in range(m): a = 2 * math.pi * (i + .5 * (j % 2) + r.uniform(-.27, .27)) / m; q = rr + r.uniform(-.25, .25) * (fuera - dentro) / anillos; C.append((q * math.cos(a), q * math.sin(a)))
    C = np.array(C); P = np.stack([X.ravel(), Y.ravel()], -1); d, i = cKDTree(C).query(P, k=2); a, b = C[i[:, 0]], C[i[:, 1]]
    canto = np.einsum('ij,ij->i', (a + b) / 2 - P, (b - a) / np.maximum(1e-9, np.linalg.norm(b - a, axis=1))[:, None])
    return i[:, 0].reshape(X.shape), canto.reshape(X.shape), C


def crater(tipo, n=512, sem=1):
    r = np.random.default_rng(sem); y, x = ((np.mgrid[0:n, 0:n] + .5) / n * 2 - 1) * ANCHO; wx = x + .13 * (ruido(n, 7, sem + 1, 3) - .5); wy = y + .13 * (ruido(n, 7, sem + 2, 3) - .5); rho = np.hypot(wx, wy); real = np.hypot(x, y); L = []
    k = dict(rajada=8, losa=8, grande=11, tierra=7)[tipo]; ini = dict(rajada=.05, losa=.80, grande=.86, tierra=.88)[tipo]; lar = dict(rajada=1.15, losa=.62, grande=.60, tierra=.40)[tipo]
    for i in range(k):
        a = 2 * math.pi * (i + r.uniform(-.3, .3)) / k; grieta(r, (ini * math.cos(a), ini * math.sin(a)), a, lar * [1.0, .62, .82][i % 3] * r.uniform(.9, 1.1), 0.0, 0, (0, 0), L)
    d, t, f = distancias(L, x, y, .003); fuerza = np.clip((1 - t) ** .6 * (.4 + .6 * f), 0, 1); d = np.where(real > ANCHO * .95, 9, d); H = np.zeros((n, n)); mat = np.full((n, n), .75)
    bola = ruido(n, 13, sem + 5, 4); grumo = ruido(n, 30, sem + 6, 3)
    if tipo == 'rajada':      # las losas se han hundido un poco y cada una por su lado
        i, canto, C = placas(r, wx, wy, .0, .92, 6, 2); q = np.hypot(*C.T); dz = np.where(q < .8, -r.uniform(.15, 1.0, len(C)) * np.clip(1.1 - q, 0, 1), 0); ix, iy = r.uniform(-1, 1, (2, len(C))) * .55; val = rho < .86 + .10 * (bola - .5)
        H = np.where(val, dz[i] + ix[i] * (wx - C[i, 0]) + iy[i] * (wy - C[i, 1]), 0); H = np.where(val, np.minimum(H, .30), 0); c = np.where(val, canto, 9.0); borde = np.abs(rho - (.86 + .10 * (bola - .5))); c = np.minimum(c, borde)
        mat = np.where(val, .55 + .40 * r.random(len(C))[i], .75); g = np.where(c < d, 1.0, fuerza); d = np.minimum(d, c); fuerza = g
        hueco = (val & (c < .030 * (.5 + bola))); mat = np.where(hueco, 0, mat); H = np.where(hueco, -1.0, H)
    else:
        prof = dict(losa=.90, grande=.93, tierra=.98)[tipo]; q = np.clip(rho / prof, 0, 2); taza = -np.clip(1 - q ** 2.3, 0, 1) ** .72; taza = taza * (1 - .16 * (bola - .5)) - .10 * (grumo - .5) * suave(1.0, .7, q); taza += -.13 * np.exp(-((q - .52) / .10) ** 2) * (bola - .2)
        if tipo == 'tierra':
            alto = np.exp(-((rho - 1.05) / .115) ** 2) * (.45 + .75 * bola) + np.exp(-((rho - 1.30) / .10) ** 2) * .30 * suave(.45, .8, bola); H = np.where(q < 1, taza, 0) + alto * suave(.86, 1.02, rho); mat = np.where(rho < 1.13 + .20 * (bola - .5), 0.0, .75)
            borde = np.abs(rho - (1.13 + .20 * (bola - .5))); g = np.where(borde < d, .55 * suave(.35, .6, ruido(n, 9, sem + 9, 2)), fuerza * .8); d = np.minimum(d, borde); fuerza = g
            for _ in range(60):      # terrones
                a = r.random() * 2 * math.pi; q_ = r.uniform(.2, 1.45); e = r.uniform(.020, .052); cx, cy = q_ * math.cos(a), q_ * math.sin(a); s = np.hypot(x - cx, (y - cy) * r.uniform(.8, 1.3)) * (1 + .25 * np.sin(3 * np.arctan2(y - cy, x - cx) + a * 5)); m = s < e
                H = np.where(m, np.maximum(H, H[int((cy / ANCHO + 1) / 2 * n), int((cx / ANCHO + 1) / 2 * n)] + .36 * np.sqrt(np.clip(1 - (s / e) ** 2, 0, 1))), H); mat = np.where(m, 0.0, mat); b = np.abs(s - e); fuerza = np.where(b < d, .7, fuerza); d = np.minimum(d, b)
        else:
            aro0, aro1 = (.84, 1.22) if tipo == 'losa' else (.88, 1.30); m, an = (9, 1) if tipo == 'losa' else (17, 2); i, canto, C = placas(r, wx, wy, aro0, aro1, m, an); q_ = np.hypot(*C.T); u = C / q_[:, None]; lib = r.uniform(.35, 1.0, len(C)) * np.clip((1.42 - q_) / .45, .15, 1)
            sale = (wx - C[i, 0]) * u[i, 0] + (wy - C[i, 1]) * u[i, 1]; lado = -(wx - C[i, 0]) * u[i, 1] + (wy - C[i, 1]) * u[i, 0]; ta = r.uniform(1.2, 2.9, len(C)); tl = r.uniform(-.8, .8, len(C))
            fin = 1.20 + .15 * (r.random(len(C))[i] - .5) if tipo == 'losa' else 1.30 + .12 * (r.random(len(C))[i] - .5); ini_ = (aro0 + .10 * (r.random(len(C))[i] - .5)); val = (rho > ini_) & (rho < fin); alto = np.clip(lib[i] * .62 - ta[i] * sale + tl[i] * lado, .02, 1.0)
            c = np.minimum(canto, np.minimum(np.abs(rho - ini_), np.abs(fin - rho))); junta = val & (canto < .013 * (.6 + bola)); H = np.where(q < 1, taza, 0); H = np.where(val, alto, H); H = np.where(junta, -.25, H); mat = np.where(val & ~junta, .55 + .40 * r.random(len(C))[i], np.where(rho < 1.0, 0.0, .75)); mat = np.where(junta, 0, mat)
            g = np.where(val & (c < d), 1.0, fuerza); d = np.where(val, np.minimum(d, c), d); fuerza = g
            # losas que han resbalado dentro del cuenco
            for _ in range(7 if tipo == 'losa' else 22):
                a = r.random() * 2 * math.pi; qq = r.uniform(.28, .78); w, h = (r.uniform(.07, .14), r.uniform(.05, .10)) if tipo == 'losa' else (r.uniform(.035, .085), r.uniform(.03, .06)); g_ = r.random() * math.pi; cx, cy = qq * math.cos(a), qq * math.sin(a); X = (x - cx) * math.cos(g_) + (y - cy) * math.sin(g_); Y = -(x - cx) * math.sin(g_) + (y - cy) * math.cos(g_)
                s = np.maximum(np.maximum(np.abs(X) / w, np.abs(Y) / h), (np.abs(X) / w + np.abs(Y) / h) * .78); m_ = s < 1; base = H[int((cy / ANCHO + 1) / 2 * n), int((cx / ANCHO + 1) / 2 * n)]; tx, ty = r.uniform(-1.6, 1.6, 2)
                H = np.where(m_, base + .20 + tx * X + ty * Y, H); mat = np.where(m_, .55 + .40 * r.random(), mat); b = np.abs(s - 1) * min(w, h); fuerza = np.where(b < d, 1.0, fuerza); d = np.minimum(d, b)
    H = np.clip(H, -1, 1); q = np.stack([H * .5 + .5, np.clip(d / LEJOS, 0, 1), mat, np.clip(fuerza, 0, 1)], -1); e = suave(ANCHO * .93, ANCHO * .985, np.maximum(np.abs(x), np.abs(y)))[..., None]; return q * (1 - e) + np.array([.5, 1, .75, 0]) * e


if __name__ == '__main__':
    print('grietas', lamina_grietas()); a = [crater('rajada', sem=3), crater('losa', sem=8), crater('grande', sem=21), crater('tierra', sem=5)]
    q = np.concatenate([np.concatenate(a[:2], 1), np.concatenate(a[2:], 1)], 0); Image.fromarray((q * 255 + .5).astype(np.uint8), 'RGBA').save(AQUI + 'heridas_crater.png', optimize=True)
    print({f: os.path.getsize(AQUI + f) // 1024 for f in ('heridas_grietas.png', 'heridas_crater.png')})
