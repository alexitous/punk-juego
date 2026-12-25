"""Los barcos que andan por el mar (Trafico): escribe mar/patrullera.glb, la de la Marina, y mar/pirata.glb. Proa hacia -Z, origen en la linea de flotacion, metros. Los lleva BarcoAjeno.
Piezas, que son dibujos: casco (con palos, vergas y todo lo fijo), velas (las de navegar, la bandera y la gente de a bordo), caidas (las mismas velas, vencido: se ve una cosa o la otra) y
bote (en el que se van los suyos entonces; con su propio origen, en el agua).
La cubierta y la borda son las mismas en las que se pelea (islas/patrullera e islas/pirata, que hace el generador de las islas), vueltas del reves: alli la proa mira al sur.
El casco es el mismo en los dos; cambian los colores, las velas y la ropa (`PINTA`).
uso: /root/habitacion-3d/venv/bin/python mar/haz_barcos.py patrullera; .../python mar/haz_barcos.py pirata"""
import math, os, sys
import numpy as np
from pieza import Pieza, glb, tono, v3

AQUI = os.path.dirname(os.path.abspath(__file__))
CUAL = sys.argv[1]
# el pano, la traca clara del casco, el color suyo, ese mas claro, la obra viva, los herrajes, las maderas (clara y oscura) y lo que visten: gorra o panuelo, camisa y calzon
PINTA = dict(patrullera=((.99, .985, .96), (.95, .93, .88), (.30, .46, .80), (.52, .69, .93), (.20, .30, .55), (.97, .80, .38), (.86, .68, .49), (.70, .51, .37), (.98, .98, .95), (.96, .96, .95), (.34, .46, .74)),
    pirata=((.97, .89, .73), (.74, .52, .40), (.50, .22, .31), (.80, .50, .42), (.33, .19, .25), (.92, .72, .34), (.74, .54, .41), (.52, .36, .31), (.78, .27, .17), (.93, .84, .68), (.42, .34, .36)))
BLANCO, NATA, AZUL, AZUL2, HONDO, ORO, MADERA, MADERA2, GORRA, CAMISA, CALZON = PINTA[CUAL]
PARDO, LUZ, CUERDA, NEGRO, PIEL = (.50, .36, .32), (1., .90, .60), (.86, .78, .62), (.25, .27, .36), (.94, .74, .60)
PIRATA = CUAL == 'pirata'
CUB, REG, TOL = 2.5, 3.43, 5.25      # la cubierta, el canto de la borda y el techo de la toldilla, desde el agua
M = [(20.0, 4.9), (16.5, 5.75), (10.0, 5.95), (2.0, 5.75), (-5.0, 5.55), (-10.0, 5.0), (-14.2, 3.75), (-17.6, 1.95), (-19.6, .30)]      # z, medio ancho a la altura de la cubierta: islas/patrullera/plano.py
Z = [20.0, 18.2, 15.2, 10.0, 5.0, 0.0, -5.0, -9.0, -12.2, -14.9, -17.2, -18.8, -19.6]
ancho = lambda z: float(np.interp(-z, [-a for a, _ in M], [b for _, b in M]))
sube = lambda z: 1.05 * max(0., (-z - 6) / 13.6) ** 2.2      # lo que se levanta la proa
c = Pieza('casco')


def espejo(p, F, col, lin=.6, lados=(1, 1, 1, 1)):
    """la misma cara en las dos bandas; F, la de estribor (x > 0)"""
    p.quad(*F, col, lin, lados); G = [q * v3(-1, 1, 1) for q in F]; p.quad(G[1], G[0], G[3], G[2], col, lin, (lados[0], lados[3], lados[2], lados[1]))


# ---------------------------------------------------------------- casco: tracas de abajo arriba [alto, parte del ancho, color de la que empieza ahi]
T = [(-1.0, .58, HONDO), (.32, .80, NATA), (.55, .84, AZUL), (1.88, .985, ORO), (2.12, 1.0, NATA if PIRATA else BLANCO), (REG, 1.02, None)]
def punto(z, j, met=0.):
    y, k, _ = T[j]; q = max(0., (-z - 9) / 10.6); alza = sube(z) * max(0., y) / REG; return v3(max(.0, ancho(z) * (k - .30 * q * (1 - k) * 2.4) - met), y + alza, z - .95 * q * max(0., y + .4) / REG)
