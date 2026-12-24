"""Pinta el mapa del mundo a partir de mundo.json. Siempre sale igual: todas las semillas son fijas.
uso: python pinta_mundo.py [mapa_mundo] [zona_1] [zona_2] [zona_3] [mapa_movil]     (sin nada, los cinco)

El mundo se mide en kilometros (x al este, y al sur) y las islas en metros. Las islas se dibujan `escala_islas` veces mayores
de lo que son respecto a las distancias, como en cualquier mapa ilustrado."""
import hashlib, json, math, os, sys, time
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from PIL.PngImagePlugin import PngInfo
from scipy import ndimage as nd
import emblemas as E

AQUI = os.path.dirname(os.path.abspath(__file__)) + '/'
Image.MAX_IMAGE_PIXELS = None
TINTA, PAPEL = (60, 52, 100), (255, 250, 236)


def carga(ruta=AQUI + 'mundo.json'):
    return json.load(open(ruta, encoding='utf-8'))


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- geometria

def curva(p, n=8):
    """curva cerrada suave por los puntos (Catmull-Rom)"""
    p = np.asarray(p, float); a, b, c, d = np.roll(p, 1, 0), p, np.roll(p, -1, 0), np.roll(p, -2, 0)
    t = (np.arange(n) / n)[None, :, None]; a, b, c, d = [q[:, None] for q in (a, b, c, d)]
    return (0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)).reshape(-1, 2)


