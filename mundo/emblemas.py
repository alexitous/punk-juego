"""Miniaturas del mapa: arboles, casas, montes y el emblema de cada isla.
Formas planas con dos tonos (la luz viene de la izquierda) y linea fina de su propio color, nunca negra.
Cada emblema se dibuja en su propio sistema: x a la derecha, y hacia arriba, la base en y = 0 y mas o menos un cuadro de lado 1."""
import math
import numpy as np

CREMA, BLANCO, HUESO = (255, 249, 234), (255, 255, 255), (244, 234, 212)
CORAL, ROSA, MELOC = (238, 130, 122), (246, 184, 190), (250, 196, 150)
AMAR, ORO, MOST = (252, 220, 130), (238, 190, 92), (222, 168, 84)
MENTA, VERDE, VEROSC, OLIVA = (172, 226, 194), (142, 208, 128), (94, 170, 126), (170, 186, 104)
CIELO, AZUL, MAR, NOCHE = (164, 214, 238), (112, 152, 214), (84, 170, 196), (88, 92, 156)
LAVA_, MORADO, CIRUELA = (204, 188, 236), (164, 130, 208), (118, 90, 150)
MADERA, PARDO, TEJA, LADR = (196, 148, 108), (150, 108, 90), (226, 126, 92), (214, 142, 112)
PIEDRA, GRIS, PIZARRA = (214, 214, 228), (174, 178, 200), (120, 132, 176)
COBRE, CARDEN, BRONCE = (224, 146, 98), (112, 190, 168), (206, 156, 92)
CENIZA, BASALTO, VIDRIO, HIERRO = (208, 202, 214), (104, 92, 128), (76, 66, 108), (122, 120, 150)
BRASA, FUEGO, LUZ = (244, 112, 74), (255, 170, 78), (255, 232, 150)
PASTEL = [(250, 200, 176), (246, 180, 176), (206, 190, 236), (178, 222, 208), (252, 232, 176), (250, 246, 236)]
TEJADOS = [(226, 126, 92), (112, 130, 186), (150, 122, 176), (108, 176, 146), (214, 104, 104)]


def mez(a, b, t):
    return tuple(int(round(p + (q - p) * t)) for p, q in zip(a, b))


def osc(c, f=.80, t=.17):
    """el tono de sombra: mas oscuro y hacia el violeta"""
    return mez(tuple(int(v * f) for v in c), (74, 62, 132), t)


def cla(c, t=.45):
    return mez(c, (255, 253, 240), t)


def tinta(c):
    return mez(tuple(int(v * .50) for v in c), (66, 56, 108), .45)


def recorta(pts, lim, inc, ym):
    """parte del poligono que queda a la derecha de una recta algo inclinada"""
    f = lambda p: p[0] + inc * (p[1] - ym) - lim
    sal = []
    for a, b in zip(pts, pts[1:] + pts[:1]):
        fa, fb = f(a), f(b)
        if fa >= 0: sal.append(a)
        if (fa >= 0) != (fb >= 0):
            t = fa / (fa - fb); sal.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return sal


def ov(cx, cy, rx, ry, a0=0.0, a1=360.0, n=26):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + (a1 - a0 < 359.9))]


class Pluma:
    """d: ImageDraw; (x, y): donde cae el origen, en pixeles; u: pixeles por unidad; g: grueso de la linea"""

    def __init__(s, d, x, y, u, g=2.0, sem=0):
        s.d, s.x, s.y, s.u, s.g, s.sem = d, x, y, u, g, sem
        s.r = np.random.default_rng(sem)

    def en(s, x, y, k=1.0):
        return Pluma(s.d, s.x + x * s.u, s.y - y * s.u, s.u * k, s.g, int(s.r.integers(1 << 30)))

    def q(s, pts):
        return [(s.x + a * s.u, s.y - b * s.u) for a, b in pts]

    def linea(s, pts, col, g=1.0):
        w = max(1, int(round(s.g * g))); Q = s.q(pts)
        s.d.line(Q, fill=col, width=w, joint='curve')
        if w > 3:
            for x, y in (Q[0], Q[-1]): s.d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=col)

    def poli(s, pts, col, som=.38, lin=1.0, tin=None, inc=.22):
        s.d.polygon(s.q(pts), fill=col)
        if som:
            xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
            c = recorta(list(pts), max(xs) - (max(xs) - min(xs)) * som, inc, (max(ys) + min(ys)) / 2)
            if len(c) > 2: s.d.polygon(s.q(c), fill=osc(col))
        if lin: s.linea(list(pts) + list(pts[:2]), tin or tinta(col), lin)

    def rect(s, x0, y0, x1, y1, col, som=.34, lin=1.0, tin=None):
        s.poli([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], col, som, lin, tin, 0.0)

    def elip(s, cx, cy, rx, ry, col, som=.34, lin=1.0, tin=None):
        s.poli(ov(cx, cy, rx, ry), col, 0, 0)
        if som:   # sombra en media luna
            a = ov(cx, cy, rx, ry, -112, 52, 16); b = ov(cx - rx * som * 1.1, cy + ry * som * .8, rx * .98, ry * .98, 40, -100, 16)
            s.d.polygon(s.q(a + b), fill=osc(col))
        if lin: s.linea(ov(cx, cy, rx, ry) + ov(cx, cy, rx, ry)[:1], tin or tinta(col), lin)

    def bolas(s, bb, col, lin=1.0, som=True):
        """varias bolas unidas en una sola mancha: copas, humo, nubes"""
        g = s.g * lin / s.u
        for f, c in ((g, tinta(col)), (0, osc(col) if som else col)):
            for x, y, r in bb: s.d.ellipse([s.x + (x - r - f) * s.u, s.y - (y + r + f) * s.u, s.x + (x + r + f) * s.u, s.y - (y - r - f) * s.u], fill=c)
        if som:
            for x, y, r in bb:
                k = r * .80; X, Y = x - r * .17, y + r * .17
                s.d.ellipse([s.x + (X - k) * s.u, s.y - (Y + k) * s.u, s.x + (X + k) * s.u, s.y - (Y - k) * s.u], fill=col)


# ---------------------------------------------------------------- adornos

def arbol(p, h, col=VERDE):
    p.rect(-.05 * h, 0, .05 * h, .42 * h, MADERA, lin=.6)
    p.bolas([(-.20 * h, .50 * h, .19 * h), (.20 * h, .50 * h, .19 * h), (0, .70 * h, .26 * h)], col, .8)


def pino(p, h, col=VEROSC):
    p.rect(-.04 * h, 0, .04 * h, .2 * h, PARDO, lin=.5)
    for y, w in ((.12, .30), (.36, .24), (.60, .17)):
        p.poli([(-w * h, y * h), (w * h, y * h), (0, (y + .40) * h)], col, lin=.7)


def palmera(p, h, col=VERDE):
    p.linea([(0, 0), (.04 * h, .3 * h), (.12 * h, .66 * h)], tinta(MADERA), 2.6); p.linea([(0, 0), (.04 * h, .3 * h), (.12 * h, .66 * h)], MADERA, 1.5)
    for a in (-10, 35, 80, 125, 170, 205, -40):
        c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); L = .36 * h
        p.poli([(.12 * h, .66 * h), (.12 * h + c * L * .5 - s_ * .06 * h, .66 * h + s_ * L * .5 + .09 * h), (.12 * h + c * L, .66 * h + s_ * L - .08 * h), (.12 * h + c * L * .5, .66 * h + s_ * L * .5 - .01 * h)], col if a % 2 else osc(col, .9), 0, .5)


def tronco(p, h, col=(238, 232, 236)):
    p.linea([(0, 0), (0, h * .9)], tinta(col), 2.2); p.linea([(0, 0), (0, h * .9)], col, 1.2)
    for a, b, c in ((.45, .22, .75), (.6, -.2, .92), (.34, -.16, .55)):
        p.linea([(0, a * h), (b * h, c * h)], tinta(col), 1.6); p.linea([(0, a * h), (b * h, c * h)], col, .9)


def monte(p, w, h, col=VERDE, nieve=None, pico=0.0):
    q = p.r.uniform(-.06, .06, 8)
    pts = [(-.5 * w, 0), (-.32 * w, (.34 + q[0]) * h), (-.17 * w, (.62 + q[1]) * h), ((-.05 + pico) * w, h), ((.08 + pico) * w, (.90 + q[2]) * h), (.22 * w, (.56 + q[3]) * h), (.36 * w, (.28 + q[4]) * h), (.5 * w, 0)]
    p.poli(pts, col, .52, 1, inc=-.35)
    if nieve: p.poli([pts[2], pts[3], pts[4], ((.13) * w, .74 * h), (.02 * w, .66 * h), (-.06 * w, .76 * h)], nieve, .4, .7, inc=-.3)
    else: p.linea([(-.05 * w, .86 * h), (.0, .62 * h), (-.05 * w, .4 * h)], tinta(col), .6)