for z0, z1 in zip(Z, Z[1:]):
    for j in range(5):
        a, b, d, e = punto(z0, j), punto(z1, j), punto(z1, j + 1), punto(z0, j + 1); espejo(c, [a, b, d, e], T[j][2], .8 if j in (2, 4) else .5, (1, 0, 1, 0))
    if z0 <= 15.2:      # la borda por dentro, y su canto
        a, b, d, e = punto(z0, 4, .24), punto(z1, 4, .24), punto(z1, 5, .26), punto(z0, 5, .26); a[1] = b[1] = CUB; espejo(c, [b, a, e, d], AZUL2, .5, (1, 0, 1, 0))
        a, b, d, e = punto(z0, 5, -.08), punto(z1, 5, -.08), punto(z1, 5, .32), punto(z0, 5, .32); h = v3(0, .05, 0); espejo(c, [a + h, b + h, d + h, e + h], MADERA, .7, (1, 0, 1, 0)); espejo(c, [a - h, b - h, b + h, a + h], MADERA2, .3, (0, 0, 0, 0))
for z0, z1 in zip(Z[2:], Z[3:]):      # las tablas de la cubierta
    n = max(1, round((z0 - z1) / 1.7)); q = np.linspace(z0, z1, n + 1)
    for i, (a, b) in enumerate(zip(q, q[1:])): wa, wb = max(.05, ancho(a) - .2), max(.05, ancho(b) - .2); c.quad(v3(-wa, CUB, a), v3(wa, CUB, a), v3(wb, CUB, b), v3(-wb, CUB, b), tono(MADERA, 1.10 if i % 2 else 1.04), .4, (1, 0, 1, 0))
# la toldilla: costados con sus ventanas, el frente con la puerta y el techo con barandilla
TR = [(REG, 1.02), (TOL - .28, 1.0), (TOL, 1.03), (TOL + .75, 1.03)]
for z0, z1 in zip(Z[:2], Z[1:3]):
    for (y0, k0), (y1, k1), col in zip(TR, TR[1:], (NATA if PIRATA else BLANCO, ORO, AZUL2)): espejo(c, [v3(ancho(z0) * k0, y0, z0), v3(ancho(z1) * k0, y0, z1), v3(ancho(z1) * k1, y1, z1), v3(ancho(z0) * k1, y1, z0)], col, .7, (1, 0, 1, 0))
    espejo(c, [v3(ancho(z1) * 1.0, TOL, z1), v3(ancho(z0) * 1.0, TOL, z0), v3(ancho(z0) * 1.0, TOL + .75, z0), v3(ancho(z1) * 1.0, TOL + .75, z1)], tono(AZUL2, .95), .4, (1, 0, 1, 0))
    c.quad(v3(-ancho(z0), TOL, z0), v3(ancho(z0), TOL, z0), v3(ancho(z1), TOL, z1), v3(-ancho(z1), TOL, z1), MADERA, .5)