def remuestrea(p, paso):
    """puntos a la misma distancia a lo largo de una linea cerrada"""
    q = np.vstack([p, p[:1]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; n = max(12, int(s[-1] / paso)); u = np.linspace(0, s[-1], n, endpoint=False)
    return np.c_[np.interp(u, s, q[:, 0]), np.interp(u, s, q[:, 1])]


def costa(isla, huecos=False):
    """anillos de la costa en metros: el contorno del JSON, suavizado, con las calas que le pone su semilla"""
    sal = []
    for i, an in enumerate(isla.get('huecos', []) if huecos else isla['contorno']):
        p = np.asarray(an, float); p = p if isla.get('recto') else curva(p, 9); m = max(np.ptp(p[:, 0]), np.ptp(p[:, 1])); p = remuestrea(p, max(1.2, m / 110)); n = len(p)
        r = np.random.default_rng(isla['semilla'] * 31 + i + (500 if huecos else 0)); u = np.arange(n) / n * 2 * math.pi; d = np.zeros(n)
        for k in (5, 7, 11, 16, 23, 34): d += r.normal(0, 1) * np.sin(k * u + r.uniform(0, 6.3)) / k ** .62
        d -= 1.5 * np.maximum(0, np.sin(int(r.integers(6, 10)) * u + r.uniform(0, 6.3)) - .86) / .14 * r.random()   # alguna cala mas marcada
        t = np.roll(p, -1, 0) - np.roll(p, 1, 0); t /= np.maximum(1e-6, np.hypot(*t.T))[:, None]
        sal.append(p + np.c_[t[:, 1], -t[:, 0]] * (d * isla['calas'] * m)[:, None] * (-1 if area(p) < 0 else 1))
    return sal


def area(p):
    x, y = p[:, 0], p[:, 1]
    return .5 * float(np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y))


def en_mundo(isla, anillos, datos):
    k = datos['mundo']['escala_islas'] / 1000
    return [np.asarray(isla['pos']) + np.asarray(a, float) * k for a in anillos]


def dentro(p, pol):
    x, y = p; pol = np.asarray(pol); a, b = pol, np.roll(pol, -1, 0)
    c = (a[:, 1] > y) != (b[:, 1] > y); q = np.where(c, (b[:, 0] - a[:, 0]) * (y - a[:, 1]) / np.where(c, b[:, 1] - a[:, 1], 1) + a[:, 0], -1e9)
    return bool(np.sum(c & (x < q)) % 2)


def radio_de(z):
    """distancia del centro al borde segun el angulo (los poligonos se ven enteros desde su centro)"""
    d = np.asarray(z['poligono']) - np.asarray(z['centro']); a = np.arctan2(d[:, 1], d[:, 0]); o = np.argsort(a)
    return a[o], np.hypot(*d.T)[o]


# ---------------------------------------------------------------- vistas

class Vista:
    """trozo de mundo que se pinta: ventana en km, ancho final en pixeles y cuantas veces mayor se dibuja"""

    def __init__(s, nombre, caja, W, S=2, letra=30, linea=1.5, tipo='mundo', zona=None):
        s.nombre, s.x0, s.y0, s.x1, s.y1 = nombre, *caja; s.S, s.W = S, W; s.e = W / (s.x1 - s.x0); s.H = int(round((s.y1 - s.y0) * s.e))
        s.E = s.e * S; s.letra, s.g, s.tipo, s.zona = letra, linea * S, tipo, zona; s.tira = s.cartelas = None

    def px(s, p):    # al lienzo grande
        p = np.asarray(p, float); return (p - (s.x0, s.y0)) * s.E

    def fin(s, p):   # a la imagen final
        p = np.asarray(p, float); return (p - (s.x0, s.y0)) * s.e


def vistas(datos):
    M = datos['mundo']; V = {'mapa_mundo': Vista('mapa_mundo', (0, 0, M['ancho_km'], M['alto_km']), 4096, 2, 31, 1.35)}
    for z in datos['zonas']:
        v = V['zona_%d' % z['orden']] = Vista('zona_%d' % z['orden'], z['ventana'], 2400, 2, 43, 1.7, 'zona', z['id'])
        if 'tira' in z: v.tira = Vista('zona_%d_tira' % z['orden'], z['tira']['ventana'], 2400, 2, 46, 1.8, 'zona', z['id']); v.tira.cartelas = z['tira'].get('cartelas', {})
    V['mapa_movil'] = Vista('mapa_movil', (0, 0, M['ancho_km'], M['alto_km']), 1600, 3, 34, .95, 'movil')
    return V


# ---------------------------------------------------------------- ruido y papel

_RED = {}


def ruido(X, Y, celda, sem, oct=4, cae=.5):
    """ruido fijo al mundo: las mismas manchas salen en el mapa grande y en los de zona"""
    s = 0; amp = 1.0; tot = 0.0
    for o in range(oct):
        c = celda / 2 ** o; k = (round(c, 5), sem + o)
        if k not in _RED: _RED[k] = np.random.default_rng(sem * 101 + o).random((int(19 / c) + 6, int(28 / c) + 6)).astype(np.float32)
        s = s + amp * nd.map_coordinates(_RED[k], [(Y + 1.6) / c + 1, (X + 1.6) / c + 1], order=2, mode='nearest'); tot += amp; amp *= cae
    return suave(.22, .78, s / tot).astype(np.float32)


def amplia(a, W, H, modo=Image.BICUBIC):
    return np.asarray(Image.fromarray(a.astype(np.float32), 'F').resize((W, H), modo))


def rampa(col, t):
    """color entre las paradas de `col` segun t de 0 a 1"""
    c = np.asarray(col, np.float32); t = np.clip(t, 0, 1) * (len(c) - 1); i = np.minimum(t.astype(int), len(c) - 2); f = (t - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


# ---------------------------------------------------------------- el mar

def mar(v, datos, tierra):
    """tierra: distancia a la costa en km, a la mitad de resolucion"""
    W, H = v.W, v.H; w, h = W // 4, H // 4; x = np.linspace(v.x0, v.x1, w, dtype=np.float32)[None].repeat(h, 0); y = np.linspace(v.y0, v.y1, h, dtype=np.float32)[:, None].repeat(w, 1)
    n1, n2, n3 = [amplia(ruido(x, y, c, s, o), W, H) for c, s, o in ((1.5, 1, 5), (.42, 2, 4), (3.2, 3, 4))]
    dt = np.maximum(0, amplia(tierra, W, H)); Z = datos['zonas']; polar = [radio_de(z) for z in Z]
    # vetas que siguen la corriente de cada mar
    vetas = []
    for i, z in enumerate(Z):
        dx, dy = x - z['centro'][0], y - z['centro'][1]; a, r = polar[i]; an = np.arctan2(dy, dx); ro = np.hypot(dx, dy) / np.interp(an, a, r, period=2 * math.pi)
        t = (an + z['corriente'] * ro * 1.1) / (2 * math.pi) % 1; red = np.random.default_rng(70 + i).random((26, 9)).astype(np.float32)
        q = nd.map_coordinates(red, [ro * 9 + 2.4 * ruido(x, y, 1.3, 80 + i, 3), t * 9 + .5 * ruido(x, y, 2.1, 90 + i, 2)], order=3, mode='grid-wrap'); vetas.append(amplia(np.clip(q, 0, 1) * suave(.10, .34, ro) * (ro < 1.2), W, H))
    X = np.linspace(v.x0, v.x1, W, dtype=np.float32)[None]; sal = np.empty((H, W, 3), np.uint8); som = [rgb(c) for c in datos['somera']['paleta']]
    ag = [[rgb(c) for c in z['paleta']['agua']] for z in Z]; T3 = ag[2]
    for y0 in range(0, H, 192):
        s = slice(y0, min(H, y0 + 192)); Y = (v.y0 + (np.arange(s.start, s.stop, dtype=np.float32) + .5) / v.e)[:, None]; a1, a2, a3, d = n1[s], n2[s], n3[s], dt[s]
        # la Somera: agua palida con bancos de arena
        c = rampa(som, .15 + .55 * a1 + .25 * (a2 - .5)); b = suave(.60, .66, a1 * .7 + a2 * .3 + .12 * (a3 - .5)); c = c * (1 - .75 * b[..., None]) + np.float32(som[-1]) * .75 * b[..., None]
        for t in (.36, .47, .60): c *= (1 - .055 * np.exp(-((a1 * .7 + a2 * .3 + .12 * (a3 - .5) - t) / .006) ** 2))[..., None]
        clara = np.empty_like(c); clara[:] = (250, 252, 240)
        todo = c, clara, a1, a2, a3; X0 = X
        for i, z in enumerate(Z):   # solo las columnas de ese mar
            rm = float(polar[i][1].max()) + .55; j0, j1 = [int(np.clip((z['centro'][0] + q * rm - v.x0) * v.e, 0, W)) for q in (-1, 1)]
            if j1 - j0 < 2 or abs(Y[len(Y) // 2, 0] - z['centro'][1]) > rm + 1: continue
            J = slice(j0, j1); X = X0[:, J]; c, clara, a1, a2, a3 = [q[:, J] for q in todo]
            dx, dy = X - z['centro'][0], Y - z['centro'][1]; an = np.arctan2(dy, dx); R = np.interp(an, *polar[i], period=2 * math.pi).astype(np.float32); di = np.hypot(dx, dy); km = R - di + .10 * (a2 - .5)   # km hacia dentro
            cerca = np.exp(-np.maximum(0, -km) / .16) * (km < .05); c += (np.float32(z_arena(z)) - c) * (.80 * cerca)[..., None]
            baj = suave(.56, .70, a1 * .55 + a2 * .45) * np.exp(-np.maximum(0, km - .12) / .34)   # bajios pegados al borde
            u = .03 + .66 * (1 - np.exp(-np.maximum(0, km) / .62)) + .30 * np.clip(km / R, 0, 1) - .34 * baj + .15 * (a1 - .5) + .10 * (a3 - .5); k = 9; f = u * k - np.floor(u * k); u = (np.floor(u * k) + suave(.30, .70, f)) / k
            q = rampa(ag[i], u); ln = np.exp(-((f - .5) / .05) ** 2) * suave(.0, .3, km); q *= (1 - .035 * ln)[..., None]
            ve = vetas[i][s][:, J]; ve = np.exp(-((ve - .56) / .055) ** 2) + .8 * np.exp(-((ve - .72) / .03) ** 2) + .30 * suave(.60, .95, ve); q += (np.float32(rgb(z['paleta']['veta'])) - q) * (z['paleta']['fuerza'] * np.minimum(1, ve) * suave(.05, .8, km))[..., None]
            for lx, ly, lr, lf in z.get('brillos', []): g = np.clip(np.exp(-((X - lx) ** 2 + (Y - ly) ** 2) / lr ** 2) + .22 * (a1 - .5), 0, 1) * lf; q += (np.float32(rgb(z['paleta']['veta'])) - q) * np.clip(g * 1.25, 0, .85)[..., None]; q += (np.float32(rgb(z['paleta']['brillo'])) - q) * (g * g)[..., None]
            m = suave(-.008, .012, km)[..., None]; c[:] = c * (1 - m) + q * m; clara[:] = clara * (1 - m) + np.float32(rgb(z['paleta']['clara'])) * m
        for p in datos['pasos']:
            for po in p.get('pozas', []):
                j0, j1 = [int(np.clip((po[0] + q * (po[2] + .5) - v.x0) * v.e, 0, W)) for q in (-1, 1)]
                if j1 - j0 < 2 or abs(Y[len(Y) // 2, 0] - po[1]) > po[2] + .5 + 100 / v.e: continue
                J = slice(j0, j1); X = X0[:, J]; c, clara, a1, a2, a3 = [q[:, J] for q in todo]
                r = np.hypot(X - po[0], Y - po[1]) / po[2] + .16 * (a2 - .5); q = rampa(T3, .10 + .75 * np.clip(1 - r, 0, 1)); m = suave(1.0, .955, r)[..., None]
                an = np.exp(-np.maximum(0, r - 1) * po[2] / .10) * (r > .95); c += (np.float32((214, 200, 214)) - c) * (.7 * an)[..., None]; c[:] = c * (1 - m) + q * m; clara[:] = clara * (1 - m) + np.float32(rgb(Z[2]['paleta']['clara'])) * m
            for ca in p.get('canales', []):
                (ax, ay), (bx, by) = ca['de'], ca['a']; an = ca['ancho'] * 1.2 + .2; j0, j1 = [int(np.clip((q - v.x0) * v.e, 0, W)) for q in (min(ax, bx) - an, max(ax, bx) + an)]
                if j1 - j0 < 2 or not min(ay, by) - an - 200 / v.e < Y[len(Y) // 2, 0] < max(ay, by) + an + 200 / v.e: continue
                J = slice(j0, j1); X = X0[:, J]; c, clara, a1, a2, a3 = [q[:, J] for q in todo]; L2 = (bx - ax) ** 2 + (by - ay) ** 2; t = np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / L2, 0, 1); q = np.hypot(X - ax - t * (bx - ax), Y - ay - t * (by - ay)) + .09 * (a2 - .5)
                an = ca['ancho'] / 2 * (1 + ca.get('abre', .9) * (2 * t - 1) ** 2); f = suave(.5 - ca.get('funde', .3), .5 + ca.get('funde', .3), t)[..., None]; m = (suave(an + .03, an - .05, q) * ca.get('fuerza', 1.0))[..., None]
                A, B = [rampa(ag[ca[k]], np.full(t.shape, ca.get('hondo', .3), np.float32) + .1 * (a1 - .5)) if ca[k] >= 0 else np.float32(rgb(ca['color'])) for k in ('zona_de', 'zona_a')]; c[:] = c * (1 - m) + (A * (1 - f) + B * f) * m
        X = X0; c, clara, a1, a2, a3 = todo
        g = np.exp(-d / .085) * .66; c += (clara - c) * g[..., None]
        for k, f in ((.050, .75), (.100, .50), (.160, .30)): c += (np.float32((255, 255, 250)) - c) * (f * np.exp(-((d + .035 * (a2 - .5) - k) / (.0055 + 0.35 / v.e)) ** 2))[..., None]
        lav = 1 - .045 * suave(.40, .46, a3) - .035 * suave(.62, .66, a1) - .05 * np.exp(-((a3 - .43) / .012) ** 2) - .03 * np.exp(-((a1 - .64) / .010) ** 2); c *= (lav / .97)[..., None]
        sal[s] = np.clip(c, 0, 255)
    return Image.fromarray(sal)


def z_arena(z):
    return rgb(z['paleta']['arena'])


def zona_en(datos, p):
    for z in reversed(datos['zonas']):
        if dentro(p, z['poligono']) or any(math.dist(p, q[:2]) < q[2] for q in pozas(datos, z)): return z
    return None


def pozas(datos, z):
    return [q for p in datos['pasos'] if p.get('pozas_de') == z['id'] for q in p.get('pozas', [])]


# ---------------------------------------------------------------- lineas

def tira(d, pts, ancho, col):
    """linea de grueso variable: un poligono por tramo y un circulo en cada junta"""
    pts = np.asarray(pts, float); a = np.broadcast_to(np.asarray(ancho, float), (len(pts),))
    for i in range(len(pts) - 1): d.line([tuple(pts[i]), tuple(pts[i + 1])], fill=col, width=max(1, int(round((a[i] + a[i + 1]) / 2))))
    for p, r in zip(pts, a / 2):
        if r > 1.4: d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=col)


def bordes(im, v, datos):
    """escalones del borde de cada crater, a trazos y abiertos en los pasos"""
    huecos = [(p['punto'], p['radio']) for p in datos['pasos']] + [((h[0], h[1]), h[2]) for p in datos['pasos'] for h in p.get('abre', [])]
    for i, z in enumerate(datos['zonas']):
        P = np.asarray(z['poligono']); c = np.asarray(z['centro']); r = np.random.default_rng(300 + i); m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m); R = np.hypot(*(P - c).T)[:, None]
        for off, f, g in ((-.05, 95, .8), (.04, 205, 1.4), (.15, 135, 1.0), (.29, 80, .9)):
            q = remuestrea(c + (P - c) * (1 - off / R), .05); n = len(q); j = nd.gaussian_filter1d(r.normal(0, .055, (n, 2)), 2.2, axis=0, mode='wrap'); q = q + j; vis = nd.gaussian_filter1d(r.normal(0, 1, n), 7, mode='wrap'); vis = vis > np.quantile(vis, .30 if off < .1 else .46); gr = nd.gaussian_filter1d(r.normal(0, 1, n), 3, mode='wrap'); gr = 1 + .9 * gr / gr.std() * .35
            for h, rh in huecos: vis &= np.hypot(q[:, 0] - h[0], q[:, 1] - h[1]) > rh
            Q = v.px(q)
            for k in range(n):
                if vis[k] and vis[(k + 1) % n]: tira(d, [Q[k], Q[(k + 1) % n]], v.g * g * np.clip(gr[k], .5, 1.8), f)
        im.paste(Image.new('RGB', im.size, rgb(z['paleta']['borde'])), (0, 0), m)


def fronteras(im, v, datos):
    """El Lomo: bajio de arena y roca entre dos crateres. El Filo: escalon de vidrio que mira al mar de abajo"""
    huecos = [(p['punto'], p['radio']) for p in datos['pasos']]; d = ImageDraw.Draw(im); Z = datos['zonas']
    for f in datos['fronteras']:
        if 'linea' not in f: continue
        r = np.random.default_rng(len(f['nombre']) * 13); L = np.asarray(f['linea'], float); u = np.r_[0, np.cumsum(np.hypot(*np.diff(L, axis=0).T))]; n = int(u[-1] / .045); t = np.linspace(0, u[-1], n); L = np.c_[np.interp(t, u, L[:, 0]), np.interp(t, u, L[:, 1])]; L = nd.gaussian_filter1d(L, 1.5, axis=0, mode='nearest')
        z = next(q for q in Z if q['id'] == f['entre'][1]); o = np.asarray(z['centro']) - L; o /= np.hypot(*o.T)[:, None]; ve = np.array([all(math.dist(p, h) > rr for h, rr in huecos) for p in L]); fin = np.minimum(1, np.minimum(np.arange(n), np.arange(n)[::-1]) / 9)
        if f['dibujo'] == 'lomo':
            w = (.050 + .035 * nd.gaussian_filter1d(r.normal(0, 1, n), 2.5) * 2) * (.25 + .75 * fin); w = np.clip(w, .008, .13)
            for g, col in ((.030, (150, 176, 160)), (0, (246, 222, 178)), (-.028, (232, 188, 142))):
                for i in range(n - 1):
                    if ve[i] and ve[i + 1] and w[i] + g > .004: a, b = v.px(L[i]), v.px(L[i + 1]); tira(d, [a, b], [(w[i] + g) * 2 * v.E, (w[i + 1] + g) * 2 * v.E], col)
        else:
            h = (.150 + .04 * nd.gaussian_filter1d(r.normal(0, 1, n), 2) * 2) * (.3 + .7 * fin); to = nd.gaussian_filter1d(r.normal(0, 1, n), 1.3); to = (to - to.min()) / np.ptp(to); pie = L + o * np.clip(h, .03, .2)[:, None] + r.normal(0, .008, (n, 2))
            for i in range(n - 1):
                if not (ve[i] and ve[i + 1]): continue
                q = [tuple(v.px(p)) for p in (L[i], L[i + 1], pie[i + 1], pie[i])]; col = E.mez((58, 44, 88), (112, 96, 148), float(to[i])); d.polygon(q, fill=col)
                if i % 2: d.line([q[1], q[2]], fill=(44, 34, 70), width=max(1, int(v.g * .6)))
            for i in range(n - 1):
                if ve[i] and ve[i + 1]: tira(d, [v.px(pie[i]), v.px(pie[i + 1])], v.g * 1.5, (214, 200, 232)); tira(d, [v.px(L[i]), v.px(L[i + 1])], v.g * 2.2, (240, 232, 246))


def corrientes(im, v, datos, tierra):
    """la corriente gira alrededor de la luna de cada mar; en los pasos, dos ruedas engranan"""
    for i, z in enumerate(datos['zonas']):
        a, R = radio_de(z); r = np.random.default_rng(400 + i); c = np.asarray(z['centro']); co = z['corriente']
        for col, f, n, g0 in z['paleta']['corrientes']:
            m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m)
            for k in range(n):
                ro = .16 + .76 * math.sqrt((k + r.random()) / n); an = r.uniform(0, 2 * math.pi); L = r.uniform(.30, .85) * (.5 / max(.3, ro)) ** .4; m_ = 40; u = np.linspace(0, 1, m_); t = an + co * L * u; ph, am = r.uniform(0, 6.3), r.uniform(.006, .022)
                q = (ro - .05 * u + am * np.sin(5 * u + ph)); p = c + (q * np.interp(t, a, R, period=2 * math.pi))[:, None] * np.c_[np.cos(t), np.sin(t)]
                li = muestrea(v, tierra, p) > .13; w = v.g * g0 * np.sin(math.pi * u) ** .6 * r.uniform(.8, 1.5); Q = v.px(p)
                if not ((Q[:, 0] > -200) & (Q[:, 0] < im.size[0] + 200) & (Q[:, 1] > -200) & (Q[:, 1] < im.size[1] + 200)).any(): continue
                for j in range(m_ - 1):
                    if li[j] and li[j + 1]: tira(d, Q[j:j + 2], w[j:j + 2], 255)
                if k % 5 == 0 and li[-6:].all():   # punta de flecha
                    e, b = Q[-1], Q[-5]; t_ = (e - b) / max(1e-6, np.hypot(*(e - b))); nn = np.array([-t_[1], t_[0]]); s = v.g * 5.5
                    d.line([tuple(e - t_ * s + nn * s * .62), tuple(e), tuple(e - t_ * s - nn * s * .62)], fill=255, width=max(1, int(v.g * g0 * .9)), joint='curve')
            im.paste(Image.new('RGB', im.size, rgb(col)), (0, 0), m.point(lambda q, f=f: int(q * f)))


def muestrea(v, tierra, p):
    """distancia a la costa en puntos del mundo; fuera de la vista, lejos"""
    p = np.atleast_2d(p); q = (p - (v.x0, v.y0)) / (v.x1 - v.x0, v.y1 - v.y0) * (tierra.shape[1], tierra.shape[0])
    return nd.map_coordinates(tierra, [q[:, 1], q[:, 0]], order=1, mode='constant', cval=9.0)


def oleaje(im, v, datos, tierra, tapado):
    """olas dibujadas: rizos en Nacar, crestas en Cobre, picos en Tizon y puntitos en la Somera"""
    r = np.random.default_rng(77); P = []; M = datos['mundo']; R2 = .36 ** 2; red = {}
    for _ in range(9000):
        p = r.random(2) * (M['ancho_km'], M['alto_km']); k = (int(p[0] / .36), int(p[1] / .36))
        if any((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 < R2 for a in (-1, 0, 1) for b in (-1, 0, 1) for q in red.get((k[0] + a, k[1] + b), ())): continue
        red.setdefault(k, []).append(p); P.append(p)
    P = np.array(P); li = muestrea(v, tierra, P); d = ImageDraw.Draw(im); g = v.g * .9
    for j, (p, l) in enumerate(zip(P, li)):
        x, y = v.px(p); fx, fy = v.fin(p); e = v.E * .085 * (.8 + .5 * ((j * 37) % 10) / 10)
        if l < .20 or not (0 < fx < v.W and 0 < fy < v.H) or any(b[0] - 14 < fx < b[2] + 14 and b[1] - 10 < fy < b[3] + 10 for b in tapado): continue
        z = zona_en(datos, p); arco = lambda cx, cy, rr, a0, a1, n=9: [(cx + rr * math.cos(math.radians(a0 + (a1 - a0) * t / n)), cy + rr * math.sin(math.radians(a0 + (a1 - a0) * t / n))) for t in range(n + 1)]
        if z is None:
            if j % 2: [d.ellipse([x + a * e - g * .6, y + b * e - g * .6, x + a * e + g * .6, y + b * e + g * .6], fill=(214, 206, 178)) for a, b in ((-.9, 0), (-.2, .35), (.5, -.1), (1.1, .4), (.1, -.5))]
            else: tira(d, [(x - e, y), (x - e * .3, y - e * .12), (x + e * .5, y)], g, (176, 212, 208))
        elif z['orden'] == 1:
            c = (252, 255, 250) if j % 3 else (96, 176, 188); tira(d, arco(x - e * .7, y, e * .7, 200, 340), [g * w for w in (.5, .8, 1, 1.2, 1.2, 1.2, 1, .8, .6, .5)], c); tira(d, arco(x + e * .7, y + e * .1, e * .7, 200, 340), [g * w for w in (.5, .8, 1, 1.2, 1.2, 1.2, 1, .8, .6, .5)], c)
        elif z['orden'] == 2:
            c = (226, 244, 232) if j % 3 else (250, 190, 140); tira(d, arco(x, y, e * 1.15, 185, 318, 12), g * 1.15, c); tira(d, arco(x + e * .58, y - e * .34, e * .40, 300, 520, 9), g * 1.0, c); tira(d, [(x - e * 1.5, y + e * .35), (x - e * .2, y + e * .28), (x + e * 1.1, y + e * .38)], g * .8, c)
        else:
            c = (170, 156, 206) if j % 4 else (244, 142, 108); tira(d, [(x - e * 1.4, y), (x - e * .8, y - e * .75), (x - e * .45, y - e * .05), (x + e * .15, y - e * .95), (x + e * .5, y - e * .05), (x + e * .95, y - e * .55), (x + e * 1.4, y)], g * .95, c)


# ---------------------------------------------------------------- islas

BIOMAS = {   # tierra, segundo tono, arena u orilla, cortado
    'prado': ((174, 224, 140), (146, 206, 130), (252, 238, 196), (206, 178, 150)), 'pueblo': ((176, 226, 142), (150, 210, 128), (252, 238, 200), (212, 186, 160)),
    'arena': ((254, 240, 200), (246, 226, 178), (255, 247, 218), (226, 196, 154)), 'sal': ((250, 232, 234), (244, 212, 222), (255, 248, 240), (214, 184, 196)),
    'lavanda': ((208, 194, 236), (184, 168, 224), (252, 238, 208), (186, 164, 190)), 'arcilla': ((240, 184, 146), (228, 160, 124), (252, 230, 196), (196, 126, 104)),
    'piedra': ((206, 212, 196), (184, 194, 184), (246, 236, 208), (164, 160, 180)), 'nacar': ((222, 240, 214), (244, 220, 226), (255, 246, 232), (204, 188, 206)),
    'campo': ((226, 216, 140), (190, 206, 126), (250, 236, 194), (198, 164, 124)), 'te': ((186, 220, 150), (156, 200, 130), (250, 236, 200), (190, 160, 140)),
    'gradas': ((232, 196, 150), (214, 172, 130), (250, 226, 186), (178, 118, 100)), 'otono': ((240, 180, 110), (226, 146, 92), (250, 226, 180), (176, 110, 92)),
    'lana': ((224, 214, 150), (200, 200, 132), (248, 228, 186), (182, 132, 108)), 'vina': ((206, 200, 128), (176, 184, 110), (248, 226, 184), (182, 124, 104)),
    'tapete': ((120, 186, 140), (98, 168, 128), (246, 224, 182), (164, 110, 98)), 'mineral': ((206, 150, 122), (186, 126, 106), (238, 202, 164), (140, 92, 96)),
    'hueso': ((240, 222, 184), (226, 204, 164), (252, 238, 204), (190, 150, 124)), 'marmol': ((234, 228, 226), (206, 200, 212), (246, 232, 206), (128, 116, 146)),
    'cristal': ((196, 178, 206), (174, 156, 194), (240, 222, 200), (126, 100, 144)), 'cobre': ((222, 160, 116), (130, 190, 166), (242, 212, 172), (162, 98, 86)),
    'chatarra': ((202, 156, 134), (178, 134, 122), (236, 208, 176), (138, 98, 102)), 'paramo': ((166, 172, 160), (144, 152, 156), (222, 212, 188), (116, 108, 132)),
    'zarzas': ((146, 172, 118), (120, 150, 106), (236, 214, 176), (130, 98, 98)), 'acantilado': ((222, 178, 142), (204, 154, 124), (244, 216, 178), (164, 92, 86)),
    'ceniza': ((206, 198, 212), (184, 174, 196), (226, 218, 224), (116, 102, 138)), 'vidrio': ((150, 138, 178), (126, 114, 160), (186, 174, 206), (78, 66, 110)),
    'basalto': ((142, 128, 160), (120, 106, 142), (180, 166, 188), (80, 66, 106)), 'tinta': ((132, 122, 166), (104, 94, 142), (170, 160, 196), (62, 52, 92)),
    'azufre': ((232, 214, 138), (214, 186, 116), (240, 230, 190), (132, 100, 110)), 'salmuera': ((246, 240, 238), (228, 220, 230), (252, 246, 240), (150, 134, 164)),
    'hielo': ((198, 226, 236), (170, 206, 228), (228, 242, 244), (104, 122, 168)), 'penumbra': ((216, 196, 170), (112, 98, 142), (214, 200, 206), (84, 68, 108)),
    'jardin': ((172, 204, 170), (150, 186, 162), (222, 214, 214), (110, 96, 134)), 'hierro': ((158, 154, 182), (136, 130, 164), (196, 190, 208), (84, 74, 112)),
    'miel': ((228, 184, 110), (208, 158, 96), (234, 212, 180), (124, 84, 100)), 'lava': ((134, 104, 124), (112, 84, 110), (170, 150, 168), (72, 50, 80)),
}


def sube(M, k):
    """la mascara, k pixeles mas arriba"""
    if k <= 0: return M.copy()
    r = np.zeros_like(M); r[:-k] = M[k:]; return r


def pinta_isla(im, v, isla, datos):
    k = datos['mundo']['escala_islas'] / 1000 * v.E; c = v.px(isla['pos']); A = [a * k for a in costa(isla)]; Hu = [a * k for a in costa(isla, True)]
    todo = np.vstack(A); alto = max(2, int(round(isla['alto'] * k * .75))); pad = int(alto * 2.2 + 14 * v.S); x0, y0 = np.floor(c + todo.min(0)).astype(int) - pad; x1, y1 = np.ceil(c + todo.max(0)).astype(int) + pad
    if x1 < 0 or y1 < 0 or x0 > im.size[0] or y0 > im.size[1]: return
    w, h = x1 - x0, y1 - y0; mm = Image.new('L', (w, h), 0); d = ImageDraw.Draw(mm)
    for a in A: d.polygon([tuple(p) for p in a + c - (x0, y0)], fill=255)
    for a in Hu: d.polygon([tuple(p) for p in a + c - (x0, y0)], fill=0)
    M = np.asarray(mm) > 127; D = nd.distance_transform_edt(M).astype(np.float32); T1, T2, AR, LA = [np.float32(q) for q in BIOMAS[isla['bioma']]]
    B = np.asarray(im.crop((x0, y0, x1, y1))).astype(np.float32); r = np.random.default_rng(isla['semilla']); gx = np.linspace(0, 1, w, dtype=np.float32)[None]; gy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    red = r.random((9, 9)).astype(np.float32); n = nd.map_coordinates(red, [gy.repeat(w, 1) * 6 + 1, gx.repeat(h, 0) * 6 + 1], order=2); red2 = r.random((30, 30)).astype(np.float32); n2 = nd.map_coordinates(red2, [gy.repeat(w, 1) * 27 + 1, gx.repeat(h, 0) * 27 + 1], order=2)
    # sombra sobre el agua
    S = np.zeros_like(M); q = int(alto * .55 + 3 * v.S); S[q:, q:] = M[:-q, :-q]; S &= ~M; B[S] = B[S] * .78 + np.float32((70, 70, 130)) * .10
    Z = np.zeros((h, w), np.int32); ras = np.zeros(w, np.float32); ras[:] = nd.gaussian_filter1d(r.random(w), 1.2 * v.S); ras = (ras - ras.min()) / max(1e-6, np.ptp(ras)); fino = max(1, int(round(v.g)))

    def losa(M_, base, alt, cara, tono2, orilla, lado, playa):
        """un piso: el cortado y, encima, el suelo"""
        L = np.zeros_like(M_)
        for j in range(base, base + alt + 1): L |= sube(M_, j)
        T = sube(M_, base + alt); lad = L & ~T; f = np.broadcast_to((.82 + .22 * ras)[None, :] - .16 * gx, L.shape); B[lad] = (lado[None, None] * f[..., None])[lad]
        yy = np.zeros_like(D); yy[:h - base - alt] = D_[base + alt:] if base + alt else D_; t = suave(playa * .72, playa * 1.12, yy + (n2 - .5) * playa * .9)[..., None] if playa else 1.0
        col = cara * (1 - .9 * suave(.50, .55, n * .75 + n2 * .25)[..., None]) + tono2 * .9 * suave(.50, .55, n * .75 + n2 * .25)[..., None]; col = col * (1.05 - .10 * gx - .05 * gy)[..., None]; col = orilla * (1 - t) + col * t
        if playa: col *= (1 - .10 * np.exp(-((yy + (n2 - .5) * playa * .9 - playa * .92) / (1.1 * v.S)) ** 2))[..., None]
        B[T] = np.clip(col, 0, 255)[T]; ti = np.float32(E.tinta(tuple(int(q_) for q_ in lado))); e = L & ~nd.binary_erosion(L, iterations=fino); B[e] = ti; e = T & ~nd.binary_erosion(T, iterations=max(1, fino // 2)); B[e] = B[e] * .45 + ti * .55
        Z[M_] = base + alt

    D_ = D; losa(M, 0, alto, T1, T2, AR, LA, isla['playa'] * k)
    base = alto; dm = float(D.max())
    for j, (corte, al) in enumerate(isla.get('pisos', [])):
        M2 = nd.binary_opening(D + (n - .5) * dm * .30 > corte * dm, iterations=2); al = max(2, int(al * k * .75)); D_ = nd.distance_transform_edt(M2).astype(np.float32)
        if M2.sum() > 40: losa(M2, base, al, E_cla(T1, .10 + .10 * j), E_cla(T2, .10 + .08 * j), T1, LA, 0); base += al
    im.paste(Image.fromarray(np.clip(B, 0, 255).astype(np.uint8)), (int(x0), int(y0)))
    # adornos y emblema, de atras adelante
    d = ImageDraw.Draw(im); em = isla['dibujo']; ex, ey = np.asarray(em['en'], float) * k; ta = em['talla'] * k; cosas = [(ey + c[1], 0, None)]; oc = []; cz = c - (x0, y0)

    def alt(X, Y): i, j = int(np.clip(Y, 0, h - 1)), int(np.clip(X, 0, w - 1)); return Z[i, j], M[i, j], D[i, j]
    for tipo, cu, tam, *res in em.get('adornos', []):
        tt = tam * k; puestos = 0
        for _ in range(cu * 40):
            if puestos >= cu: break
            X, Y = r.uniform(pad, w - pad), r.uniform(pad, h - pad); z, si, dd = alt(X, Y); fl = tipo in ('campo', 'era', 'surco', 'poza')
            if not si or dd < (max(.16 * tt, .5 * isla['playa'] * k) if not fl else .55 * tt): continue
            if any(abs(X - a) < (tt * .62 + b) * (.8 if fl else .62) and abs(Y - e) < (tt * .40 + b * .5) * (1.2 if fl else .8) for a, e, b in oc): continue
            if not fl and abs(X - cz[0] - ex) < ta * em.get('ancho', .62) + tt * .2 and -ta * .95 < Y - cz[1] - ey < tt * .55 + ta * .05: continue
            if fl and abs(X - cz[0] - ex) < ta * .45 and -ta * .3 < Y - cz[1] - ey < ta * .1: continue
            oc.append((X, Y, tt * .5)); puestos += 1; cosas.append((Y + y0 - (1e6 if fl else 0), len(cosas), (tipo, X + x0, Y + y0 - z, tt, res[0] if res else None)))
    for Y, _, q in sorted(cosas, key=lambda q: (q[0], q[1])):
        if q is None:
            z = alt(cz[0] + ex, cz[1] + ey)[0]; E.EMBLEMAS[em['emblema']](E.Pluma(d, c[0] + ex, c[1] + ey - z, ta, v.g * em.get('linea', 1.0), isla['semilla']))
        else: adorno(d, v, r, *q)


def E_cla(c, t):
    return c * (1 - t) + np.float32((255, 253, 240)) * t


def adorno(d, v, r, tipo, x, y, t, color):
    p = E.Pluma(d, x, y, t, v.g * .8, int(r.integers(1 << 30))); c = tuple(color) if color else None; f = r.uniform(.85, 1.15)
    if tipo == 'arbol': E.arbol(p, f, c or E.VERDE)
    elif tipo == 'pino': E.pino(p, f, c or E.VEROSC)
    elif tipo == 'palmera': E.palmera(p, f, c or E.VERDE)
    elif tipo == 'tronco': E.tronco(p, f)
    elif tipo == 'casa': k = int(r.integers(6)); E.casa(p, f, E.PASTEL[k], c or E.TEJADOS[int(r.integers(5))])
    elif tipo == 'roca': E.roca(p, f, .7 * f, c or E.GRIS)
    elif tipo == 'aguja': E.aguja(p, .34, f, c or E.VIDRIO, r.uniform(-.2, .2))
    elif tipo == 'cristal': E.cristal(p, .28, f, c or E.MORADO, r.uniform(-.1, .1)); E.cristal(p.en(.2, -.02), .2, .6 * f, c or E.MORADO, .06)
    elif tipo == 'monte': E.monte(p, 1.1, .8 * f, c or E.VERDE)
    elif tipo == 'loma': E.loma(p, 1.2, .42 * f, c or E.VERDE)
    elif tipo == 'mata': E.mata(p, .5 * f, c or E.VEROSC)
    elif tipo == 'flor': [p.linea([(a, 0), (a, .5)], E.VEROSC, .7) for a in (-.2, .1)]; [p.elip(a, b, .13, .13, c or E.ROSA, 0, .6) for a, b in ((-.2, .55), (.1, .6))]
    elif tipo == 'molino': E.molino(p, f, E.CREMA, r.uniform(0, 90))
    elif tipo in ('campo', 'era', 'surco'):
        col = c or [(252, 226, 140), (170, 214, 130), (232, 190, 120), (206, 224, 150)][int(r.integers(4))]; s = r.uniform(-.12, .12); q = [(-.5, -.26), (.44, -.30 + s), (.52, .24), (-.42, .28 + s)]; p.poli(q, col, 0, .7)
        for a in (.25, .5, .75): p.linea([(q[0][0] * (1 - a) + q[3][0] * a, q[0][1] * (1 - a) + q[3][1] * a), (q[1][0] * (1 - a) + q[2][0] * a, q[1][1] * (1 - a) + q[2][1] * a)], E.osc(col, .84), .7)
    elif tipo == 'poza': p.elip(0, 0, .5, .26, c or E.CIELO, 0, .9); p.linea([(-.28, .06), (.1, .09)], E.BLANCO, .8)


def islote(d, v, q, datos):
    """piedra, banco de arena, aguja o pinar sin nombre"""
    x, y = v.px((q['pos'][0], q['pos'][1])); t = q['m'] * datos['mundo']['escala_islas'] / 1000 * v.E; r = np.random.default_rng(q['semilla']); tp = q['tipo']; g = v.g * .8
    if not (-t < x < v.W * v.S + t and -t < y < v.H * v.S + t): return
    an = np.linspace(0, 2 * math.pi, 12, endpoint=False); ra = .5 * (1 + r.uniform(-.22, .22, 12)); fo = curva(np.c_[np.cos(an) * ra, np.sin(an) * ra * .56], 4) * t; giro = r.uniform(-.4, .4); fo = np.c_[fo[:, 0] * math.cos(giro) - fo[:, 1] * math.sin(giro), fo[:, 0] * math.sin(giro) + fo[:, 1] * math.cos(giro)] + (x, y)
    ar, su = {'arena': ((226, 200, 160), (254, 240, 202)), 'pinar': ((198, 170, 144), (184, 222, 150)), 'roja': ((160, 102, 90), (226, 170, 128)), 'otono': ((160, 102, 90), (236, 190, 126)), 'aguja': ((66, 56, 96), (126, 112, 156)), 'ceniza': ((110, 98, 134), (198, 188, 206))}[tp]
    al = max(2, t * .09); L = lambda p, dy: [(a, b + dy) for a, b in p]
    d.polygon(L(fo + (t * .05, 0), al * .9), fill=E.mez(ar, (80, 80, 130), .35)); d.polygon(L(fo, 0), fill=ar); d.line(L(fo, 0) + L(fo, 0)[:2], fill=E.tinta(ar), width=max(1, int(g))); d.polygon(L(fo, -al), fill=su); d.line(L(fo, -al) + L(fo, -al)[:2], fill=E.tinta(ar), width=max(1, int(g * .8)))
    p = E.Pluma(d, x, y - al, t, g, q['semilla'])
    if tp == 'arena' and q['semilla'] % 3: E.palmera(p.en(r.uniform(-.1, .1), 0), .75)
    elif tp == 'pinar': [E.pino(p.en(a, b), h) for a, b, h in ((-.18, .06, .5), (.16, .04, .56), (0, -.06, .62))]
    elif tp == 'roja': E.roca(p.en(-.1, -.04), .5, .55, (214, 150, 118)); E.roca(p.en(.2, -.1), .32, .30, (200, 134, 108))
    elif tp == 'otono': [E.arbol(p.en(a, b), h, c) for a, b, h, c in ((-.15, .05, .5, (238, 150, 84)), (.14, -.04, .58, (226, 104, 82)))]
    elif tp == 'aguja': [E.aguja(p.en(a, b), w, h, (96, 84, 136), tt) for a, b, w, h, tt in ((-.2, .06, .22, .62, -.2), (.2, .04, .2, .7, .2), (0, -.06, .26, 1.0, .05))]
    elif tp == 'ceniza': E.tronco(p, .7)


# ---------------------------------------------------------------- rutas y decorado

def linea_ruta(datos, r, entera=False):
    """puntos de una ruta en km, con una curva suave; si no es entera, recortados en la orilla de las dos islas dibujadas"""
    I = {i['id']: i for i in datos['islas']}; a, b = [np.asarray(I[r[k]]['pos'], float) for k in ('de', 'a')]; P = [a] + [np.asarray(q, float) for q in r.get('por', [])] + [b]
    if len(P) == 2: n = np.array([-(b - a)[1], (b - a)[0]]); P = [a, (a + b) / 2 + n * r.get('comba', .08), b]
    P = np.array(P); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); sal = []
    for i in range(1, len(Q) - 2):
        t = np.linspace(0, 1, 40, endpoint=False)[:, None]; p0, p1, p2, p3 = Q[i - 1:i + 3]; sal.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    L = np.vstack(sal + [P[-1:]])
    if entera: return L
    f = datos['mundo']['escala_islas'] / 1000; lib = np.ones(len(L), bool)
    for q in (I[r['de']], I[r['a']]):
        k = np.asarray(q['tamano_m'], float) * f / 2 + .07; e = (L - q['pos']) / k; lib &= np.hypot(*e.T) > 1
    return L[lib]


def rutas(im, v, datos, tierra):
    d = ImageDraw.Draw(im)
    for r in sorted(datos['rutas'], key=lambda r: r['tipo'] != 'desvio'):
        if v.tipo == 'movil' and r['tipo'] == 'desvio': continue
        L = linea_ruta(datos, r)
        if len(L) < 3: continue
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(L, axis=0).T))]; pr = r['tipo'] != 'desvio'; paso, lar = (.150, .092) if pr else (.105, .030); esc = {'movil': 1.5, 'mundo': 1.3}.get(v.tipo, 1.0); paso *= esc; lar *= esc; n = int((s[-1] - lar) / paso)
        col, bor = ((236, 92, 92), (255, 252, 240)) if r['tipo'] == 'principal' else (((255, 214, 120), (92, 50, 84)) if r['tipo'] == 'atajo' else ((236, 92, 92), (255, 252, 240)) if r['tipo'] == 'paso' else ((255, 255, 250), None))
        g = v.g * (2.7 if pr else 1.6) * {'movil': 1.25, 'mundo': 1.35 if pr else 1.1}.get(v.tipo, 1)
        for f in ((1, 0) if bor else (0,)):
            for i in range(n + 1):
                a = i * paso + (s[-1] - lar - n * paso) / 2; t = np.linspace(a, a + lar, 5); q = v.px(np.c_[np.interp(t, s, L[:, 0]), np.interp(t, s, L[:, 1])]); gg = g + f * v.g * 1.7; d.line([tuple(p) for p in q], fill=bor if f else col, width=max(1, int(round(gg))), joint='curve')
                for p in (q[0], q[-1]): d.ellipse([p[0] - gg / 2, p[1] - gg / 2, p[0] + gg / 2, p[1] + gg / 2], fill=bor if f else col)


BAJO = ('sombra', 'rapidos', 'remolino', 'engrane')     # van debajo de las islas y de la ruta


def decorado(im, v, datos):
    d = ImageDraw.Draw(im)
    for q in datos['decorado']:
        x, y = v.px(q['pos']); t = q['km'] * v.E * (1.3 if v.tipo == 'movil' else 1); p = E.Pluma(d, x, y, t, v.g, 5)
        if not (-t < x < im.size[0] + t and -t < y < im.size[1] + t): continue
        if q['tipo'] == 'velero':
            for a, b in ((-.62, .0), (-.35, -.08)): p.linea([(a, b), (a + .5, b + .02), (a + 1.0, b)], (255, 255, 250), 1.4)
            E.velero(p, .8, tuple(rgb(q.get('vela', '#fff9ea'))))
        elif q['tipo'] == 'ballena':
            c = tuple(rgb(q.get('color', '#5f94b8'))); p.poli([(-.10, 0), (-.05, .34), (-.42, .52), (-.50, .72), (-.16, .66), (0, .52), (.18, .66), (.50, .70), (.40, .50), (.06, .34), (.12, 0)], c, .4); [p.linea([(-w, y_), (-w * .3, y_ + .05), (w * .4, y_ - .01), (w, y_ + .03)], (255, 255, 250), 1.6) for w, y_ in ((.5, .02), (.32, -.08))]
        elif q['tipo'] == 'nube':
            c = tuple(rgb(q.get('color', '#ffffff'))); som = Image.new('L', im.size, 0) if False else None; p.bolas([(-.42, .02, .15), (-.20, .10, .21), (.08, .14, .25), (.34, .07, .19), (.54, 0, .12), (.0, -.02, .16), (.2, -.02, .15)], c, .9)
            if q.get('rayo'): p.poli([(.06, -.10), (-.08, -.34), (.04, -.34), (-.06, -.62), (.20, -.26), (.08, -.26), (.20, -.10)], E.LUZ, 0, .9, (196, 130, 60)); [p.linea([(a, -.18), (a - .06, -.38)], (224, 236, 244), 1.2) for a in (-.36, -.24, .34, .46)]
        elif q['tipo'] == 'remolino':
            c = tuple(rgb(q.get('color', '#ffffff')))
            for a0 in (0, 120, 240):
                t_ = np.linspace(0, 1, 26); a = np.radians(a0) + t_ * 4.2; rr = .10 + .40 * t_; p.linea([(rr_ * math.cos(b), rr_ * .55 * math.sin(b)) for rr_, b in zip(rr, a)], c, 1.5)
        elif q['tipo'] == 'aves': [p.linea([(a - .16, b + .05), (a - .06, b + .08), (a, b), (a + .06, b + .08), (a + .16, b + .05)], tuple(rgb(q.get('color', '#5a5a8c'))), 1.5) for a, b in ((-.3, .1), (.1, .25), (.35, 0))]
        elif q['tipo'] == 'sombra':   # algo enorme bajo el agua
            m = Image.new('L', im.size, 0); dm = ImageDraw.Draw(m); u = np.linspace(0, 1, 30); X = x + (u - .5) * t * 2; Y = y + np.sin(u * 5.0) * t * .16; w = t * .30 * np.sin(math.pi * u ** .7) ** .9 + 2
            [dm.ellipse([a - b, c_ - b * .7, a + b, c_ + b * .7], fill=255) for a, c_, b in zip(X, Y, w)]; dm.polygon([(X[-1] - t * .1, Y[-1]), (X[-1] + t * .3, Y[-1] - t * .22), (X[-1] + t * .2, Y[-1]), (X[-1] + t * .3, Y[-1] + t * .22)], fill=255); im.paste(Image.new('RGB', im.size, rgb(q.get('color', '#2c2448'))), (0, 0), m.point(lambda z: int(z * .42)))
        elif q['tipo'] == 'rapidos':   # agua que baja por un paso
            r = np.random.default_rng(9); (dx, dy) = q['hacia']; L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
            for i in range(44):
                a, b, l = r.uniform(-.5, .5), r.uniform(-.8, .5), r.uniform(.25, .6); q0 = np.array([x, y]) + t * np.array([ux * b - uy * a * (1.1 - .5 * (b + .8)), uy * b + ux * a * (1.1 - .5 * (b + .8))]); u = np.linspace(0, 1, 9)[:, None]; tira(d, q0 + np.array([ux, uy]) * t * l * u + np.array([-uy, ux]) * t * .03 * np.sin(u * 6 + i), v.g * 1.5 * np.sin(math.pi * u[:, 0]) + .6, (255, 252, 246) if i % 3 else (190, 224, 220))
            for j in range(4):   # al pie del escalon, arcos de espuma
                a = np.linspace(-1, 1, 21); P_ = np.array([x, y]) + t * (np.array([ux, uy]) * (.46 + .11 * j - .20 * a ** 2 + .012 * np.sin(a * 17 + j))[:, None] + np.array([-uy, ux]) * (a * (.36 + .05 * j))[:, None]); tira(d, P_, v.g * (4.4 - j * .95) * np.cos(a * math.pi / 2) ** .6 + .6, (255, 252, 250) if j < 2 else (214, 200, 236))
        elif q['tipo'] == 'engrane':   # dos corrientes que giran al reves y aqui corren juntas
            (tx, ty) = q['hacia']; L = math.hypot(tx, ty); tx, ty = tx / L, ty / L; nx, ny = -ty, tx
            for k, (sep, lar, col) in enumerate(((.17, .50, (255, 255, 250)), (.36, .36, (255, 255, 250)), (-.17, .50, (255, 190, 134)), (-.36, .36, (255, 190, 134)))):
                u = np.linspace(-1, 1, 15); cu = .16 * u ** 2 * (1 if sep > 0 else -1); P_ = np.c_[x + t * (tx * u * lar + nx * (sep + cu)), y + t * (ty * u * lar + ny * (sep + cu))]; g = v.g * (4.6 if k % 2 == 0 else 3.2)
                for gg, c_ in ((g + v.g * 1.6, (50, 104, 122)), (g, col)):
                    e, b = P_[-1], P_[-3]; h = (e - b) / max(1e-6, np.hypot(*(e - b))); m_ = np.array([-h[1], h[0]]); s_ = g * 2.3 + (gg - g); tira(d, P_[:-1], gg * np.linspace(.35, 1, 14), c_); d.polygon([tuple(e + h * s_ * .9), tuple(e - h * s_ * .5 + m_ * s_ * .85), tuple(e - h * s_ * .5 - m_ * s_ * .85)], fill=c_)


# ---------------------------------------------------------------- rotulos

def letra(cual, t):
    f = ImageFont.truetype(AQUI + 'letra/' + {'nombre': 'Overlock-Black.ttf', 'titulo': 'Merienda.ttf'}[cual], int(round(t)))
    if cual == 'titulo': f.set_variation_by_axes([800])
    return f


def ancho(f, s, tr=0):
    return f.getlength(s, features=['-liga']) + tr * max(0, len(s) - 1)


def escribe(d, x, y, s, f, col, halo=None, g=0, tr=0, ancla='mm'):
    """texto centrado en (x, y); tr: aire entre letras"""
    if not tr:
        d.text((x, y), s, font=f, fill=col, stroke_width=g, stroke_fill=halo, anchor=ancla, features=['-liga']); return
    X = x - ancho(f, s, tr) / 2 if ancla[0] == 'm' else x
    for paso in ((1, 0) if g else (0,)):
        q = X
        for c in s: d.text((q, y), c, font=f, fill=halo if paso else col, stroke_width=g if paso else 0, stroke_fill=halo, anchor='l' + ancla[1]); q += f.getlength(c) + tr


def fijos(v, datos):
    """cartelas, cintas y nombres de mar: cajas en pixeles de la imagen final"""
    F = []; Z = datos['zonas']
    if v.tipo in ('mundo', 'movil'):
        for k, q in datos['cartelas' if v.tipo == 'mundo' else 'cartelas_movil'].items(): a, b = v.fin(q[:2]), v.fin(q[2:]); F.append({'que': k, 'caja': [*a, *b], 'texto': k})
        for z in Z: x, y, w, h = z['cinta' if v.tipo == 'mundo' else 'cinta_movil']; a, b = v.fin((x - w / 2, y - h / 2)), v.fin((x + w / 2, y + h / 2)); F.append({'que': 'cinta', 'zona': z['id'], 'caja': [*a, *b], 'texto': z['nombre']})
    else:
        z = next(z for z in Z if z['id'] == v.zona)
        for k, q in (z['cartelas'] if v.cartelas is None else v.cartelas).items(): a, b = v.fin(q[:2]), v.fin(q[2:]); F.append({'que': k, 'zona': z['id'], 'caja': [*a, *b], 'texto': k})
    return F


def rotulos(v, datos):
    """donde va cada nombre: prueba sitios alrededor de la isla y se queda con el que menos tapa. Lo usa tambien comprueba_mundo.py"""
    F = fijos(v, datos); q = 4; oc = np.zeros((v.H // q + 2, v.W // q + 2), np.float32); mm = Image.new('L', (oc.shape[1], oc.shape[0]), 0); d = ImageDraw.Draw(mm); f = datos['mundo']['escala_islas'] / 1000; cajas = {}
    vis = [i for i in datos['islas'] if v.x0 < i['pos'][0] < v.x1 and v.y0 < i['pos'][1] < v.y1]
    for i in vis:
        A = np.vstack(en_mundo(i, i['contorno'], datos)); a, b = v.fin(A.min(0)), v.fin(A.max(0)); em = i['dibujo']; k = f * v.e; ex, ey = v.fin(i['pos']) + np.asarray(em['en']) * k; t = em['talla'] * k; al = i['alto'] * k * .75
        x0, x1 = min(a[0], ex - t * .5), max(b[0], ex + t * .5); y0 = min(a[1] - al, ey - al - t * 1.02); cajas[i['id']] = (x0, y0, x1, b[1])
        [d.polygon([tuple(p / q) for p in v.fin(an) - (0, al * .5)], fill=255) for an in en_mundo(i, i['contorno'], datos)]; d.rectangle([(ex - t * .42) / q, (ey - al - t) / q, (ex + t * .42) / q, (ey - al) / q], fill=255)
    tierra = np.asarray(mm).astype(np.float32) / 255; mr = Image.new('L', mm.size, 0); d = ImageDraw.Draw(mr)
    for r in datos['rutas']:
        L = linea_ruta(datos, r)
        if len(L) > 2 and not (v.tipo == 'movil' and r['tipo'] == 'desvio'): d.line([tuple(p / q) for p in v.fin(L)], fill=255 if r['tipo'] != 'desvio' else 120, width=3)
    for fr in datos['fronteras']:
        if 'linea' in fr: d.line([tuple(p / q) for p in v.fin(fr['linea'])], fill=255, width=max(3, int(.13 * v.e / q)))
    for s in datos['decorado']:
        if s['tipo'] in ('velero', 'ballena', 'engrane', 'rapidos'): x, y = v.fin(s['pos']) / q; t = s['km'] * v.e / q * .42; d.rectangle([x - t, y - t * (1.8 if s['tipo'] == 'velero' else 1), x + t, y + t * (.2 if s['tipo'] == 'velero' else 1)], fill=200)
    for s in datos['islotes']: x, y = v.fin(s['pos']) / q; t = s['m'] * f * v.e / q / 2; d.ellipse([x - t, y - t, x + t, y + t * .6], fill=150)
    oc = tierra * 6 + np.asarray(mr).astype(np.float32) / 255 * 2.6; I = np.pad(np.cumsum(np.cumsum(oc, 0), 1), ((1, 0), (1, 0)))

    def suma(c): x0, y0, x1, y1 = [int(np.clip(t / q, 0, m)) for t, m in zip(c, (I.shape[1] - 1, I.shape[0] - 1) * 2)]; return I[y1, x1] - I[y0, x1] - I[y1, x0] + I[y0, x0]
    sal = []; mar_ = .012 * v.W if v.tipo != 'movil' else .010 * v.W; tapa = [c['caja'] for c in F]
    pide = []
    for p in datos['pasos']:
        if p.get('mudo') or (v.tipo == 'zona' and v.zona not in p['entre']): continue
        x, y = p['rotulo']
        if v.x0 < x < v.x1 and v.y0 < y < v.y1: pide.append((0, 'paso', p, v.letra * (1.22 if v.tipo != 'movil' else 1.12)))
    for fr in datos['fronteras']:
        if v.tipo == 'zona' and v.zona in fr['entre'] and 'rotulo' in fr and v.x0 + .4 < fr['rotulo'][0] < v.x1 - .4 and v.y0 < fr['rotulo'][1] < v.y1: pide.append((0, 'frontera', fr, v.letra * .92))
    for x, y in datos['somera']['rotulos'] if v.tipo != 'movil' else datos['somera']['rotulos'][:1]:
        if v.x0 + .5 < x < v.x1 - .5 and v.y0 + .3 < y < v.y1 - .3 and v.tipo != 'zona': pide.append((0, 'somera', {'id': 'somera', 'nombre': 'La Somera', 'rotulo': [x, y]}, v.letra * 1.35))
    for i in vis:
        c = cajas[i['id']]
        if v.tipo == 'zona' and i['zona'] != v.zona and (c[0] < 40 or c[1] < 40 or c[2] > v.W - 40 or c[3] > v.H - 40): continue   # vecina cortada por el borde: sin nombre
        cl = i.get('clave', 0)
        if v.tipo == 'movil' and cl < 2: continue
        pide.append((2 - min(cl, 2) + 1, 'isla', i, v.letra * ((1.24 if cl else 1.0) if v.tipo != 'movil' else 1.0)))
    for _, que, o, t in sorted(pide, key=lambda p: (p[0], p[2]['id'])):
        fu = letra('nombre' if que not in ('somera', 'frontera') else 'titulo', t); s = o['nombre']; w = ancho(fu, s) + t * .30; h = t * 1.06; sub = ''; fs = None
        if que == 'isla' and v.tipo == 'zona':
            sub = 'nivel %d–%d' % tuple(o['nivel']); ma = o['enemigos'].get('mando') or {}
            if o.get('segura'): sub += ' · base segura'
            elif ma.get('fruta') in FRUTAS: sub += ' · fruta ' + FRUTAS[ma['fruta']]
        elif que == 'paso' and v.tipo == 'zona': sub = o['resumen']
        elif que == 'isla' and v.tipo == 'movil': sub = ''
        if sub: fs = letra('nombre', t * (.66 if o.get('clave') or que == 'paso' else .72)); w = max(w, ancho(fs, sub) + t * .3); h += t * .74
        if que == 'isla':
            x0, y0, x1, y1 = cajas[o['id']]; xm, ym = (x0 + x1) / 2, (y0 + y1) / 2; a = t * .16; C = [(xm, y1 + a + h / 2, 0), (xm, y0 - a - h / 2, .6), (x1 + a + w / 2, ym, .5), (x0 - a - w / 2, ym, .5)]
            for dx in (-.25, .25, -.45, .45): C += [(xm + dx * w, y1 + a + h / 2, .4 + abs(dx)), (xm + dx * w, y0 - a - h / 2, .9 + abs(dx))]
            for dy in (-.35, .35, -.7, .7): C += [(x1 + a + w / 2, ym + dy * (y1 - y0) / 1.4, .6 + abs(dy)), (x0 - a - w / 2, ym + dy * (y1 - y0) / 1.4, .6 + abs(dy))]
            C += [(cx, cy + s_ * k * h * .5, co + .8 * k) for cx, cy, co in list(C[:4]) for s_ in (-1, 1) for k in (.5, 1.0, 1.6)]
        else: x, y = v.fin(o['rotulo']); C = [(x + dx * t, y + dy * t, abs(dx) * .3 + abs(dy) * .5) for dx in (0, -1, 1, -2.2, 2.2, -4, 4) for dy in (0, -1, 1, -2, 2, -3, 3)]
        mejor = None
        for cx, cy, co in C:
            c = (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)
            if c[0] < mar_ + 6 or c[1] < mar_ + 6 or c[2] > v.W - mar_ - 6 or c[3] > v.H - mar_ - 6: continue
            if any(c[0] < b[2] + 5 and b[0] < c[2] + 5 and c[1] < b[3] + 3 and b[1] < c[3] + 3 for b in tapa): continue
            n = co * 14 + suma(c) / (w * h / q / q) * 100
            if que == 'isla':
                if v.tipo != 'movil' and o.get('rotulo') and {'abajo': cy < y1 or not x0 < cx < x1, 'arriba': cy > y0 or not x0 < cx < x1, 'derecha': cx < x1, 'izquierda': cx > x0}[o['rotulo']]: n += 500
                mia, otra = hueco(c, cajas[o['id']]), min([hueco(c, b) for k_, b in cajas.items() if k_ != o['id']] or [1e9]); n += 170 * float(np.clip((mia + t * .55 - otra) / (t * .55), 0, 1.6))
            if mejor is None or n < mejor[0]: mejor = (n, c)
        if mejor is None: sal.append({'que': que, 'id': o['id'], 'texto': s, 'caja': None}); continue
        c = mejor[1]; tapa.append(c); z = None
        if que == 'isla': z = zona_de(datos, o['zona'])['orden']
        sal.append({'que': que, 'id': o['id'], 'texto': s, 'sub': sub, 'caja': [round(k, 1) for k in c], 'tam': t, 'tapa': round(suma(c) / (w * h / q / q), 3), 'zona': z, 'clave': o.get('clave', 0) if que == 'isla' else 0, **({'suya': round(hueco(c, cajas[o['id']]), 1), 'ajena': round(min([hueco(c, b) for k_, b in cajas.items() if k_ != o['id']] or [1e9]), 1)} if que == 'isla' else {})})
    return F, sal


def hueco(a, b):
    """aire entre dos cajas"""
    return math.hypot(max(b[0] - a[2], a[0] - b[2], 0), max(b[1] - a[3], a[1] - b[3], 0))


def zona_de(datos, id):
    return next(z for z in datos['zonas'] if z['id'] == id)


FRUTAS = {}


def oscuro(im, c, tope=138):
    """si el fondo de una caja es oscuro: letra clara con halo morado. En Nacar y en Cobre la letra es siempre oscura"""
    x0, y0, x1, y1 = [int(q) for q in c]; a = np.asarray(im.crop((x0, y0, x1, y1)).resize((16, 8), Image.BOX)).astype(float)
    return float(np.median(a @ (.30, .59, .11))) < tope


def pinta_rotulos(im, v, R):
    d = ImageDraw.Draw(im)
    for r in R:
        if not r['caja']: continue
        x0, y0, x1, y1 = r['caja']; t = r['tam']; x = (x0 + x1) / 2; osc = oscuro(im, r['caja'], 176 if r['zona'] == 3 else 138) and r['zona'] not in (1, 2); col, halo = ((255, 246, 228), (58, 44, 84)) if osc else (TINTA, (255, 253, 244))
        if r['que'] == 'paso': col, halo = ((255, 226, 150), (74, 36, 66)) if osc else ((186, 62, 78), (255, 252, 240))
        if r['que'] == 'somera': escribe(d, x, (y0 + y1) / 2, r['texto'], letra('titulo', t), (122, 164, 164), (240, 246, 232), max(2, int(t * .08))); continue
        if r['que'] == 'frontera': escribe(d, x, (y0 + y1) / 2, r['texto'], letra('titulo', t), *(((226, 214, 244), (64, 50, 96)) if osc else ((138, 92, 84), (255, 250, 236))), max(2, int(t * .11))); continue
        g = max(2, int(round(t * .13))); y = y0 + t * .53; escribe(d, x, y, r['texto'], letra('nombre', t), col, halo, g)
        if r['sub']: k = t * (.66 if r['clave'] or r['que'] == 'paso' else .72); escribe(d, x, y0 + t * 1.06 + t * .28, r['sub'], letra('nombre', k), col, halo, max(2, int(k * .15)))


# ---------------------------------------------------------------- cartelas

def papel(im, c, sem=1, g=1.0, borde=(196, 160, 128)):
    """hoja de papel con el canto comido y su sombra"""
    x0, y0, x1, y1 = c; r = np.random.default_rng(sem); S = 2; w, h = int(x1 - x0), int(y1 - y0); a = 14 * g; P = []
    for (ax, ay), (bx, by) in (((0, 0), (w, 0)), ((w, 0), (w, h)), ((w, h), (0, h)), ((0, h), (0, 0))):
        n = max(4, int(math.hypot(bx - ax, by - ay) / (26 * g))); P += [(ax + (bx - ax) * i / n + r.normal(0, 2.0 * g), ay + (by - ay) * i / n + r.normal(0, 2.0 * g)) for i in range(n)]
    pa = int(20 * g); m = Image.new('L', ((w + 2 * pa) * S, (h + 2 * pa) * S), 0); ImageDraw.Draw(m).polygon([((x + pa) * S, (y + pa) * S) for x, y in P], fill=255); m = m.resize((w + 2 * pa, h + 2 * pa), Image.LANCZOS); o = (int(x0) - pa, int(y0) - pa)
    im.paste(Image.new('RGB', m.size, (96, 96, 140)), (o[0] + int(7 * g), o[1] + int(9 * g)), m.point(lambda q: int(q * .34)))
    n = amplia(r.random((5, 9)), *m.size); n = .6 * n + .4 * amplia(r.random((14, 30)), *m.size); hoja = np.float32(PAPEL)[None, None] * (1 - .045 * suave(.45, .52, n) - .03 * suave(.6, .63, n))[..., None]; D = nd.distance_transform_edt(np.asarray(m) > 127); hoja = hoja * (1 - .10 * np.exp(-D / (10 * g)))[..., None]
    im.paste(Image.fromarray(np.clip(hoja, 0, 255).astype(np.uint8)), o, m); d = ImageDraw.Draw(im); q = [(x + x0, y + y0) for x, y in P]; d.line(q + q[:2], fill=borde, width=max(1, int(2.4 * g)), joint='curve'); i = 9 * g
    d.rectangle([x0 + i, y0 + i, x1 - i, y1 - i], outline=E.mez(borde, PAPEL, .35), width=max(1, int(1.6 * g)))


def cinta(im, c, texto, sub, col, sem=3):
    """cinta de tela con las puntas dobladas"""
    S = 3; x0, y0, x1, y1 = [q * S for q in c]; w, h = x1 - x0, y1 - y0; L = Image.new('RGBA', (int(w + h * .5), int(h * 1.6)), (0, 0, 0, 0)); d = ImageDraw.Draw(L); o = h * .25; cl, os_ = E.cla(col, .12), E.osc(col, .74); ti = E.tinta(col); g = max(2, int(h * .025)); cb = lambda t: h * .13 * math.sin(math.pi * t)
    for s in (0, 1):
        f = (lambda x: x) if not s else (lambda x: w - x); p = [(o + f(-h * .10), h * .48), (o + f(w * .11), h * .48), (o + f(w * .11), h * 1.22), (o + f(-h * .10), h * 1.22), (o + f(h * .16), h * .85)]; d.polygon(p, fill=os_); d.line(p + p[:2], fill=ti, width=g, joint='curve')
    n = 30; ar = [(o + w * .06 + w * .88 * i / n, h * .30 - cb(i / n)) for i in range(n + 1)]; ab = [(x, y + h * .74) for x, y in ar]; p = ar + ab[::-1]; d.polygon(p, fill=cl); d.polygon([(x, y - h * .13) for x, y in ab] + ab[::-1], fill=E.osc(col, .92)); d.line(p + p[:2], fill=ti, width=g, joint='curve')
    ft = letra('titulo', h * (.40 if sub else .5)); esc = min(1, w * .80 / ancho(ft, texto)); ft = letra('titulo', h * (.40 if sub else .5) * esc); bl = (.3 * col[0] + .59 * col[1] + .11 * col[2]) < 150; ct, ha = ((255, 250, 236), ti) if bl else (TINTA, (255, 252, 242))
    n = ancho(ft, texto); x = o + w / 2 - n / 2
    for ch in texto: a = ft.getlength(ch); t = (x + a / 2 - o - w * .06) / (w * .88); d.text((x, h * (.53 if sub else .66) - cb(t)), ch, font=ft, fill=ct, stroke_width=int(h * .022), stroke_fill=ha, anchor='lm'); x += a
    if sub:
        fs = letra('nombre', h * .235); k = min(1, w * .82 / ancho(fs, sub)); fs = letra('nombre', h * .235 * k); x = o + w / 2 - ancho(fs, sub) / 2
        for ch in sub: a = fs.getlength(ch); t = (x + a / 2 - o - w * .06) / (w * .88); d.text((x, h * .87 - cb(t)), ch, font=fs, fill=ct, anchor='lm'); x += a
    L = L.resize((L.size[0] // S, L.size[1] // S), Image.LANCZOS); so = Image.new('RGBA', L.size, (70, 60, 120, 0)); so.putalpha(L.getchannel('A').point(lambda q: int(q * .30))); q = (int(c[0] - o / S), int(c[1])); im.paste(so.convert('RGB'), (q[0] + 5, q[1] + 7), so); im.paste(L.convert('RGB'), q, L)


def rosa(im, c):
    """rosa de los vientos; en el centro, las tres lunas"""
    S = 3; w = int(min(c[2] - c[0], c[3] - c[1])); L = Image.new('RGBA', (w * S, w * S), (0, 0, 0, 0)); d = ImageDraw.Draw(L); m = w * S / 2; R = m * .80; p = E.Pluma(d, m, m, R, max(2, w * S * .0042), 1)
    d.ellipse([m - R * 1.0, m - R * 1.0, m + R * 1.0, m + R * 1.0], fill=(255, 250, 236, 235)); [p.linea(E.ov(0, 0, r, r) + E.ov(0, 0, r, r)[:1], (196, 160, 128), g) for r, g in ((1.0, 1.6), (.93, .8), (.62, .9))]
    for k in range(72): a = math.radians(5 * k); r0 = .93; r1 = .865 if k % 6 == 0 else .895; p.linea([(r0 * math.cos(a), r0 * math.sin(a)), (r1 * math.cos(a), r1 * math.sin(a))], (170, 130, 116), .9)
    for k, (r, w_, c1, c2) in enumerate([(.60, .13, (252, 214, 150), (232, 170, 112))] * 4 + [(.86, .17, (178, 226, 214), (98, 156, 178))] * 4):
        a = math.radians(90 * k + (45 if k < 4 else 0)); u, n = np.array([math.cos(a), math.sin(a)]), np.array([-math.sin(a), math.cos(a)]); t = u * r; b = u * w_
        if k == 5: c1, c2 = (250, 164, 150), (222, 100, 104)
        p.poli([(0, 0), tuple(b + n * w_), tuple(t)], c1, 0, .9, (120, 90, 120)); p.poli([(0, 0), tuple(b - n * w_), tuple(t)], c2, 0, .9, (120, 90, 120))
    for a, col in ((90, (250, 242, 244)), (210, E.COBRE), (330, (74, 56, 88))): x, y = .085 * math.cos(math.radians(a)), .085 * math.sin(math.radians(a)); p.elip(x, y, .085, .085, col, .3, 1.0)
    f = letra('titulo', w * S * .085)
    for s, x, y in (('N', 0, 1.0), ('S', 0, -1.0), ('E', 1.0, 0), ('O', -1.0, 0)): d.text((m + x * R * 1.10, m - y * R * 1.10), s, font=f, fill=(196, 74, 84) if s == 'N' else TINTA, stroke_width=int(w * S * .009), stroke_fill=(255, 252, 240), anchor='mm')
    L = L.resize((w, w), Image.LANCZOS); im.paste(L.convert('RGB'), (int((c[0] + c[2] - w) / 2), int((c[1] + c[3] - w) / 2)), L)


def peligro(d, x, y, n, t, col):
    """de una a tres llamas"""
    for i in range(3): p = E.Pluma(d, x + i * t * .92, y + t * .5, t, max(1, t * .05), 1); (E.llama(p, 0, 0, 1.0) if i < n else p.poli([(-.24, .2), (-.18, .5), (0, .85), (.2, .52), (.24, .2), (.1, .02), (-.1, .02)], E.mez(PAPEL, (190, 170, 160), .35), 0, .8, (206, 184, 168)))


def cartelas(im, v, datos, F):
    d = ImageDraw.Draw(im); Z = {z['id']: z for z in datos['zonas']}
    for c in F:
        x0, y0, x1, y1 = c['caja']; w, h = x1 - x0, y1 - y0
        if c['que'] == 'titulo':
            papel(im, c['caja'], 5, v.W / 4096 * 1.3); d = ImageDraw.Draw(im); T = datos['titulo']; mv = v.tipo == 'movil'; t = h * (.36 if mv else .30); k = min(1, w * .88 / max(ancho(letra('titulo', t), s) for s in T)); f = letra('titulo', t * k)
            for i, s in enumerate(T): escribe(d, x0 + w / 2, y0 + h * ((.30 if mv else .27) + (.40 if mv else .29) * i), s, f, (190, 78, 84) if i else TINTA)
            if mv: continue
            f = letra('nombre', h * .115 * min(1, w * .9 / ancho(letra('nombre', h * .115), datos['subtitulo']))); escribe(d, x0 + w / 2, y0 + h * .83, datos['subtitulo'], f, (124, 100, 120))
        elif c['que'] == 'leyenda':
            papel(im, c['caja'], 8, v.W / 4096 * 1.3); d = ImageDraw.Draw(im); n = len(datos['zonas']); a = h * .92 / n
            for i, z in enumerate(datos['zonas']):
                y = y0 + h * .04 + a * (i + .5); ag = [rgb(q) for q in z['paleta']['agua']]; r = a * .36; X = x0 + w * .035 + r; S = 4; b = Image.new('RGBA', (int(2 * r * S), int(2 * r * S)), (0, 0, 0, 0)); q = ImageDraw.Draw(b)
                for k in range(4): e = r * S * (1 - .24 * k); q.ellipse([r * S - e, r * S - e, r * S + e - 1, r * S + e - 1], fill=ag[min(len(ag) - 1, 1 + k)], outline=rgb(z['paleta']['borde']), width=max(1, int(S * r * .035)))
                b = b.resize((int(2 * r), int(2 * r)), Image.LANCZOS); im.paste(b.convert('RGB'), (int(X - r), int(y - r)), b); tx = X + r + w * .025; f = letra('titulo', a * .40); k = min(1, (w * .53) / ancho(f, z['nombre'])); f = letra('titulo', a * .40 * k)
                escribe(d, tx, y - a * .17, z['nombre'], f, E.osc(rgb(z['paleta']['tinta']), 1, 0), ancla='lm'); s = '%s · niveles %d–%d' % (z['rotulo_peligro'], *z['nivel']); f = letra('nombre', a * .27); f = letra('nombre', a * .27 * min(1, w * .60 / ancho(f, s))); escribe(d, tx, y + a * .22, s, f, TINTA, ancla='lm'); peligro(d, x1 - w * .205, y, z['orden'], a * .52, None)
        elif c['que'] == 'rosa': rosa(im, c['caja'])
        elif c['que'] == 'cinta':
            z = Z[c['zona']]; cinta(im, c['caja'], z['nombre'], '%s · niveles %d–%d' % (z['rotulo_peligro'], *z['nivel']), rgb(z['paleta']['cinta'])); d = ImageDraw.Draw(im)
        elif c['que'] == 'simbolos':
            papel(im, c['caja'], 12, 1.0); d = ImageDraw.Draw(im); fi = [('ruta', 'Ruta principal'), ('desvio', 'Desvío opcional'), ('atajo', 'Atajo')]; a = h / (len(fi) + .5); f = letra('nombre', a * .56)
            for i, (k, s) in enumerate(fi):
                y = y0 + a * (i + .75); L = w * .20; X = x0 + w * .07
                if k == 'desvio': [d.ellipse([X + L * j / 4 - 4, y - 4, X + L * j / 4 + 4, y + 4], fill=(255, 255, 255), outline=(150, 140, 170), width=2) for j in range(5)]
                else: [d.line([(X + L * j / 3, y), (X + L * j / 3 + L * .22, y)], fill=(236, 92, 92) if k == 'ruta' else (222, 160, 60), width=8) for j in range(3)]
                escribe(d, X + L + w * .07, y, s, f, TINTA, ancla='lm')


def marco(im, v):
    """marco graduado: cada tramo, un kilometro"""
    d = ImageDraw.Draw(im); m = int(.0085 * v.W); d.rectangle([0, 0, v.W - 1, v.H - 1], outline=PAPEL, width=m)
    for eje, a, b, L in ((0, v.x0, v.x1, v.W), (1, v.y0, v.y1, v.H)):
        for k in range(int(math.floor(a)), int(math.ceil(b)) + 1):
            if k % 2: continue
            p, q = max(m * .3, (k - a) * v.e), min(L - m * .3, (k + 1 - a) * v.e)
            if q <= p: continue
            for o in (m * .32, (v.H if eje == 0 else v.W) - m * .72): d.rectangle([p, o, q, o + m * .40] if eje == 0 else [o, p, o + m * .40, q], fill=(142, 128, 172))
    d.rectangle([m, m, v.W - 1 - m, v.H - 1 - m], outline=(142, 128, 172), width=max(1, m // 14)); d.rectangle([0, 0, v.W - 1, v.H - 1], outline=(142, 128, 172), width=max(1, m // 14))


# ---------------------------------------------------------------- todo junto

def distancia_costa(v, datos):
    w, h = v.W // 2, v.H // 2; m = Image.new('L', (w, h), 0); d = ImageDraw.Draw(m)
    for i in datos['islas']: [d.polygon([tuple(p / 2) for p in v.fin(a)], fill=255) for a in en_mundo(i, costa(i), datos)]; [d.polygon([tuple(p / 2) for p in v.fin(a)], fill=0) for a in en_mundo(i, costa(i, True), datos)]
    f = datos['mundo']['escala_islas'] / 1000
    for s in datos['islotes']: x, y = v.fin(s['pos']) / 2; t = s['m'] * f * v.e / 4; d.ellipse([x - t, y - t * .56, x + t, y + t * .62], fill=255)
    return (nd.distance_transform_edt(np.asarray(m) < 128) / v.e * 2).astype(np.float32)


def pinta(v, datos, dice=print):
    t0 = time.time(); FRUTAS.update(datos['poder']['frutas_nombre']); F, R = rotulos(v, datos); ti = distancia_costa(v, datos); im = mar(v, datos, ti); im = im.resize((v.W * v.S, v.H * v.S), Image.BICUBIC); dice(v.nombre, 'mar %.0f s' % (time.time() - t0))
    corrientes(im, v, datos, ti); bordes(im, v, datos); fronteras(im, v, datos); decorado(im, v, {'decorado': [q for q in datos['decorado'] if q['tipo'] in BAJO]}); oleaje(im, v, datos, ti, [c['caja'] for c in F] + [r['caja'] for r in R if r['caja']]); rutas(im, v, datos, ti); dice(v.nombre, 'líneas %.0f s' % (time.time() - t0))
    d = ImageDraw.Draw(im); cosas = [(q['pos'][1], 0, q) for q in datos['islotes']] + [(i['pos'][1] + i['tamano_m'][1] * .0008, 1, i) for i in datos['islas']]
    for _, k, q in sorted(cosas, key=lambda q: (q[0], q[1])):
        if k: pinta_isla(im, v, q, datos)
        else: islote(d, v, q, datos)
    decorado(im, v, {'decorado': [q for q in datos['decorado'] if q['tipo'] not in BAJO]}); dice(v.nombre, 'islas %.0f s' % (time.time() - t0)); im = im.resize((v.W, v.H), Image.LANCZOS)
    cartelas(im, v, datos, F); pinta_rotulos(im, v, R)
    marco(im, v)
    if v.tira:   # lo que queda fuera del crater (Los Rebotes), debajo y a mayor escala
        im2, R2 = pinta(v.tira, datos, dice); hoja = Image.new('RGB', (v.W, v.H + im2.size[1] - int(.004 * v.W)), PAPEL); hoja.paste(im, (0, 0)); hoja.paste(im2, (0, v.H - int(.004 * v.W))); im = hoja; R = R + R2
    return im, R


NO_SE_DIBUJA = {'motivo', 'lugares', 'paisaje', 'emblema_texto', 'que_es', 'por_que_no', 'como', 'caracter', 'clima', 'idea', 'unidades', 'prioridad', 'estado', 'vecinas', 'regla', 'tipos'}


def huella(o=None):
    """resumen de lo que se dibuja del JSON: va dentro de cada PNG, y asi se sabe si un mapa se ha quedado viejo"""
    limpia = lambda q: {k: limpia(v) for k, v in q.items() if k not in NO_SE_DIBUJA} if isinstance(q, dict) else [limpia(v) for v in q] if isinstance(q, list) else q
    return hashlib.sha1(json.dumps(limpia(o or carga()), sort_keys=True).encode()).hexdigest()[:16]


def guarda(im, nombre, tope=7.6):
    """PNG; si pasa del tope en MB, con paleta"""
    ruta = AQUI + nombre + '.png'; inf = PngInfo(); inf.add_text('mundo', huella())
    for paso in (1, 2, 3, 4, 6, 8)[im.size[0] > 3000:]:   # el grande nunca cabe a la primera
        (im if paso == 1 else im.point([min(255, int(round(q / paso)) * paso) for q in range(256)] * 3)).save(ruta, compress_level=9, pnginfo=inf)
        if os.path.getsize(ruta) <= tope * 1e6: break
    return os.path.getsize(ruta) / 1e6, paso


if __name__ == '__main__':
    datos = carga(); V = vistas(datos)
    for n in sys.argv[1:] or list(V):
        t = time.time(); im, R = pinta(V[n], datos); mb = guarda(im, n); print('%s: %d x %d, %.1f MB (paso %d), %.0f s; sin sitio: %s' % (n, *im.size, *mb, time.time() - t, [r['texto'] for r in R if not r['caja']] or 'nada'))