def loma(p, w, h, col=VERDE):
    p.poli(ov(0, 0, .5 * w, h, 0, 180, 14), col, .42, .9, inc=-.2)


def casa(p, h, pared=CREMA, tejado=TEJA, w=None, pisos=1):
    w = w or .8 * h; a = .52 * h if pisos == 1 else .66 * h
    p.rect(-w / 2, 0, w / 2, a, pared, .40, .8)
    p.poli([(-w * .60, a), (w * .60, a), (w * .30, h), (-w * .30, h)], tejado, .40, .8, inc=0)
    v = osc(CIELO, .8, .2)
    for i in range(pisos):
        y = a * (i + .5) / pisos
        for x in (-.24, .16): p.d.rectangle([p.x + x * w * p.u - .05 * w * p.u, p.y - (y + .09 * h) * p.u, p.x + x * w * p.u + .08 * w * p.u, p.y - (y - .07 * h) * p.u], fill=v)


def torre(p, w, h, col=PIEDRA, tejado=PIZARRA):
    p.rect(-w / 2, 0, w / 2, h * .74, col, .4, .9); p.poli([(-w * .66, h * .74), (w * .66, h * .74), (0, h)], tejado, .4, .9, inc=0)
    p.d.ellipse([p.x - w * .14 * p.u, p.y - h * .60 * p.u, p.x + w * .14 * p.u, p.y - h * .48 * p.u], fill=NOCHE)


def molino(p, h, col=CREMA, asp=0):
    p.poli([(-.17 * h, 0), (.17 * h, 0), (.11 * h, .58 * h), (-.11 * h, .58 * h)], col, .4, .9); p.poli([(-.14 * h, .58 * h), (.14 * h, .58 * h), (0, .76 * h)], TEJA, .4, .9)
    for k in range(4):
        a = math.radians(asp + 90 * k + 20); c, s_ = math.cos(a), math.sin(a); L = .42 * h; o = (0, .60 * h); t = .07 * h
        p.poli([(o[0] + c * L * .18, o[1] + s_ * L * .18), (o[0] + c * L, o[1] + s_ * L), (o[0] + c * L - s_ * t * 1.6, o[1] + s_ * L + c * t * 1.6), (o[0] + c * L * .18 - s_ * t, o[1] + s_ * L * .18 + c * t)], BLANCO, 0, .7, tinta(MADERA))


def roca(p, w, h, col=GRIS):
    q = p.r.uniform(-.08, .08, 5)
    p.poli([(-.5 * w, 0), (-.42 * w, (.5 + q[0]) * h), (-.12 * w, (.95 + q[1]) * h), (.2 * w, (.86 + q[2]) * h), (.46 * w, (.42 + q[3]) * h), (.5 * w, 0)], col, .45, .8, inc=-.3)


def aguja(p, w, h, col=VIDRIO, tuerce=.12):
    p.poli([(-.5 * w, 0), (-.30 * w + tuerce * w, .62 * h), (tuerce * 2.2 * w, h), (.26 * w + tuerce * w, .52 * h), (.5 * w, 0), (.12 * w, -.16 * w), (-.2 * w, -.14 * w)], col, .46, .9, inc=-.1)
    p.linea([(-.08 * w, .08 * h), (tuerce * 1.8 * w, .80 * h)], cla(col, .5), .7)


def cristal(p, w, h, col=MORADO, t=0.0):
    p.poli([(-.5 * w, 0), (-.5 * w + t, .68 * h), (t * 1.4, h), (.5 * w + t, .62 * h), (.5 * w, 0)], col, .42, .9, inc=0)
    p.poli([(-.5 * w + t, .68 * h), (t * 1.4, h), (t * .9 + .02 * w, .56 * h)], cla(col, .55), 0, .6)


def mata(p, h, col=VEROSC):
    for a in (-.35, -.1, .15, .4): p.linea([(0, 0), (a * h * .5, h * .6), (a * h, h)], col, .9)


def humo(p, x, y, k=1.0, col=(236, 232, 240)):
    p.bolas([(x, y, .055 * k), (x + .05 * k, y + .09 * k, .075 * k), (x + .13 * k, y + .19 * k, .10 * k)], col, .7)


def bandera(p, x, y, h, col=CORAL, w=.20):
    p.linea([(x, y), (x, y + h)], tinta(MADERA), 1.1)
    p.poli([(x, y + h), (x + w, y + h - w * .22), (x + w * .72, y + h - w * .42), (x + w, y + h - w * .72), (x, y + h - w * .58)], col, .4, .7)


def velero(p, h=1.0, vela=CREMA, casco=MADERA):
    p.poli([(-.42 * h, .16 * h), (.46 * h, .16 * h), (.30 * h, 0), (-.28 * h, 0)], casco, .4, .9)
    p.linea([(0, .16 * h), (0, h)], tinta(MADERA), 1.1)
    p.poli([(.03 * h, .96 * h), (.40 * h, .26 * h), (.03 * h, .24 * h)], vela, .4, .9); p.poli([(-.03 * h, .84 * h), (-.03 * h, .25 * h), (-.32 * h, .28 * h)], CORAL, .4, .9)


def llama(p, x, y, h):
    p.poli([(x - .30 * h, y + .22 * h), (x - .24 * h, y + .55 * h), (x - .10 * h, y + .46 * h), (x, y + h), (x + .14 * h, y + .52 * h), (x + .25 * h, y + .62 * h), (x + .28 * h, y + .20 * h), (x + .12 * h, y), (x - .14 * h, y)], BRASA, .3, .9)
    p.poli([(x - .14 * h, y + .16 * h), (x - .02 * h, y + .58 * h), (x + .15 * h, y + .16 * h), (x, y + .03 * h)], LUZ, 0, 0)


# ---------------------------------------------------------------- Mar de Nacar

def e_albada(p):
    """la isla de partida entera: monte y cuartel al norte, villa en medio, puerto al oeste, canales al este, huertas y arboles gigantes al sur"""
    m = p.en(-.02, .73); monte(m, .62, .40, (164, 220, 118)); monte(p.en(.20, .74), .30, .20, (146, 208, 120))
    c = p.en(0, .69); c.rect(-.20, 0, .20, .085, (238, 240, 248), .3, .7); c.poli([(-.22, .085), (.22, .085), (.18, .13), (-.18, .13)], PIZARRA, .4, .7); c.rect(-.045, 0, .045, .15, (238, 240, 248), .4, .7); c.poli([(-.06, .15), (.06, .15), (0, .21)], PIZARRA, .4, .7); bandera(c, 0, .2, .10, CORAL, .09)
    for y in (.545, .435): p.linea([(.10, y), (.28, y + .014), (.41, y)], tinta(MAR), 5.0); p.linea([(.10, y), (.28, y + .014), (.42, y)], CIELO, 3.6)
    for x, y, t in ((-.27, .535, 1), (-.27, .455, 1)): p.linea([(x, y), (x - .13, y)], tinta(MADERA), 2.4); p.linea([(x, y), (x - .13, y)], MADERA, 1.4)
    q = [(-.17, .60, 0), (-.06, .615, 1), (.05, .61, 2), (.15, .60, 3), (-.20, .52, 4), (.09, .485, 5), (.20, .478, 1), (-.21, .43, 2), (-.09, .405, 3), (.03, .40, 0), (.14, .415, 4), (.27, .585, 0)]
    for i, (x, y, k) in enumerate(q): casa(p.en(x, y), .115 if i % 3 else .135, PASTEL[k], TEJADOS[(k + i) % 5], .085, 2)
    p.elip(-.03, .505, .085, .030, (226, 224, 236), 0, .7); torre(p.en(-.115, .50), .055, .20, CREMA, PIZARRA)
    for x, k in ((.215, CORAL), (.275, AMAR)): p.en(x, .385).poli([(-.03, .03), (.03, .03), (.022, .055), (-.022, .055)], k, .4, .7)
    for i, (x, y) in enumerate(((-.21, .315), (-.07, .325), (.08, .325), (.22, .315), (-.14, .255), (.01, .262), (.16, .255))): p.poli([(x - .068, y), (x + .058, y), (x + .072, y + .045), (x - .054, y + .045)], (AMAR, VERDE, MELOC, MENTA, OLIVA, AMAR, VERDE)[i], 0, .6); [p.linea([(x - .06 + k, y + .015), (x - .05 + k, y + .034)], VEROSC, .7) for k in (.02, .05, .08)]
    molino(p.en(-.275, .20), .20, CREMA, 10); molino(p.en(.285, .195), .19, CREMA, 40); molino(p.en(.02, .285), .13, CREMA, 65)
    for x, y, h in ((-.15, .085, .20), (.16, .08, .205), (.01, .015, .235)):
        t = p.en(x, y); t.poli([(-.034, 0), (-.017, .03), (-.014, h * .6), (.014, h * .6), (.017, .03), (.038, 0)], (222, 236, 216), .4, .8)
        t.bolas([(-.055, h * .62, .046), (.055, h * .62, .046), (0, h * .72, .064), (-.034, h * .86, .043), (.034, h * .86, .043)], (178, 230, 164), .9)
    for x, y in ((-.235, .075), (.245, .07)): casa(p.en(x, y), .065, BLANCO, LAVA_, .055)