w = ancho(15.2); c.quad(v3(w, CUB, 15.2), v3(-w, CUB, 15.2), v3(-w, TOL, 15.2), v3(w, TOL, 15.2), NATA, .7); c.quad(v3(.75, CUB, 15.12), v3(-.75, CUB, 15.12), v3(-.75, CUB + 2.1, 15.12), v3(.75, CUB + 2.1, 15.12), AZUL, .9)
for x in (-3.9, -2.3, 2.3, 3.9): c.quad(v3(x + .5, CUB + .9, 15.12), v3(x - .5, CUB + .9, 15.12), v3(x - .5, CUB + 2.0, 15.12), v3(x + .5, CUB + 2.0, 15.12), LUZ, .9)
c.caja((0, TOL + .10, 15.18), (2 * w, .22, .34), ORO, .5)
for z, h in ((17.6, 1.05), (19.0, 1.0)): x = ancho(z) * 1.03; espejo(c, [v3(x, 3.85, z + .42), v3(x, 3.85, z - .42), v3(x, 3.85 + h * .8, z - .42), v3(x, 3.85 + h * .8, z + .42)], LUZ, 1.)
# el espejo de popa: dos filas de ventanas entre molduras
E = [(-1.0, .58, HONDO), (.32, .80, AZUL), (1.88, .985, ORO), (2.12, 1.0, NATA if PIRATA else BLANCO), (REG, 1.02, NATA if PIRATA else BLANCO), (TOL - .28, 1.0, ORO), (TOL, 1.03, AZUL2), (TOL + .95, .80, None)]
for (y0, k0, col), (y1, k1, _) in zip(E, E[1:]): a, b = ancho(20) * k0, ancho(20) * k1; c.quad(v3(-a, y0, 20), v3(a, y0, 20), v3(b, y1, 20), v3(-b, y1, 20), col, .7)
for x in (-3.2, -1.6, 0, 1.6, 3.2): c.quad(v3(x - .55, 3.55, 20.05), v3(x + .55, 3.55, 20.05), v3(x + .55, 4.65, 20.05), v3(x - .55, 4.65, 20.05), LUZ, 1.)
for x in (-2.4, 0, 2.4): c.quad(v3(x - .5, .95, 20.05), v3(x + .5, .95, 20.05), v3(x + .5, 1.65, 20.05), v3(x - .5, 1.65, 20.05), HONDO, 1.)
for x in (-3.4, 3.4): c.tubo([(x, TOL + .5, 20.1), (x, TOL + 1.5, 20.25)], [.09, .07], MADERA2, 5); c.torno((x, TOL + 1.45, 20.25), [(0, 0), (.26, 0), (.34, .16), (.34, .80), (.40, .86), (.14, 1.14), (0, 1.2)], LUZ, 7, .7, [ORO, ORO, LUZ, ORO, ORO, ORO])
c.caja((0, .1, 20.45), (.22, 3.0, 1.0), MADERA2, .6)      # la pala del timon
# portas: el hueco, la tapa levantada y la boca del canon, que es de adorno
for z in ((9.7, 2.1, -5.5) if PIRATA else (11.6, 7.8, 4.0, .2, -3.6, -7.4)):
    a, b, d, e = [punto(z + s * .48, 2) * (1 - k) + punto(z + s * .48, 3) * k + v3(.05, 0, 0) for s, k in ((1, .28), (-1, .28), (-1, .86), (1, .86))]; espejo(c, [a, b, d, e], NEGRO, .9)
    f, g = d + v3(.55, .16, 0), e + v3(.55, .16, 0); espejo(c, [e, d, f, g], ORO, .8); espejo(c, [d, e, g, f], tono(AZUL, .8), .5)
    for s in (1, -1): o = (a + b + d + e) / 4 * v3(s, 1, 1); c.torno(o - v3(s * .3, 0, 0), [(.20, 0), (.17, 1.0), (.23, 1.02), (.23, 1.22), (0, 1.16)], (.42, .46, .58), 7, .4, eje=(s, 0, 0))
# ---------------------------------------------------------------- palos, vergas, baupres y jarcia
PZ, TOPE = 1.6, 19.5; c.tubo([(0, CUB, PZ), (0, 12.0, PZ), (0, TOPE, PZ)], [.42, .28, .12], MADERA2, 8); c.torno((0, 12.9, PZ), [(.30, 0), (.95, .28), (1.05, .95), (1.12, 1.0), (.98, 1.0), (.92, .35)], MADERA, 9, .6, [MADERA2, BLANCO, ORO, ORO, MADERA])
c.torno((0, TOPE, PZ), [(.12, 0), (.24, .10), (.24, .28), (0, .46)], ORO, 7, .4)
V1, V2 = 11.4, 16.0
for y, l, g in ((V1, 6.6, .19), (V2, 4.9, .15)): c.tubo([(-l, y, PZ - .45), (0, y, PZ - .45), (l, y, PZ - .45)], [g * .6, g, g * .6], PARDO, 6)
MZ = 17.7; c.tubo([(0, TOL, MZ), (0, 14.4, MZ)], [.24, .10], MADERA2, 7); c.torno((0, 14.4, MZ), [(.10, 0), (.18, .10), (0, .34)], ORO, 6, .4)
BP, BA = v3(0, 4.1, -18.6), v3(0, 6.7, -27.0); c.tubo([BP, BA], [.26, .11], MADERA2, 7); c.torno(BA, [(0, -.08), (.18, 0), (.18, .2), (0, .32)], ORO, 6, .4, eje=(0, .3, -.95))
for s in (1, -1):
    for z in (-.2, 2.2, 4.4): c.tubo([(s * (ancho(z) + .05), REG, z), (s * .25, 12.9, PZ)], [.045, .03], CUERDA, 3, 0, tapa=False)
    for y in (5.4, 7.4, 9.4): t = (y - REG) / (12.9 - REG); q = lambda z: v3(s * (ancho(z) + .05) * (1 - t) + s * .25 * t, y, z * (1 - t) + PZ * t); c.tubo([q(-.2), q(4.4)], [.025, .025], CUERDA, 3, 0, tapa=False)
for a, b in ((BA, (0, 18.6, PZ)), (BA, (0, .9, -19.9)), ((0, 18.6, PZ), (0, 14.2, MZ))): c.tubo([a, b], [.035, .03], CUERDA, 3, 0, tapa=False)
# el mascaron: una estela dorada que sube por la roda
c.tubo([(0, .6, -19.75), (0, 2.6, -20.35), (0, 4.3, -21.0), (0, 5.0, -21.0), (0, 4.9, -20.5)], [.16, .20, .20, .15, .06], ORO, 6)
for z, s in ((-6.2, -1), (8.2, 1)):      # los dos botes, con su lona
    for k0, k1 in zip((-2.1, -1.2, 1.2), (-1.2, 1.2, 2.1)):
        r = lambda k: .72 if abs(k) < 1.5 else .15
        for l in (1, -1): F = [v3(s * 2.95 + l * r(k0) * .6, CUB + .1, z + k0), v3(s * 2.95 + l * r(k1) * .6, CUB + .1, z + k1), v3(s * 2.95 + l * r(k1), CUB + .8, z + k1), v3(s * 2.95 + l * r(k0), CUB + .8, z + k0)]; F = F if l < 0 else [F[1], F[0], F[3], F[2]]; c.quad(*F, BLANCO, .5); G = [F[3], F[2], v3(s * 2.95, CUB + 1.1, F[2][2]), v3(s * 2.95, CUB + 1.1, F[3][2])]; c.quad(*G, AZUL2, .5)
for x, z in ((4.4, 2.6), (3.6, 2.5), (-4.4, 9.6), (-3.4, 4.2), (1.8, -6.6)): c.caja((x, CUB + .4, z), (.9, .8, .9), tono(MADERA, .96), .7)

# ---------------------------------------------------------------- velas: dos cuadras hinchadas hacia proa con su franja, dos foques y la mesana
def cuadra(p, y0, w0, y1, w1, comba, filas, cols, n=6, cae=0.):
    N_ = len(cols); f = lambda i, j: (lambda s, t: v3(((w0 * (1 - t) + w1 * t)) * s, y0 + (y1 - y0) * t + cae * (s * s) * (1 - t) + .30 * (1 - s * s) * (1 - t) * filas, PZ - .5 - comba * math.cos(s * math.pi * .46) * math.sin(math.pi * (.10 + .84 * (1 - t))) ** .8))(2 * i / n - 1, j / N_)
    for j in range(N_):
        for i in range(n): p.doble(f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1), cols[j][i] if isinstance(cols[j], list) else cols[j], .5, (int(j == 0) if PIRATA else 1, int(i == n - 1 or PIRATA), int(j == N_ - 1) if PIRATA else 1, int(i == 0 or PIRATA)))
def foque(p, a, b, d, comba, cols):
    N_ = len(cols); f = lambda i, j: (a * (1 - i / 3) + d * (i / 3)) * (1 - j / N_) + b * (j / N_) + v3(comba * math.sin(math.pi * i / 3 * .92) * math.sin(math.pi * (.08 + .80 * j / N_)) * (1 - j / N_ * .5), 0, 0)
    for j in range(N_):
        for i in range(3): p.doble(f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1), cols[j], .5, (1, int(i == 2), int(j < N_ - 1), int(i == 0)))
def mesana(p, comba, cols, cae=0.):
    a, b, d, e = v3(0, 6.9, MZ + .2), v3(0, 7.5 - cae, MZ + 5.6), v3(0, 13.6 - cae * 2.6, MZ + 3.2), v3(0, 11.2 - cae * 1.6, MZ + .2); N_ = len(cols); f = lambda i, j: (lambda s, t: (a * (1 - s) + b * s) * (1 - t) + (e * (1 - s) + d * s) * t + v3(comba * math.sin(math.pi * s * .94) * math.sin(math.pi * (.1 + .84 * t)), 0, 0))(i / 4, j / N_)
    for j in range(N_):
        for i in range(4): p.doble(f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1), cols[j], .5, (1, int(i == 3), 1, int(i == 0)))
    p.tubo([a - v3(0, .1, 0), b + v3(0, -.1, .2)], [.10, .07], PARDO, 5); p.tubo([e, d + v3(0, .2, .25)], [.09, .06], PARDO, 5)