def e_socaire(p):
    p.rect(-.42, 0, .42, .26, HUESO, .3); [p.rect(x - .05, .07, x + .05, .19, LUZ, 0, .7) for x in (-.28, -.10, .10, .28)]
    p.poli([(-.60, .24), (.62, .24), (.50, .50), (.30, .66), (-.20, .68), (-.46, .52)], MADERA, .4)
    for y in (.36, .50): p.linea([(-.54 + (y - .24) * .5, y), (.56 - (y - .24) * .5, y)], tinta(MADERA), .7)
    p.linea([(-.40, .70), (.45, .67)], tinta(PARDO), 2.4); p.rect(.18, .60, .28, .86, LADR); humo(p, .24, .92, .9)
    for x in (-.30, -.10, .10, .30): p.elip(x, .24 - .02, .035, .045, CORAL, 0, .7)


def e_migas(p):
    casa(p.en(.08, 0), .62, CREMA, CORAL, .5); bandera(p, .26, .30, .62, AMAR, .30)
    p.linea([(-.75, .02), (-.35, .06), (-.18, .02)], tinta(MADERA), 2.6); p.linea([(-.75, .02), (-.35, .06), (-.18, .02)], MADERA, 1.5)


def e_tendal(p):
    roca(p.en(-.62, 0), .34, .86, PIEDRA); roca(p.en(.64, 0), .36, .96, PIEDRA)
    for y0, y1, sag in ((.80, .88, .16), (.50, .54, .12)):
        n = 5; pts = [(-.52 + 1.06 * t, y0 + (y1 - y0) * t - sag * 4 * t * (1 - t) * .5) for t in np.linspace(0, 1, 11)]
        for i in range(n):
            a, b = pts[2 * i], pts[2 * i + 2]; c = (CORAL, AMAR, LAVA_, MENTA, CIELO)[(i + (y0 < .6) * 2) % 5]
            p.poli([(a[0] + .015, a[1]), (b[0] - .015, b[1]), (b[0] - .03, b[1] - .27), (a[0] + .03, a[1] - .24)], c, .35, .8)
        p.linea(pts, tinta(MADERA), .9)


def e_faro(p):
    t = .10
    f = lambda y: t * y * 1.6
    pts = [(-.20, 0), (.20, 0), (.12 + f(.72), .72), (-.12 + f(.72), .72)]; p.poli(pts, BLANCO)
    for y in (.12, .36, .58): h = .11; a = .20 - .11 * y; b = .20 - .11 * (y + h); p.poli([(-a + f(y), y), (a + f(y), y), (b + f(y + h), y + h), (-b + f(y + h), y + h)], CORAL, .38, .6)
    p.rect(-.17 + f(.74), .72, .17 + f(.74), .77, PIZARRA, .3, .8); p.elip(f(.86), .87, .125, .115, LUZ, 0); p.elip(f(.86) - .02, .87, .055, .075, NOCHE, 0, 0); p.poli([(-.15 + f(.98), .965), (.15 + f(.98), .965), (f(1.1), 1.12)], CORAL)
    for a, b in ((-.05, .10), (-.16, -.02)): p.linea([(-.06, .90 + a), (-.52, .97 + b)], LUZ, 1.6)


def e_sombrilla(p):
    p.poli([(-.09, 0), (.10, 0), (.05, .30), (.16, .60), (.06, .62), (0, .42), (-.12, .62), (-.20, .58), (-.05, .30)], MADERA)
    p.bolas([(-.52, .66, .15), (-.30, .74, .20), (0, .80, .24), (.30, .74, .20), (.54, .66, .15), (.14, .68, .16), (-.14, .68, .16)], VEROSC)


def e_salobral(p):
    for x, y, h, c in ((-.45, .26, .34, ROSA), (0, .30, .40, BLANCO), (.45, .26, .36, ROSA), (-.60, 0, .40, BLANCO), (-.16, 0, .52, ROSA), (.32, 0, .46, BLANCO)):
        p.poli([(x - .20, y), (x + .20, y), (x + .03, y + h), (x - .04, y + h * .96)], c, .5, 1, (178, 116, 146), -.3)


def e_noria(p):
    p.poli([(-.80, 0), (-.40, 0), (-.40, .22), (-.60, .42), (-.80, .22)], CORAL); [p.poli([(x, 0), (x + .07, 0), (x + .05, .22), (x + .02, .22)], CREMA, 0, .5) for x in (-.73, -.55)]; bandera(p, -.60, .40, .20, AMAR, .16)
    c = (.16, .56); p.linea([(-.12, 0), c, (.44, 0)], tinta(PIZARRA), 2.6); p.linea([(-.12, 0), c, (.44, 0)], PIZARRA, 1.5)
    p.linea(ov(*c, .42, .42) + ov(*c, .42, .42)[:1], tinta(CORAL), 3.0); p.linea(ov(*c, .42, .42) + ov(*c, .42, .42)[:1], CORAL, 1.8)
    for k in range(8):
        a = math.radians(45 * k + 12); x, y = c[0] + .42 * math.cos(a), c[1] + .42 * math.sin(a); p.linea([c, (x, y)], tinta(LAVA_), .8); p.elip(x, y - .03, .068, .062, (AMAR, MENTA, LAVA_, CIELO, ROSA)[k % 5], .4, .8)
    p.elip(*c, .06, .06, AMAR, 0)


def e_alfar(p):
    for x, k in ((-.40, .86), (.44, .80), (.02, 1.0)):
        p.poli([(x - .24 * k, 0), (x + .24 * k, 0), (x + .23 * k, .28 * k), (x + .10 * k, .54 * k), (x + .075 * k, .80 * k), (x - .075 * k, .80 * k), (x - .10 * k, .54 * k), (x - .23 * k, .28 * k)], LADR); p.poli(ov(x, 0, .08 * k, .16 * k, 0, 180, 8), FUEGO, 0, .8); humo(p, x + .01, .86 * k, .95)


def e_comadres(p):
    p.poli([(-.80, 0), (-.78, .40), (-.62, .78), (-.36, .98), (-.12, .90), (-.16, .74), (-.30, .66), (-.26, .54), (-.34, .44), (-.30, 0)], PIEDRA); p.poli([(.80, 0), (.80, .36), (.66, .74), (.42, .92), (.14, .84), (.18, .68), (.30, .60), (.26, .50), (.34, .40), (.30, 0)], (226, 210, 214))
    p.linea([(-.30, .46), (0, .36), (.32, .44)], tinta(MADERA), 2.2); p.linea([(-.30, .46), (0, .36), (.32, .44)], MADERA, 1.1)
    for x, y in ((-.40, .74), (.40, .69)): p.elip(x, y, .035, .045, NOCHE, 0, 0)
    p.bolas([(-.62, .86, .09), (-.48, .98, .10), (-.34, 1.03, .08)], VERDE); p.bolas([(.64, .82, .09), (.50, .93, .10), (.36, .96, .07)], VERDE)


def e_modorra(p):
    for x, s_ in ((-.66, 1), (.60, -1)): q = p.en(x, 0); palmera(q, 1.05, VERDE)
    p.poli([(-.60, .52), (-.30, .26), (0, .18), (.32, .26), (.66, .54), (.36, .10), (0, 0), (-.34, .10)], LAVA_, .3); p.elip(-.20, .28, .12, .09, CREMA, .3)
    for k in (-.16, .04, .24): p.linea([(k, .22), (k + .02, .04)], MORADO, 1.2)
    for x, y, h in ((.02, .52, .13), (.16, .72, .17)): p.linea([(x, y + h), (x + h, y + h), (x, y), (x + h, y)], (124, 104, 176), 1.8)


def e_peineta(p):
    n = 9
    for i in [0, 8, 1, 7, 2, 6, 3, 5, 4]:
        a = (i - 4) / 4; x = a * .56; h = .98 - .42 * a * a; w = .072
        p.poli([(x * .72 - w, 0), (x * .72 + w, 0), (x * 1.16 + w, h - .05), (x * 1.16, h), (x * 1.16 - w, h - .04)], (186, 182, 206) if i % 2 else (206, 200, 218), .42)
    p.bolas([(-.50, .03, .08), (-.36, .02, .09), (.38, .02, .09), (.52, .03, .08)], VERDE)


def e_luna_nacar(p):
    c = (0, .06); p.poli(ov(*c, .66, .72, 0, 180, 28), (252, 246, 244), .30, 1.1, (150, 128, 168), -.2)
    p.poli(ov(-.10, .08, .46, .54, 60, 170, 14) + ov(-.06, .08, .32, .40, 170, 60, 14), (250, 214, 224), 0, 0); p.poli(ov(-.02, .08, .26, .34, 50, 150, 12) + ov(0, .08, .16, .24, 150, 50, 12), (196, 240, 222), 0, 0)
    sp = [(-.62 + 1.2 * t, .16 + .12 * t + .05 * math.sin(t * 3)) for t in np.linspace(0, 1, 9)] + [(.44 - .84 * t, .34 + .10 * t) for t in np.linspace(0, 1, 7)] + [(-.30 + .5 * t, .50 + .10 * t) for t in np.linspace(0, 1, 5)]
    p.linea(sp, (214, 186, 206), 1.6); p.poli([(.10, .06), (.18, .34), (.12, .44), (.22, .30), (.24, .06)], (178, 150, 196), 0, .8)
    p.bolas([(-.58, .06, .09), (-.44, .03, .10), (.50, .04, .10), (.62, .06, .08)], VERDE); p.bolas([(-.02, .78, .05), (.05, .80, .06)], MENTA, .8)


def e_tirabuzon(p):
    y = 0.0
    for k, (w, h) in enumerate(((.64, .24), (.50, .22), (.37, .20), (.25, .18))):
        p.poli([(-w, y), (w, y), (w * .90, y + h), (-w * .90, y + h)], (VERDE, MENTA)[k % 2], .40); p.linea([(-w * .98, y + .03), (0, y + h * .42), (w * .93, y + h * .86)], tinta(HUESO), 3.2); p.linea([(-w * .98, y + .03), (0, y + h * .42), (w * .93, y + h * .86)], HUESO, 2.2); y += h
    p.linea([(0, y), (0, y + .24)], tinta(MADERA), 1.3)
    for k in range(4): a = math.radians(90 * k + 25); p.poli([(0, y + .24), (.15 * math.cos(a), y + .24 + .15 * math.sin(a)), (.15 * math.cos(a + .8), y + .24 + .15 * math.sin(a + .8))], (CORAL, AMAR)[k % 2], 0, .7)


def e_regadera(p):
    p.poli([(-.70, 0), (-.62, .46), (-.70, .60), (.70, .60), (.60, .44), (.68, 0)], (196, 188, 178), .36); p.poli([(-.72, .60), (.72, .60), (.58, .74), (-.56, .74)], VERDE, .3); p.elip(0, .67, .34, .045, CIELO, 0, .8)
    for x, w, y in ((-.44, .09, .50), (-.14, .13, .57), (.20, .10, .52), (.46, .08, .46)):
        p.poli([(x - w / 2, y), (x + w / 2, y), (x + w * .75, 0), (x - w * .75, 0)], (222, 244, 250), 0, .8, (96, 160, 200)); p.linea([(x, y - .05), (x, .05)], CIELO, 1.0)
    p.bolas([(-.44, .02, .08), (-.14, .02, .10), (.20, .02, .09), (.46, .02, .07)], BLANCO, .7, False); pino(p.en(-.42, .70), .26); pino(p.en(.44, .70), .22)


def e_cuartilla(p):
    a = (255, 252, 244); b = (222, 224, 238)
    p.poli([(-.34, .22), (0, .98), (.34, .22)], a, 0, 1.1, (138, 128, 168)); p.poli([(0, .98), (.34, .22), (0, .22)], b, 0, 1, (138, 128, 168))
    p.poli([(-.82, .48), (-.34, .22), (.34, .22), (.82, .48), (.50, 0), (-.50, 0)], a, 0, 1.1, (138, 128, 168)); p.poli([(0, .0), (.50, 0), (.82, .48), (.34, .22), (0, .22)], b, 0, 1, (138, 128, 168)); p.poli([(-.60, .16), (.60, .16), (.55, .08), (-.55, .08)], CORAL, .4, .7)


def e_quilla(p):
    p.poli([(-.70, .10), (.62, .10), (.78, .20), (.60, .20), (-.62, .18)], PARDO)
    for i in range(7):
        x = -.54 + .18 * i; h = .52 - .05 * abs(i - 3)
        for s_ in (-1, 1): p.linea([(x, .16), (x + s_ * .055, .16 + h * .4), (x + s_ * .045, .16 + h)], tinta(MADERA), 2.8); p.linea([(x, .16), (x + s_ * .055, .16 + h * .4), (x + s_ * .045, .16 + h)], MADERA, 1.6)
    p.linea([(-.62, .54), (.62, .56)], tinta(MADERA), 1.2); p.poli([(-.70, 0), (-.50, 0), (-.56, .10), (-.64, .10)], GRIS, 0, .7); p.poli([(.40, 0), (.60, 0), (.54, .10), (.46, .10)], GRIS, 0, .7)
    p.linea([(.74, 0), (.74, .98), (.12, .86)], tinta(TEJA), 2.8); p.linea([(.74, 0), (.74, .98), (.12, .86)], TEJA, 1.6); p.linea([(.74, .72), (.40, .91)], TEJA, 1.2); p.linea([(.14, .86), (.14, .62)], tinta(GRIS), .8)


def e_barbecho(p):
    p.linea([(0, 0), (0, .80)], tinta(MADERA), 3.4); p.linea([(0, 0), (0, .80)], MADERA, 2.0); p.linea([(-.52, .54), (.52, .58)], tinta(MADERA), 2.6)
    p.poli([(-.50, .66), (-.16, .70), (.16, .70), (.50, .68), (.48, .50), (.20, .50), (.24, .16), (.10, .22), (0, .12), (-.12, .22), (-.24, .14), (-.20, .50), (-.48, .48)], (126, 156, 196)); p.poli([(-.05, .40), (.09, .40), (.09, .28), (-.05, .28)], AMAR, 0, .7)
    for s_ in (-1, 1): [p.linea([(s_ * .50, .58), (s_ * (.60 + .02 * k), .50 + .07 * k)], MOST, 1.4) for k in range(3)]
    p.elip(0, .82, .15, .14, (244, 218, 168)); p.elip(0, .92, .34, .055, MOST, .3); p.poli([(-.17, .92), (.17, .92), (.06, 1.14), (-.02, 1.12)], MOST)
    for x in (-.05, .06): p.elip(x, .82, .018, .022, tinta(PARDO), 0, 0)


def e_tetera(p):
    p.poli([(.36, .30), (.60, .46), (.70, .68), (.80, .66), (.72, .36), (.44, .12)], CORAL); p.linea(ov(-.50, .40, .22, .22, 60, 300), tinta(CORAL), 3.8); p.linea(ov(-.50, .40, .22, .22, 60, 300), CORAL, 2.2)
    p.elip(0, .36, .48, .37, CORAL); p.elip(0, .70, .25, .055, CREMA, .3); p.elip(0, .80, .055, .055, AMAR, 0); p.rect(-.09, .02, .09, .28, PARDO, 0, .8); [p.elip(x, .42, .085, .085, LUZ, 0) for x in (-.25, .25)]
    humo(p, .78, .74, 1.1)


def e_cerrojo(p):
    fuerte(p, (250, 240, 220), CORAL, PIZARRA); p.linea([(.60, .10), (.84, .02), (1.10, .10)], tinta(HIERRO), 2.8)
    for t in np.linspace(0, 1, 5): p.elip(.62 + .46 * t, .08 - .05 * math.sin(math.pi * t), .045, .03, HIERRO, 0, .8)


def fuerte(p, muro, tela, tejado):
    p.poli([(-.66, 0), (.66, 0), (.60, .30), (-.60, .30)], muro, .3)
    for i in range(7): x = -.58 + .17 * i; p.rect(x, .30, x + .09, .37, muro, 0, .7)
    for x in (-.60, .60): torre(p.en(x, 0), .24, .62, muro, tejado)
    torre(p.en(0, .22), .30, .74, muro, tejado); bandera(p, 0, .92, .26, tela, .24); p.poli([(-.09, 0), (.09, 0), (.09, .16), (0, .24), (-.09, .16)], PARDO, .4, .8)


# ---------------------------------------------------------------- Mar de Cobre