RAYAS = [AZUL, BLANCO, AZUL, BLANCO, AZUL, BLANCO, AZUL]
v = Pieza('velas')
if PIRATA:
    con = lambda *donde: [[AZUL2 if (j, i) in donde else q for i, q in enumerate(RAYAS)] for j in range(4)]      # con esos panos remendados
    cuadra(v, 5.3, 6.5, V1 - .1, 5.7, 1.95, 1.6, con((1, 1), (2, 5)), 7); cuadra(v, V1 + .35, 5.2, V2 - .1, 3.9, 1.35, 1.2, con((0, 3))[:3], 7)
else: cuadra(v, 4.7, 6.3, V1 - .1, 6.1, 1.75, 1., [BLANCO, BLANCO, AZUL, BLANCO, BLANCO]); cuadra(v, V1 + .35, 5.7, V2 - .1, 4.5, 1.25, 1., [BLANCO, AZUL, BLANCO, BLANCO])
foque(v, BA + v3(0, .15, .3), v3(0, 17.4, PZ - .35), v3(0, 5.3, -14.5), 1.0, [BLANCO, AZUL, BLANCO, BLANCO, BLANCO]); foque(v, v3(0, 5.0, -20.6), v3(0, 14.0, PZ - .5), v3(0, 4.9, -9.0), .8, [BLANCO, BLANCO, AZUL2, BLANCO])
mesana(v, .9, [BLANCO, BLANCO, AZUL2, BLANCO] if PIRATA else [BLANCO, AZUL, BLANCO, BLANCO])
def tela(p, o, largo, alto, cols, n=5, cae=0.):      # la bandera: la agita el sombreador (UV2.y), a destiempo segun el alfa
    for i in range(n):
        a, b = largo * i / n, largo * (i + 1) / n; k = len(p.L)
        for j, col in enumerate(cols): h0, h1 = alto * (1 - j / len(cols)), alto * (1 - (j + 1) / len(cols)); p.doble(o + v3(0, h1 - cae * b * 0, a), o + v3(0, h1, b), o + v3(0, h0, b), o + v3(0, h0, a), col, .4, (int(j == len(cols) - 1), int(i == n - 1), int(j == 0), 0))
        for q in range(k, len(p.L)): x = float(p.V[q][2] - o[2]) / largo; p.L[q] = (p.L[q][0], .22 * x); p.A[q] = (1.7 * (1 - x)) % 1
tela(v, v3(0, TOPE - 1.5, PZ + .18), 3.6, 1.5, [HONDO, ORO, HONDO] if PIRATA else [AZUL, BLANCO, AZUL])
def gente(p, x, y, z, manda=False, sienta=False):      # vista desde el barco de al lado: cuerpo, cabeza y lo que lleva en ella. Va con las velas: vencido, ya no hay nadie a bordo
    k = 2 if sienta else 0; p.torno((x, y, z), [(.13, 0), (.17, .42), (.20, .80), (.24, 1.05), (.22, 1.32), (.08, 1.46)][k:], CAMISA, 6, .4, [CALZON, CALZON, CAMISA, CAMISA, CAMISA][k:]); p.torno((x, y + 1.42, z), [(.05, 0), (.15, .08), (.16, .22), (.10, .33)], PIEL, 6, .3)
    p.torno((x, y + 1.62, z), [(.17, 0), (.20, .07), (.17, .16), (0, .20)] if PIRATA else [(.16, 0), (.22, .10), (.22, .16), (0, .18)], ORO if manda else GORRA, 6, .5)
    for s in (1, -1): p.tubo([(x + s * .23, y + 1.24, z), (x + s * .33, y + .98, z - .06), (x + s * .27, y + .78, z - .20)], [.07, .06, .05], CAMISA, 4, .2, cols=[CAMISA, PIEL])
    if sienta: p.caja((x, y + .86, z - .22), (.34, .17, .52), CALZON, .3)
for x, z in ((4.6, -.6), (-4.7, 2.4), (3.4, -9.4), (-4.3, 10.6), (1.6, 5.4)): gente(v, x, CUB, z)
gente(v, .1, TOL, 16.2, True)      # quien manda, arriba