def e_candil(p):
    p.poli([(-.40, 0), (.40, 0), (.24, .14), (-.24, .14)], BRONCE); p.poli([(-.10, .14), (.10, .14), (.10, .26), (-.10, .26)], BRONCE)
    p.poli([(-.52, .40), (-.80, .54), (-.76, .60), (-.40, .52), (.36, .52), (.46, .38), (.24, .24), (-.24, .24)], BRONCE); p.linea(ov(.46, .40, .16, .15, -110, 110), tinta(BRONCE), 3.2); p.linea(ov(.46, .40, .16, .15, -110, 110), BRONCE, 1.8)
    p.elip(0, .54, .26, .05, osc(BRONCE), 0); llama(p, -.80, .58, .46)
    for a in (100, 130, 160, 70): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); p.linea([(-.80 + c * .34, .80 + s_ * .34), (-.80 + c * .46, .80 + s_ * .46)], LUZ, 1.8)


def e_hojarasca(p):
    p.poli([(-.62, .02), (-.36, .34), (-.08, .56), (.10, .56), (.38, .34), (.62, .02), (.3, -.05), (-.3, -.05)], (232, 150, 96), .45, 0)
    p.rect(-.09, .54, .09, .70, BLANCO); p.poli([(-.13, .70), (.13, .70), (0, .86)], CARDEN); p.linea([(0, .54), (-.08, .36), (.06, .20), (-.02, 0)], tinta(HUESO), 3.4); p.linea([(0, .54), (-.08, .36), (.06, .20), (-.02, 0)], HUESO, 2.2)
    for i, (x, y) in enumerate(((-.28, .42), (.30, .40), (-.48, .24), (-.24, .22), (.28, .22), (.50, .22), (-.66, .03), (-.38, .02), (.22, .02), (.46, .01), (.68, .02))): p.bolas([(x, y + .10, .115), (x - .07, y + .04, .08), (x + .07, y + .04, .08)], ((226, 92, 78), (240, 146, 74), (214, 78, 84))[i % 3], .8)


def e_ovillo(p):
    p.linea([(.42, .10), (.66, .02), (.90, .10), (1.05, .02)], tinta(CORAL), 2.6); p.linea([(.42, .10), (.66, .02), (.90, .10), (1.05, .02)], (226, 84, 92), 1.5)
    p.elip(0, .44, .46, .44, (230, 92, 98)); k = (176, 48, 72)
    for d in (-.24, -.12, 0, .12, .24): p.linea([(-.36 + abs(d) * .4 + d * .2, .30 + d), (0, .42 + d * 1.15), (.34 - abs(d) * .3 + d * .2, .62 + d * .8)], k, 1.0)
    for d in (-.14, 0, .14): p.linea([(-.22 + d, .78), (-.10 + d, .5), (-.18 + d * 1.2, .12)], k, .9)
    p.linea([(.52, 1.10), (-.42, .10)], tinta(GRIS), 3.0); p.linea([(.52, 1.10), (-.42, .10)], (226, 230, 242), 1.7); p.elip(.54, 1.12, .05, .06, (226, 230, 242), 0)


def e_lagar(p):
    p.elip(.10, .42, .46, .40, MADERA, 0); p.poli([(-.52, .06), (.10, .02), (.10, .82), (-.52, .76), (-.60, .42)], MADERA, 0); p.elip(.10, .42, .33, .40, (222, 178, 130), .25)
    for x in (-.40, -.16): p.linea([(x, .06), (x - .05, .42), (x, .78)], tinta(HIERRO), 2.2)
    for x in (-.06, .10, .26): p.linea([(x, .08), (x, .76)], tinta(MADERA), .7)
    p.rect(.0, .03, .18, .34, PARDO, 0, .8); p.elip(.10, .52, .06, .06, LUZ, 0); p.bolas([(-.34, .92, .07), (-.24, .92, .07), (-.29, .84, .07), (-.29, .99, .06)], MORADO, .8)


def e_cubilete(p):
    p.poli([(-.74, .10), (-.62, .74), (-.12, .92), (.10, .28), (-.10, .06)], (196, 104, 96), .3); p.elip(-.01, .60, .15, .35, (120, 60, 74), 0); p.linea([(-.62, .20), (-.52, .76)], AMAR, 1.4)
    for x, y, k, n in ((.44, 0, .44, 5), (.86, .02, .32, 3)):
        a = [(x - k / 2, y), (x + k * .22, y - .02), (x + k * .22, y + k * .72), (x - k / 2, y + k * .74)]; p.poli([a[1], (x + k * .5, y + k * .16), (x + k * .5, y + k * .86), a[2]], (226, 212, 196), 0); p.poli([a[3], a[2], (x + k * .5, y + k * .86), (x - k * .20, y + k * .90)], BLANCO, 0); p.poli(a, CREMA, 0)
        for dx, dy in (((-.34, .18), (.06, .18), (-.14, .36), (-.34, .56), (.06, .56)) if n == 5 else ((-.34, .56), (-.14, .36), (.06, .18))): p.elip(x + dx * k, y + dy * k, .055 * k * 1.3, .055 * k * 1.3, CORAL, 0, 0)


def e_yunque(p):
    p.poli([(-.44, 0), (.44, 0), (.40, .12), (.20, .20), (.20, .34), (.62, .42), (.62, .64), (-.40, .64), (-.92, .58), (-.60, .44), (-.20, .36), (-.20, .20), (-.40, .12)], (150, 142, 168), .4)
    for x, h in ((-.22, .24), (.04, .32), (.28, .26), (.48, .20)): p.poli([(x - .06, .64), (x + .06, .64), (x + .045, .64 + h), (x - .045, .64 + h)], LADR); humo(p, x, .68 + h, .72, (232, 214, 210)); p.elip(x, .64 + h, .045, .015, FUEGO, 0, .6)
    p.poli([(-.10, 0), (.10, 0), (.08, .10), (-.08, .10)], FUEGO, 0, .8)


def e_costillar(p):
    p.linea([(-.80, .06), (0, .12), (.80, .04)], tinta(HUESO), 4.0); p.linea([(-.80, .06), (0, .12), (.80, .04)], HUESO, 2.6)
    for i in range(6):
        x = -.62 + .24 * i; h = .92 - .16 * abs(i - 2.2); c = [(x, .06), (x + .16, h * .50), (x + .12, h * .86), (x - .08, h)]
        p.linea(c, tinta(HUESO), 4.4); p.linea(c, HUESO, 2.8)
    p.elip(.86, .16, .17, .13, HUESO); p.elip(.90, .17, .035, .04, CIRUELA, 0, 0)


def e_campana(p):
    q = lambda pts: [(x + .20 * y, y) for x, y in pts]
    p.poli(q([(-.24, 0), (.24, 0), (.22, .74), (-.22, .74)]), (232, 214, 196)); p.poli(q([(-.13, .42), (.13, .42), (.13, .60), (.07, .69), (-.07, .69), (-.13, .60)]), (96, 88, 134), 0, .8); p.poli(q([(-.09, .46), (.09, .46), (.055, .56), (0, .65), (-.055, .56)]), ORO, .4, .8)
    p.poli(q([(-.30, .74), (.30, .74), (0, 1.14)]), CARDEN); p.linea(q([(-.24, .30), (.24, .30)]), tinta(LADR), .8); p.elip(.02, .16, .045, .06, NOCHE, 0, .6)
    for x, w in ((-.62, .26), (.66, .24)): p.poli([(x - w, 0), (x + w, 0), (x + w * .5, .20), (x - w * .5, .20)], TEJA)
    for y, w in ((0, .96), (-.07, .60)): p.linea([(-w, y), (-w * .5, y + .03), (0, y), (w * .5, y + .03), (w, y)], BLANCO, 1.6)


def e_escaque(p):
    p.poli([(-.90, 0), (.90, 0), (.62, .26), (-.62, .26)], BLANCO, 0)
    for i in range(6):
        for j in range(3):
            if (i + j) % 2 == 0:
                a, b = j / 3, (j + 1) / 3; f = lambda u, v: ((-1 + 2 * u) * (.90 - .28 * v), .26 * v); p.poli([f(i / 6, a), f((i + 1) / 6, a), f((i + 1) / 6, b), f(i / 6, b)], (110, 100, 140), 0, 0)
    t = p.en(0, .10); c = (246, 236, 220)
    t.poli([(-.34, 0), (.34, 0), (.30, .10), (.20, .16), (.18, .56), (.30, .64), (-.30, .64), (-.18, .56), (-.20, .16), (-.30, .10)], c); [t.rect(x - .055, .64, x + .055, .80, c, .4, .9) for x in (-.24, 0, .24)]; t.poli([(-.05, .28), (.05, .28), (.05, .42), (-.05, .42)], CIRUELA, 0, .6)


def e_trompo(p):
    p.poli([(-.10, 0), (.10, 0), (.24, .20), (.62, .46), (.66, .62), (-.66, .62), (-.62, .46), (-.24, .20)], (216, 158, 122), .4); p.linea([(-.54, .42), (0, .36), (.54, .42)], tinta(COBRE), 1.0); p.linea([(-.34, .28), (0, .23), (.34, .28)], tinta(COBRE), 1.0)
    p.poli([(-.68, .62), (.68, .62), (.52, .72), (-.52, .72)], OLIVA, .3); [casa(p.en(x, .68), h, PASTEL[i], TEJADOS[i], .15) for i, (x, h) in enumerate(((-.34, .22), (-.14, .27), (.12, .25), (.34, .20)))]; p.linea([(0, .9), (0, 1.12)], tinta(MADERA), 2.0)
    for w in (.62, .40): p.linea(ov(0, -.02, w, .09, 190, 350, 10), BLANCO, 1.7)


def e_drusa(p):
    p.poli([(-.80, .05), (-.76, .42), (-.52, .80), (-.22, .92), (-.28, .60), (-.12, .34), (-.20, -.04), (-.50, -.06)], (176, 160, 178), .3); p.poli([(.80, .05), (.78, .36), (.60, .72), (.30, .86), (.24, .62), (.34, .36), (.20, -.04), (.50, -.06)], (190, 172, 184), .5)
    p.poli([(-.24, .90), (-.28, .60), (-.12, .34), (-.20, -.02), (0, -.07), (.20, -.02), (.34, .36), (.24, .62), (.30, .86), (.12, .60), (-.04, .70)], (92, 66, 138), 0, .8)
    for x, h, t, c in ((-.13, .58, -.05, MORADO), (.16, .62, .06, (190, 146, 230)), (.02, .80, .0, (214, 170, 244)), (-.05, .36, -.02, (226, 196, 250)), (.11, .34, .03, MORADO)): cristal(p.en(x, 0), .13, h, c, t)


def e_luna_cobre(p):
    p.poli(ov(0, .02, .68, .80, 0, 180, 30), COBRE, .36, 1.2, inc=-.2)
    for a, b, r in ((-.30, .46, .19), (.08, .62, .15), (.30, .28, .17), (-.46, .16, .12), (-.02, .24, .12)): p.poli([(a + r * (1 + .25 * math.sin(3 * t + a * 9)) * math.cos(t), b + r * .8 * (1 + .25 * math.cos(2 * t + b * 7)) * math.sin(t)) for t in np.linspace(0, 6.0, 14)], CARDEN, .4, .7)
    for x in (-.62, -.46, .50, .66): p.linea([(x, 0), (x, .62 - abs(x) * .3)], tinta(MADERA), 1.4)
    for y in (.14, .32): p.linea([(-.66, y), (-.42, y)], tinta(MADERA), 1.2); p.linea([(.46, y), (.70, y)], tinta(MADERA), 1.2)


def e_desguace(p):
    p.poli([(-.86, 0), (-.80, .34), (-.30, .28), (-.18, .10), (-.26, 0)], (196, 112, 92)); p.linea([(-.78, .22), (-.24, .18)], CREMA, 1.4); p.linea([(-.56, .30), (-.48, .66)], tinta(MADERA), 1.8); p.poli([(.06, 0), (.12, .20), (.58, .42), (.70, .30), (.56, 0)], (140, 150, 176)); [p.elip(x, y, .035, .035, CIRUELA, 0, .5) for x, y in ((.26, .16), (.42, .22))]
    for a, b, g in ((tinta(MOST), MOST, 1),): p.linea([(.80, 0), (.72, 1.0), (-.20, .84)], a, 4.0); p.linea([(.80, 0), (.72, 1.0), (-.20, .84)], b, 2.4); p.linea([(.76, .52), (.30, .92)], b, 1.6)
    p.linea([(-.18, .84), (-.18, .56)], tinta(HIERRO), 1.0); p.elip(-.18, .50, .07, .06, HIERRO, .3)


def e_perigeo(p):
    p.rect(-.44, 0, .44, .26, (238, 230, 222), .34); p.poli(ov(0, .26, .38, .26, 0, 180, 16), CARDEN); p.poli([(-.05, .28), (.05, .28), (.09, .50), (-.01, .52)], NOCHE, 0, .7)
    c = (0, .74)
    for rx, ry, col in ((.46, .13, BRONCE), (.17, .40, ORO)): p.linea(ov(*c, rx, ry) + ov(*c, rx, ry)[:1], tinta(col), 3.2); p.linea(ov(*c, rx, ry) + ov(*c, rx, ry)[:1], col, 1.8)
    a = [(c[0] + x * .8 - y * .6, c[1] + x * .6 + y * .8) for x, y in ov(0, 0, .44, .10)]; p.linea(a + a[:1], tinta(BRONCE), 3.0); p.linea(a + a[:1], BRONCE, 1.6)
    p.elip(*c, .10, .10, LUZ, .3); p.elip(.42, .80, .045, .045, CORAL, 0); p.elip(-.30, .56, .04, .04, CIELO, 0)


def e_pararrayos(p):
    for x, h in ((-.56, .54), (.58, .50), (-.30, .70), (.34, .66), (.02, .82)):
        p.poli([(x - .075, 0), (x + .075, 0), (x + .02, h), (x - .02, h)], HIERRO); [p.linea([(x - .07 + .055 * k / h * .3, h * k), (x + .07 - .055 * k / h * .3, h * k)], tinta(HIERRO), .8) for k in (.25, .5, .72)]; p.elip(x, h + .025, .032, .032, COBRE, 0, .8)
    p.bolas([(-.42, 1.14, .15), (-.16, 1.20, .20), (.14, 1.18, .19), (.42, 1.12, .15), (0, 1.08, .15)], (150, 154, 190))
    p.poli([(.08, 1.08), (-.06, .92), (.05, .92), (-.04, .80), (.16, .97), (.05, .97), (.18, 1.08)], LUZ, 0, .9, (196, 130, 60))


def e_abrojo(p):
    for x0, x1, h, c in ((-.86, .16, .80, (112, 142, 104)), (-.20, .88, .92, (128, 158, 110)), (-.56, .52, .56, (98, 128, 100))):
        pts = [(x0 + (x1 - x0) * t, h * math.sin(math.pi * t) ** .8) for t in np.linspace(0, 1, 13)]; p.linea(pts, tinta(c), 6.0); p.linea(pts, c, 4.2)
        for i in range(1, 12, 1):
            (a, b), (c0, c1) = pts[i], pts[i + 1]; L = math.hypot(c0 - a, c1 - b) or 1; nx, ny = -(c1 - b) / L, (c0 - a) / L; s_ = 1 if i % 2 else -.8; p.poli([(a - .025, b), (a + .025, b), (a + nx * .11 * s_, b + ny * .11 * s_)], HUESO, 0, .6)
    f = (.10, .46)
    for k in range(6): a = math.radians(60 * k + 15); p.elip(f[0] + .15 * math.cos(a), f[1] + .14 * math.sin(a), .115, .10, (226, 70, 92), .3, .9)
    p.elip(*f, .09, .085, AMAR, .3)


def e_aldaba(p):
    c = (226, 172, 146); p.poli([(-.74, 0), (.74, 0), (.68, .66), (-.68, .66)], c, .28); [p.rect(-.66 + .20 * i, .66, -.54 + .20 * i, .76, c, 0, .7) for i in range(7)]
    p.poli([(-.40, 0), (.40, 0), (.40, .42)] + ov(0, .42, .40, .18, 0, 180, 12) + [(-.40, .42)], (140, 92, 82), .5); p.linea([(0, 0), (0, .60)], tinta(PARDO), 1.4)
    p.linea(ov(0, .24, .17, .17) + ov(0, .24, .17, .17)[:1], tinta(ORO), 4.6); p.linea(ov(0, .24, .17, .17) + ov(0, .24, .17, .17)[:1], ORO, 2.8); p.elip(0, .42, .065, .055, ORO, .3)
    for x in (-.70, .70): torre(p.en(x, 0), .24, 1.0, c, (122, 84, 116)); bandera(p, x, .98, .20, CORAL, .18)