# ---------------------------------------------------------------- vencida: la mayor arriada sobre cubierta, la gavia colgando de su verga, los foques por el suelo y sin bandera
d = Pieza('caidas'); d.tubo([(-6.4, 4.3, PZ - .9), (0, 5.0, PZ - .9), (6.6, 5.9, PZ - .9)], [.12, .19, .12], PARDO, 6)
d.tubo([(-6.0, 3.6, PZ - 1.0), (-4.2, 3.7, PZ - 1.5), (-2.0, 3.5, PZ - 1.2), (.3, 4.2, PZ - 1.6), (2.4, 4.3, PZ - 1.1), (4.6, 5.0, PZ - 1.5), (6.1, 5.3, PZ - 1.0)], [.25, .95, .75, 1.0, .7, .85, .2], BLANCO, 7, cols=[BLANCO, AZUL, BLANCO, BLANCO, AZUL, BLANCO])
cuadra(d, 12.6, 3.0, V2 - .1, 4.5, .25, .2, [RAYAS[1:]] * 3 if PIRATA else [BLANCO, AZUL, BLANCO], 6, 1.9); mesana(d, .2, [BLANCO, AZUL, BLANCO], 1.5)
d.tubo([(.3, 3.2, -9.5), (-.5, 3.0, -12.5), (.2, 3.7, -15.6), (0, 4.6, -19.2), (0, 5.2, -22.5)], [.3, .8, .55, .42, .1], BLANCO, 6, cols=[BLANCO, AZUL2, BLANCO, BLANCO])

# ---------------------------------------------------------------- el bote en que se van: cinco a los remos, quien manda a popa y un pano blanco
q = Pieza('bote'); S = [(2.8, .56, .76), (2.0, .84, .68), (.6, 1.02, .64), (-1.0, 1.00, .68), (-2.3, .74, .80), (-3.2, .08, 1.0)]      # z, medio ancho y alto de la borda
for (z0, w0, h0), (z1, w1, h1) in zip(S, S[1:]):
    f = lambda z, w, h, k, g=0.: v3(max(0., w * k - g), -.25 + (h + .25) * (k - .5) * 2 if k > .5 else -.25, z)
    espejo(q, [f(z0, w0, h0, .5), f(z1, w1, h1, .5), f(z1, w1, h1, 1), f(z0, w0, h0, 1)], NATA, .6, (1, 0, 1, 0)); espejo(q, [f(z1, w1, h1, 1, .07), f(z0, w0, h0, 1, .07), f(z0, w0, h0, 1), f(z1, w1, h1, 1)][::-1], AZUL, .7, (1, 0, 1, 0))
    a, b = v3(max(0., w0 * .62), .16, z0), v3(max(0., w1 * .62), .16, z1); espejo(q, [b, a, f(z0, w0, h0, 1, .07), f(z1, w1, h1, 1, .07)], AZUL2, .4, (1, 0, 0, 0)); q.quad(a * v3(-1, 1, 1), a, b, b * v3(-1, 1, 1), MADERA, .4, (1, 0, 1, 0))
z, w, h = S[0]; q.quad(v3(-w * .5, -.25, z), v3(w * .5, -.25, z), v3(w, h, z), v3(-w, h, z), AZUL, .7); q.quad(v3(w * .6, .16, z - .06), v3(-w * .6, .16, z - .06), v3(-w, h, z - .06), v3(w, h, z - .06), AZUL2, .4)
for z, l in ((-1.5, 1.2), (-.4, 1.5), (.7, 1.5), (2.1, 1.1)): q.caja((0, .40, z), (l, .07, .30), MADERA2, .5)
for x, z in ((.30, -1.5), (-.42, -.4), (.42, -.4), (-.42, .7), (.42, .7)): gente(q, x, -.34, z, sienta=True)
gente(q, 0, -.34, 2.1, True, True)
for s, z in ((1, -1.5), (-1, -.4), (1, .7), (-1, .7)): q.tubo([(s * .30, .98, z - .42), (s * .95, .72, z - .60), (s * 2.55, .02, z - .95)], [.04, .04, .035], MADERA, 4, 0); q.caja((s * 2.72, -.03, z - .98), (.62, .05, .20), MADERA, .6)
q.tubo([(-.30, .5, 2.55), (-.30, 2.75, 2.62)], [.035, .03], MADERA2, 4, 0); tela(q, v3(-.30, 2.10, 2.62), 1.05, .62, [(1., 1., .98)], 4)

P = [c, v, d, q]; glb(AQUI + '/%s.glb' % CUAL, P, 'haz_barcos.py')
print(CUAL, {p.n: len(p.V) // 3 for p in P}, 'triangulos;', os.path.getsize(AQUI + '/%s.glb' % CUAL) // 1024, 'KB')