def e_vispera(p):
    for i, x in enumerate((-.66, .60, -.44, .38, -.22, .16, -.55, .50, -.32, .28, -.05, .05)):
        y = (.20, .16, .08, 0)[i // 3]; t = (-.05, .06, .02)[i % 3]; h = .60 + .06 * (i % 4); k = p.en(x, y); k.linea([(0, 0), (t, h)], tinta(MADERA), 2.0); k.linea([(0, 0), (t, h)], MADERA, 1.0); k.elip(t * 1.15, h + .07, .035, .085, MADERA, .4, .8)
        k.poli([(t * .8, h * .82), (t * .8 + .15, h * .76), (t * .8, h * .66)], (CORAL, AMAR, CIELO, LAVA_, MENTA)[i % 5], 0, .7)


def e_sirga(p):
    p.poli([(-.60, 0), (.60, 0), (.48, .18), (-.48, .18)], (186, 146, 132)); c = (0, .56)
    for y in (.30, .20): p.linea([(.20, c[1] - .30 + y * .5), (.70, .30), (1.16, -.20 + y * .4)], tinta(HIERRO), 1.3)
    p.elip(*c, .42, .42, MADERA, .25, 1.2); p.elip(*c, .30, .30, (232, 206, 170), .2); [p.linea([c, (c[0] + .42 * math.cos(math.radians(a)), c[1] + .42 * math.sin(math.radians(a)))], tinta(MADERA), 2.0) for a in range(10, 370, 45)]; p.elip(*c, .09, .09, BRONCE, .3)
    p.poli([(-.10, .16), (.10, .16), (.05, .52), (-.05, .52)], PARDO, .4)


# ---------------------------------------------------------------- Mar de Tizon

def e_rescoldo(p):
    for x, h, c in ((-.62, .30, (232, 206, 190)), (.62, .32, (224, 196, 206)), (-.40, .26, (238, 214, 180))): casa(p.en(x, .0), h, c, (128, 100, 140), .24)
    p.poli([(-.34, 0), (.34, 0), (.26, .20), (-.26, .20)], (150, 134, 162)); [p.linea([(-.28, .14 - .06 * k), (.28, .14 - .06 * k)], tinta(BASALTO), .7) for k in range(2)]
    p.linea([(-.20, .20), (.16, .36)], tinta(PARDO), 3.2); p.linea([(.20, .20), (-.16, .36)], tinta(PARDO), 3.2); llama(p, 0, .24, .86); [p.elip(x, y, .016, .016, LUZ, 0, 0) for x, y in ((-.26, .90), (.24, 1.02), (.32, .78), (-.34, .66))]


def e_vidriera(p):
    for x, w, h, t in ((-.60, .20, .52, -.2), (.62, .22, .58, .2), (-.32, .24, .82, -.12), (.36, .24, .88, .16), (.02, .28, 1.14, .04), (-.14, .16, .46, -.1), (.20, .15, .42, .1)): aguja(p.en(x, 0), w, h, (92, 80, 132) if w > .2 else (116, 104, 160), t)


def e_cenizal(p):
    p.poli([(-.74, .06), (-.46, .20), (-.10, .12), (.30, .23), (.72, .07), (.40, -.04), (-.36, -.03)], CENIZA, .4, 0)
    for x, y, h in ((-.42, .16, .74), (.30, .20, .78), (-.05, .12, .90), (-.66, .06, .60), (.60, .08, .66), (-.24, .02, .62), (.14, .02, .70), (.44, .0, .56)): tronco(p.en(x, y), h)


def e_cuenco(p):
    velero(p.en(.30, .50), .62, (206, 196, 214), PARDO); p.poli([(-.72, .56), (-.60, .20), (-.28, 0), (.28, 0), (.60, .20), (.72, .56)], (86, 74, 118)); p.elip(0, .56, .72, .13, (120, 106, 156), 0); p.elip(0, .55, .56, .085, (46, 38, 74), 0); p.linea([(-.40, .55), (-.10, .58)], (150, 220, 210), 1.2)
    p.linea([(-.46, .40), (-.30, .16)], cla((86, 74, 118)), 1.2)


def e_tropezon(p):
    p.poli([(-.60, 0), (-.72, .26), (-.50, .54), (-.12, .64), (.30, .58), (.62, .36), (.66, .08), (.50, 0)], (92, 78, 116)); [p.linea(a, BRASA, 1.6) for a in ([(-.30, .02), (-.22, .24), (-.34, .40)], [(.20, .04), (.30, .24), (.20, .40), (.30, .52)])]
    q = p.en(-.02, .54); q.poli([(-.40, .22), (.44, .06), (.24, -.08), (-.22, 0)], MADERA); q.linea([(0, .12), (.10, .72)], tinta(MADERA), 1.6); q.poli([(.10, .68), (.36, .14), (.05, .20)], CREMA); q.poli([(.05, .60), (.0, .20), (-.24, .30)], CORAL)


def e_ojo_hondo(p):
    p.linea([(-.44, 0), (-.40, .60), (-.10, .98), (.26, .90), (.36, .64)], tinta((70, 110, 120)), 5.0); p.linea([(-.44, 0), (-.40, .60), (-.10, .98), (.26, .90), (.36, .64)], (96, 140, 150), 3.2)
    for r, c in ((.30, (66, 120, 126)), (.22, (110, 214, 186))): p.elip(.36, .48, r, r, c, 0, 0)
    p.elip(.36, .48, .14, .15, (226, 255, 214), 0, .9, (52, 130, 120)); [p.linea([(.36 + .32 * math.cos(math.radians(a)), .48 + .32 * math.sin(math.radians(a))), (.36 + .42 * math.cos(math.radians(a)), .48 + .42 * math.sin(math.radians(a)))], (150, 236, 206), 1.5) for a in range(-160, 30, 38)]


def e_borron(p):
    p.poli([(-.50, .04), (-.58, .40), (-.34, .56), (-.30, .74), (.30, .74), (.34, .56), (.58, .40), (.50, .04), (.24, -.06), (-.24, -.06)], (150, 142, 178)); p.elip(0, .74, .36, .085, (176, 168, 200), 0); p.elip(0, .74, .27, .055, (40, 34, 66), 0)
    k = (46, 38, 76); p.poli([(-.30, .74), (-.12, .71), (-.12, .40), (-.18, .16), (-.10, -.05), (-.28, -.05), (-.42, .0), (-.34, .22), (-.36, .52)], k, 0, .8); p.poli([(.10, .71), (.26, .73), (.30, .40), (.40, .0), (.28, -.05), (.12, -.05), (.20, .30), (.12, .50)], k, 0, .8); [p.linea(a, (124, 112, 180), 1.1) for a in ([(-.24, .66), (-.24, .30), (-.28, .08)], [(.20, .66), (.24, .34), (.26, .08)])]
    p.linea([(.18, .78), (.52, 1.18)], tinta(HUESO), 2.6); p.poli([(.18, .76), (.34, .90), (.58, 1.26), (.62, 1.06), (.44, .84)], CREMA, .4)


def e_hervidero(p):
    for x, h in ((-.46, .62), (.44, .74), (0, 1.0)):
        p.poli([(x - .20, 0), (x + .20, 0), (x + .09, .18), (x - .09, .18)], (226, 200, 112)); p.poli([(x - .05, .16), (x + .05, .16), (x + .09, h * .80), (x - .09, h * .80)], (240, 246, 250), 0, .8, (150, 150, 190)); p.bolas([(x - .12, h * .84, .11), (x + .12, h * .84, .11), (x, h * .96, .14)], (244, 244, 250), .9); p.linea([(x, .22), (x, h * .7)], CIELO, 1.2)


def e_varada(p):
    for x, y, k, c in ((-.50, .22, .62, (176, 130, 116)), (.54, .20, .66, (150, 124, 150)), (.0, 0, .96, (190, 140, 112))):
        q = p.en(x, y, k); q.poli([(-.52, .34), (.50, .14), (.32, -.02), (-.30, .06)], c); q.linea([(-.40, .25), (.38, .10)], CREMA, 1.0)
        for a in (-.20, .10): q.linea([(a, .20), (a + .26, .92)], tinta(MADERA), 1.7); q.linea([(a + .02, .62), (a + .34, .52)], tinta(MADERA), 1.1); q.poli([(a + .10, .58), (a + .33, .50), (a + .24, .34), (a + .18, .42), (a + .06, .36)], (232, 224, 222), .4, .8)


def e_ola(p):
    c = (150, 206, 226); p.poli([(-.80, .03), (-.76, .34), (-.52, .74), (-.12, 1.0), (.34, 1.0), (.66, .76), (.72, .50), (.56, .60), (.34, .60), (.18, .46), (.14, .24), (.30, .08), (.60, .0), (.30, -.07), (-.30, -.08)], c, 0, 1.2, (70, 104, 160)); p.poli([(-.40, -.07), (-.34, .34), (-.10, .72), (.20, .84), (.46, .76), (.66, .60), (.56, .60), (.34, .60), (.18, .46), (.14, .24), (.30, .08), (.60, 0), (.30, -.07)], (104, 160, 200), 0, 0)
    for a in ([(-.70, .10), (-.58, .44), (-.30, .76), (.08, .90)], [(-.54, .06), (-.44, .38), (-.18, .66), (.14, .76)]): p.linea(a, (226, 246, 250), 1.6)
    p.bolas([(.34, 1.0, .07), (.50, .92, .075), (.64, .78, .07), (.72, .62, .055), (.16, 1.03, .06)], (232, 246, 252), .8, False)


def e_mediasombra(p):
    p.rect(-.34, 0, .34, .12, (150, 140, 170)); c = (0, .62)
    for a in range(0, 360, 24): x, y = math.cos(math.radians(a)), math.sin(math.radians(a)); p.poli([(c[0] + x * .48 - y * .05, c[1] + y * .48 + x * .05), (c[0] + x * .48 + y * .05, c[1] + y * .48 - x * .05), (c[0] + x * .66, c[1] + y * .66)], ORO, 0, .6)
    p.elip(*c, .50, .50, ORO, .2, 1.1); p.elip(*c, .42, .42, (52, 42, 76), 0, .9); p.elip(c[0] + .03, c[1] - .02, .25, .25, (250, 218, 170), 0, .9); p.linea(ov(*c, .36, .36, 110, 170, 8), (120, 104, 160), 1.6)


def e_ayer(p):
    c = (196, 190, 208); p.poli([(-.66, 0), (-.44, 0), (-.40, .70), (-.20, .92), (.20, .92), (.40, .70), (.44, 0), (.66, 0), (.62, .78), (.32, 1.12), (-.32, 1.12), (-.62, .78)], c, .3)
    p.linea([(0, .94), (.22, .34)], tinta(BRONCE), 2.6); p.linea([(0, .94), (.22, .34)], BRONCE, 1.4); p.elip(.25, .26, .16, .16, ORO); p.elip(.23, .28, .075, .075, CREMA, 0, .7)
    p.linea(ov(0, .94, .72, .72, 236, 252, 5), (196, 220, 240), 1.6); p.linea(ov(0, .94, .72, .72, 258, 270, 5), (196, 220, 240), 1.2); p.bolas([(-.60, .04, .08), (-.48, .02, .07), (.58, .03, .08)], MENTA)


def e_grajo(p):
    for x, h, w in ((-.62, .60, .17), (.62, .66, .17), (-.32, .84, .18), (.32, .78, .18), (0, 1.0, .20)):
        p.poli([(x - w * .62, .02), (x - w * .2, -.04), (x + w * .3, -.04), (x + w * .62, .02), (x + w * .5, h), (x - w * .5, h)], (128, 116, 152)); p.poli([(x - w, h + .10), (x + w, h + .10), (x + w * .6, h - .02), (x - w * .6, h - .02)], (188, 148, 116), .4); [p.linea([(x - w * .9 + k * .05, h + .11), (x - w * .5 + k * .08, h + .01)], tinta(MADERA), .7) for k in range(3)]
    for x, y in ((-.50, 1.06), (.16, 1.24), (.62, 1.0)): p.linea([(x - .12, y + .05), (x - .05, y + .07), (x, y), (x + .05, y + .07), (x + .12, y + .05)], (58, 48, 84), 2.2)


def e_candado(p):
    a = ov(0, .60, .36, .42, 0, 180, 18); b = ov(0, .60, .22, .28, 180, 0, 18); p.poli([(.36, .50)] + a + [(-.36, .50), (-.22, .50)] + b + [(.22, .50)], (150, 152, 184), .3)
    c = (124, 116, 154); p.poli([(-.60, 0), (.60, 0), (.60, .54), (-.60, .54)], c, .34, 1.2); [p.rect(-.60 + .1915 * i, .54, -.51 + .1915 * i, .62, c, 0, .8) for i in range(7)]
    p.elip(0, .34, .105, .105, FUEGO, 0); p.poli([(-.05, .30), (.05, .30), (.09, .06), (-.09, .06)], FUEGO, 0, .9); [p.elip(x, y, .03, .03, ORO, 0, .6) for x in (-.50, .50) for y in (.08, .46)]


def e_celdilla(p):
    def hexa(x, y, r, c): p.poli([(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))) for a in range(30, 390, 60)], c, 0, 1.1, (170, 112, 60)); p.poli([(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))) for a in (-90, -30, 30)] + [(x, y)], osc(c, .88), 0, 0); p.linea([(x - r * .5, y + r * .1), (x - r * .1, y + r * .55)], BLANCO, 1.5)
    r = .25; w = r * math.sqrt(3)
    for x, y, c in ((-w, .22, (246, 196, 104)), (0, .22, (252, 222, 142)), (w, .22, (246, 196, 104)), (-w / 2, .22 + 1.5 * r, (252, 222, 142)), (w / 2, .22 + 1.5 * r, (244, 184, 96)), (0, .22 + 3 * r, (250, 208, 122))): hexa(x, y, r, c)


def e_mascaron(p):
    p.poli([(-.70, .04), (-.50, .42), (-.30, .80), (-.16, .92), (.18, .92), (.32, .78), (.52, .40), (.72, .04), (.50, -.07), (.20, -.13), (-.16, -.13), (-.48, -.06)], (120, 100, 128), .3); humo(p, -.02, .98, 1.7, (150, 134, 160)); p.elip(0, .92, .17, .04, BRASA, 0)
    c = (168, 150, 166); p.poli([(-.42, .68), (-.50, .90), (-.26, .76), (.26, .76), (.50, .90), (.42, .68), (.46, .36), (.26, .06), (0, -.02), (-.26, .06), (-.46, .36)], c, .34, 1.2)
    for s_ in (-1, 1): p.poli([(s_ * .10, .46), (s_ * .34, .56), (s_ * .32, .40), (s_ * .14, .38)], FUEGO, 0, 1.1, (150, 50, 50)); p.linea([(s_ * .22, .40), (s_ * .24, .22)], BRASA, 1.8); p.linea([(s_ * .06, .52), (s_ * .38, .66)], tinta(c), 2.0)
    p.poli([(-.05, .44), (.05, .44), (.09, .26), (-.09, .26)], cla(c, .2), .4, .8); p.poli([(-.20, .18), (.20, .18), (.12, .08), (-.12, .08)], (70, 44, 70), 0, .9); [p.poli([(x - .03, .18), (x + .03, .18), (x, .12)], CREMA, 0, .4) for x in (-.10, 0, .10)]


def e_penultima(p):
    casa(p, .66, (226, 190, 156), (128, 82, 110), .66); p.rect(-.07, 0, .07, .20, PARDO, 0, .7); [p.rect(x - .06, .14, x + .06, .27, LUZ, 0, .7) for x in (-.22, .22)]; p.rect(.16, .58, .25, .84, LADR); humo(p, .20, .90, .8, (214, 206, 224))
    p.linea([(.52, 0), (.52, .74), (.72, .74)], tinta(HIERRO), 2.0); p.elip(.72, .60, .085, .11, LUZ, 0, 1.1, (150, 90, 50)); p.poli([(-.74, .36), (-.42, .36), (-.42, .54), (-.74, .54)], CORAL, 0, .8); p.linea([(-.58, 0), (-.58, .36)], tinta(MADERA), 1.4)


def e_luna_tizon(p):
    c = (0, .56)
    for r, k in ((.74, (150, 78, 96)), (.66, (206, 98, 88))): p.elip(*c, r, r * .98, k, 0, 0)
    p.elip(*c, .58, .58, (72, 54, 86), .30, 1.2, (44, 30, 60)); grietas = ([(-.52, .74), (-.30, .66), (-.16, .78), (.04, .62), (.24, .72), (.50, .62)], [(.04, .62), (.0, .40), (.16, .24), (.10, .02)], [(-.30, .66), (-.36, .44), (-.20, .28), (-.30, .10)], [(.24, .72), (.20, .94), (.32, 1.04)], [(.0, .40), (-.20, .28)], [(.16, .24), (.40, .30), (.52, .44)], [(-.16, .78), (-.20, 1.02)])
    for a in grietas: p.linea(a, BRASA, 4.2)
    for a in grietas: p.linea(a, LUZ, 1.7)
    [p.elip(x, y, .05, .045, (54, 40, 70), 0, 0) for x, y in ((-.36, .92), (.34, .50), (-.06, .20))]
    p.poli([(-.60, .06), (-.44, .15), (-.22, .07), (0, .13), (.22, .06), (.46, .15), (.60, .06), (.42, -.05), (.14, -.10), (-.18, -.10), (-.44, -.04)], (96, 78, 110), .4)


EMBLEMAS = {k[2:]: f for k, f in list(globals().items()) if k.startswith('e_')}
