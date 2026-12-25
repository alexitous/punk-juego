"""El bote de vela: escribe mar/barco.glb. Proa hacia -Z, origen en la linea de flotacion, metros.
Piezas: casco (con palo y pertrechos), vela (con botavara y pico; gira en el palo y se hincha hacia +X), foque, recogida (la vela aferrada, para el bote amarrado), rueda del timon y gallardete.
Lo que se le pone por el camino: quilla (Quilla Vieja), con petifoque y enrollado, y forro (Yunque), que es la quilla con el cobre encima: se ve una u otro, y asi es un solo dibujo.
En el forro, el alfa del color dice de que plancha es cada cara, de proa a popa; 1, lo que no es plancha (PoneForro las hace saltar una detras de otra).
Cada cara lleva en TEXCOORD_0 lo lejos que queda de sus cantos (0 y 1 en el borde) y en TEXCOORD_1.x la fuerza de su linea: lo que pide sombreadores/mar_pieza.gdshader.
uso: /root/habitacion-3d/venv/bin/python mar/haz_barco.py"""
import json, math, os, struct
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
CREMA, CORAL, MENTA, MADERA, MADERA2, PARDO = (.99, .96, .89), (.93, .47, .43), (.55, .83, .76), (.83, .64, .46), (.74, .54, .39), (.55, .39, .33)
AZUL, LATON, LUZ, CUERDA, FONDO = (.33, .50, .72), (.93, .74, .36), (1., .92, .62), (.90, .80, .62), (.24, .47, .55)
v3 = lambda *a: np.array(a, float)
tono = lambda c, k: tuple(min(1., max(0., v * k)) for v in c)


class Pieza:
    def __init__(s, nombre, centro=(0, 0, 0)): s.n, s.o = nombre, v3(*centro); s.V, s.N, s.C, s.U, s.L, s.A = [], [], [], [], [], []; s.alfa = 1.

    def quad(s, a, b, c, d, col, lin=.6, lados=(1, 1, 1, 1), nor=None, cols=None):
        """a, b, c, d en contra del reloj vistos desde fuera. lados: que cantos llevan linea (ab, bc, cd, da). nor: normales de cada esquina"""
        P = [np.asarray(p, float) for p in (a, b, c, d)]; n = np.cross(P[2] - P[0], P[3] - P[1]); n = n / max(1e-9, np.linalg.norm(n)); W = nor or [n] * 4; K = cols or [col] * 4
        x0, x1 = (0 if lados[3] else .5), (1 if lados[1] else .5); y0, y1 = (0 if lados[0] else .5), (1 if lados[2] else .5); uv = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        for i in (0, 1, 2, 0, 2, 3): s.V.append(P[i] - s.o); s.N.append(W[i]); s.C.append(K[i]); s.U.append(uv[i]); s.L.append((lin, 0)); s.A.append(s.alfa)

    def doble(s, a, b, c, d, col, lin=.6, lados=(1, 1, 1, 1), otro=None):
        s.quad(a, b, c, d, col, lin, lados); s.quad(b, a, d, c, otro or tono(col, .94), lin, (lados[0], lados[3], lados[2], lados[1]))

    def caja(s, c, m, col, lin=.6, gira=0.):
        """centro, medidas y giro en planta"""
        c, (w, h, l) = np.asarray(c, float), (q / 2 for q in m); q, r = math.cos(gira), math.sin(gira); p = lambda x, y, z: c + v3(x * w * q + z * l * r, y * h, -x * w * r + z * l * q)
        for a in (((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)), ((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)), ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)), ((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)), ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1))): s.quad(*[p(*k) for k in a], col, lin)

    def tubo(s, pts, radios, col, n=6, lin=.35, cols=None, tapa=True):
        """tubo por esos puntos"""
        P = [np.asarray(p, float) for p in pts]; R = []
        for i, p in enumerate(P):
            t = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; t = t / np.linalg.norm(t); w = np.cross(t, v3(0, 0, 1) if abs(t[2]) < .8 else v3(0, 1, 0)); w /= np.linalg.norm(w); u = np.cross(w, t); R.append([(w * math.cos(a) + u * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])
        for i in range(len(P) - 1):
            for k in range(n):
                q = (k + 1) % n; A, B, C, D = P[i] + R[i][k] * radios[i], P[i] + R[i][q] * radios[i], P[i + 1] + R[i + 1][q] * radios[i + 1], P[i + 1] + R[i + 1][k] * radios[i + 1]
                cara = [A, D, C, B]; nn = [R[i][k], R[i + 1][k], R[i + 1][q], R[i][q]]
                if np.dot(np.cross(cara[2] - cara[0], cara[3] - cara[1]), R[i][k] + R[i][q]) < 0: cara, nn = cara[::-1], nn[::-1]
                s.quad(*cara, cols[i] if cols else col, lin, (0, 0, 0, 0) if lin == 0 else (1, 0, 1, 0) if False else (0, 0, 0, 0), nn)
        if tapa:
            for i, sg in ((0, -1), (len(P) - 1, 1)):
                if radios[i] < .012: continue
                for k in range(0, n - 1, 2):
                    a, b, c, d = [P[i] + R[i][j % n] * radios[i] for j in (0, k + 1, k + 2, k + 2)]; t = P[-1] - P[-2] if sg > 0 else P[0] - P[1]
                    if np.dot(np.cross(b - a, c - a), t) < 0: b, c, d = c, b, b
                    s.quad(a, b, c, d, cols[min(i, len(cols) - 1)] if cols else col, 0)

    def torno(s, c, perfil, col, n=10, lin=.5, cols=None, eje=(0, 1, 0)):
        """perfil: [(radio, altura)] de abajo arriba"""
        c = np.asarray(c, float); e = np.asarray(eje, float); a = np.cross(e, v3(0, 0, 1) if abs(e[2]) < .8 else v3(1, 0, 0)); a /= np.linalg.norm(a); b = np.cross(a, e); d = [a * math.cos(t) + b * math.sin(t) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
        for i, ((r0, y0), (r1, y1)) in enumerate(zip(perfil, perfil[1:])):
            for k in range(n):
                q = (k + 1) % n; F = [c + d[k] * r0 + e * y0, c + d[q] * r0 + e * y0, c + d[q] * r1 + e * y1, c + d[k] * r1 + e * y1]; t = v3(y1 - y0, r0 - r1, 0); L = max(1e-6, np.linalg.norm(t)); N = [d[j] * t[0] / L + e * t[1] / L for j in (k, q, q, k)]
                if np.dot(np.cross(F[2] - F[0], F[3] - F[1]), N[0] + N[1]) < 0: F, N = F[::-1], N[::-1]
                s.quad(*F, cols[i] if cols else col, lin, (1, 0, 1, 0), N)


# ---------------------------------------------------------------- casco
L, B = 7.2, 1.16
def manga(u): return B * ((1 - max(0, u) ** 2.3) ** .72 if u > 0 else 1 - .34 * abs(u) ** 2.2)
def regala(u): return .80 + (.78 * u ** 2.6 if u > 0 else .34 * abs(u) ** 2)
def quilla(u): return -.46 + (.62 * u ** 5 if u > 0 else .22 * abs(u) ** 3)
S = [(0, 0), (.62, .30), (.90, .56), (.985, .80), (1., 1.)]      # manga y altura de cada traca, de la quilla a la regala
COL = [FONDO, tono(CORAL, .97), CORAL, CREMA]
def punto(u, j, lado, met=0.):
    a, h = S[j]; y0, y1 = quilla(u), regala(u); return v3(lado * max(0, manga(u) * a - met), y0 + (y1 - y0) * h, -u * L / 2 - (.30 * h * max(0, u) ** 3))
c = Pieza('casco'); U = [-1, -.72, -.44, -.16, .12, .36, .56, .74, .88, .97, 1.]
for u0, u1 in zip(U, U[1:]):
    for j in range(4):
        for l in (1, -1):
            F = [punto(u0, j, l), punto(u1, j, l), punto(u1, j + 1, l), punto(u0, j + 1, l)]; F = F if l > 0 else [F[1], F[0], F[3], F[2]]; c.quad(*F, COL[j], .75, (1, 0, 1, 0))
            if j == 0: continue
            G = [punto(u0, j, l, .06), punto(u1, j, l, .06), punto(u1, j + 1, l, .06), punto(u0, j + 1, l, .06)]; G = [G[1], G[0], G[3], G[2]] if l > 0 else G; c.quad(*G, tono(MADERA2, .92 + .05 * j), .5, (1, 0, 1, 0))
    for l in (1, -1):      # la regala
        e = v3(0, .05, 0); a, b = punto(u0, 4, l, -.05), punto(u1, 4, l, -.05); d, f = punto(u1, 4, l, .10), punto(u0, 4, l, .10); F = [a + e, b + e, d + e, f + e]; c.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), MADERA, .7, (1, 0, 1, 0))
        F = [a - e, b - e, b + e, a + e]; c.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), MADERA2, .5, (1, 0, 0, 0)); F = [d - e, f - e, f + e, d + e]; c.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), MADERA2, .3, (0, 0, 0, 0))
for j in range(4):      # el espejo de popa
    a, b, d, e = punto(-1, j, -1), punto(-1, j, 1), punto(-1, j + 1, 1), punto(-1, j + 1, -1); c.quad(a, b, d, e, [FONDO, CORAL, CORAL, CREMA][j], .75, (1, 1, 1, 1))
    if j: a, b, d, e = (punto(-1, k, l, .06) + v3(0, 0, -.06) for k, l in ((j, 1), (j, -1), (j + 1, -1), (j + 1, 1))); c.quad(a, b, d, e, MADERA2, .5)
c.caja((0, regala(-1) + .02, L / 2 - .02), (1.62, .10, .16), MADERA)
def cubierta(y, u0, u1, n, col):      # tablas a lo ancho
    q = np.linspace(u0, u1, n + 1)
    for i, (a, b) in enumerate(zip(q, q[1:])):
        def an(u): h = (y - quilla(u)) / (regala(u) - quilla(u)); return max(.02, manga(u) * np.interp(h, [s[1] for s in S], [s[0] for s in S]) - .05)
        c.quad(v3(-an(a), y, -a * L / 2), v3(an(a), y, -a * L / 2), v3(an(b), y, -b * L / 2 - .30 * max(0, b) ** 3 * .6), v3(-an(b), y, -b * L / 2 - .30 * max(0, b) ** 3 * .6), tono(col, 1. if i % 2 else .94), .55, (1, 0, 1, 0))
cubierta(.36, -.52, .60, 9, MADERA); cubierta(.54, -.985, -.52, 5, tono(MADERA, 1.06)); cubierta(.76, .60, .95, 4, tono(MADERA, 1.06))
an = manga(-.52) - .08; c.quad(v3(an, .36, .52 * L / 2), v3(-an, .36, .52 * L / 2), v3(-an, .54, .52 * L / 2), v3(an, .54, .52 * L / 2), MADERA2, .6)
an = manga(.60) - .10; c.quad(v3(-an, .36, -.60 * L / 2), v3(an, .36, -.60 * L / 2), v3(an, .76, -.60 * L / 2), v3(-an, .76, -.60 * L / 2), MADERA2, .6)
for u, h in ((-.24, .62), (.16, .62)): c.caja((0, h, -u * L / 2), (manga(u) * 1.9, .07, .34), MADERA, .6)
# roda y su voluta, con el farol colgado
rz = lambda h: -L / 2 - .30 * h - .02
c.tubo([(0, -.2, rz(0) + .16), (0, .4, rz(.4) + .03), (0, 1.15, rz(1) - .04), (0, 1.62, rz(1.1) - .20), (0, 1.86, rz(1.1) - .46), (0, 1.80, rz(1.1) - .72), (0, 1.60, rz(1.1) - .74), (0, 1.56, rz(1.1) - .58)], [.07, .09, .10, .09, .08, .065, .05, .035], MADERA2, 6)
c.tubo([(0, 1.80, rz(1.1) - .72), (0, 1.40, rz(1.1) - .74)], [.012, .012], PARDO, 4); c.torno((0, 1.06, rz(1.1) - .74), [(.0, 0), (.09, .0), (.11, .05), (.11, .26), (.13, .28), (.05, .37), (0, .38)], LUZ, 8, .7, [LATON, LATON, LUZ, LATON, LATON, LATON])
# ojos de buey pintados y numero de estrellas en la proa: dos lunares de laton
for l in (1, -1):
    for u in (.52, .30): p = punto(u, 3, l) * .5 + punto(u, 2, l) * .5; c.torno(p + v3(l * -.01, 0, 0), [(.10, 0), (.10, .035), (.06, .05), (0, .05)], LATON, 8, .5, [LATON, LATON, AZUL], (l, .05, 0))
# palo con su cofa de cesta
PZ, ALTO = -.95, 7.7
c.tubo([(0, .1, PZ), (0, 2.6, PZ), (0, ALTO, PZ)], [.095, .085, .05], MADERA2, 7); c.torno((0, ALTO, PZ), [(.05, 0), (.10, .05), (.10, .12), (0, .20)], LATON, 7, .4)
c.torno((0, .36, PZ), [(.20, 0), (.20, .12), (.10, .16)], PARDO, 8, .5)
for l in (1, -1):      # obenques
    for u, z in ((.02, .55), (.44, -.30)): p = punto(u, 4, l); c.tubo([p, (l * .05, 6.5, PZ)], [.013, .010], CUERDA, 3, 0, tapa=False)
c.tubo([(0, 1.70, rz(1.1) - .40), (0, 6.6, PZ)], [.012, .010], CUERDA, 3, 0, tapa=False); c.tubo([(0, regala(-1) + .05, L / 2), (0, 7.4, PZ)], [.012, .010], CUERDA, 3, 0, tapa=False)
# pertrechos: barril, caja, rollo de cabo, remos y manta
c.torno((.50, .36, .35), [(.18, 0), (.23, .16), (.24, .27), (.23, .38), (.18, .54), (0, .54)], MADERA, 9, .6, [MADERA, PARDO, MADERA, PARDO, tono(MADERA, 1.08)]); c.caja((-.50, .57, .25), (.46, .42, .42), tono(MADERA, 1.05), .8, .25); c.caja((-.50, .80, .25), (.50, .05, .46), MADERA2, .7, .25)
for k in range(3): c.torno((.34, .80 + .05 * k, -2.45), [(.13, 0), (.22, .0), (.24, .03), (.22, .06), (.13, .06)], CUERDA, 9, .4)
for l in (1, -1): c.tubo([(l * .80, .74, 1.2), (l * .82, .74, -1.4)], [.03, .03], MADERA, 5); c.caja((l * .80, .76, -1.75), (.05, .16, .75), MENTA, .7)
# columna del timon y farol de popa
TZ, TY = 2.02, 1.52
c.torno((0, .54, TZ), [(.20, 0), (.20, .06), (.11, .12), (.09, .62), (.15, .72), (.15, .78), (.05, .82)], MADERA2, 8, .6, [PARDO, PARDO, MADERA2, LATON, LATON, LATON]); c.caja((0, TY - .10, TZ), (.16, .30, .20), PARDO, .6)
c.tubo([(.62, regala(-1), L / 2 - .02), (.62, 1.75, L / 2 + .02)], [.035, .03], MADERA2, 5); c.torno((.62, 1.72, L / 2 + .02), [(.0, 0), (.10, .0), (.13, .06), (.13, .34), (.16, .36), (.06, .48), (0, .50)], LUZ, 8, .7, [LATON, LATON, LUZ, LATON, LATON, LATON])
# pala del timon
c.caja((0, -.10, L / 2 + .16), (.07, 1.10, .46), MADERA2, .7)

# ---------------------------------------------------------------- rueda: mira a popa, hacia quien la lleva
r = Pieza('rueda', (0, TY, TZ + .14)); n = 16; o = v3(0, TY, TZ + .14)
for k in range(n):
    a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; q = lambda t, R, z: o + v3(math.cos(t) * R, math.sin(t) * R, z)
    r.quad(q(a, .33, .035), q(a, .42, .035), q(b, .42, .035), q(b, .33, .035), MADERA, .7, (0, 1, 0, 1)); r.quad(q(b, .33, -.035), q(b, .42, -.035), q(a, .42, -.035), q(a, .33, -.035), MADERA, .7, (0, 1, 0, 1)); r.quad(q(a, .42, .035), q(a, .42, -.035), q(b, .42, -.035), q(b, .42, .035), MADERA2, .3, (0, 0, 0, 0)); r.quad(q(b, .33, .035), q(b, .33, -.035), q(a, .33, -.035), q(a, .33, .035), PARDO, .3, (0, 0, 0, 0))
for k in range(8): t = 2 * math.pi * k / 8; r.tubo([o, o + v3(math.cos(t), math.sin(t), 0) * .36, o + v3(math.cos(t), math.sin(t), 0) * .56], [.022, .026, .034], MADERA2 if k else CORAL, 5)
r.torno(o + v3(0, 0, -.05), [(.09, 0), (.09, .10), (.05, .13), (0, .13)], LATON, 8, .5, eje=(0, 0, 1))

# ---------------------------------------------------------------- vela cangreja, con comba hacia +X
def vela(P, esquinas, nx, ny, comba, cols, cinta=None):
    a, b, d, e = [v3(*q) for q in esquinas]      # abajo palo, abajo popa, arriba popa, arriba palo
    def f(i, j):
        s, t = i / nx, j / ny; p = (a * (1 - s) + b * s) * (1 - t) + (e * (1 - s) + d * s) * t; g = math.sin(math.pi * min(1, s * .94)) ** .8 * math.sin(math.pi * (.10 + .84 * t)) ** .9; return p + v3(comba * g, 0, .10 * math.sin(math.pi * t) * s)
    for j in range(ny):
        for i in range(nx): P.doble(f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1), cols[j % len(cols)], .55, (1, int(i == nx - 1), 1, int(i == 0)))
    return f
BY = 2.42; w = Pieza('vela', (0, 0, PZ)); LB = 3.75
f = vela(w, ((0, BY + .06, PZ + .12), (0, BY + .22, PZ + LB - .1), (0, 7.05, PZ + 1.95), (0, 5.55, PZ + .10)), 6, 7, .62, [CREMA, CORAL])
w.tubo([(0, BY - .02, PZ + .05), (0, BY + .14, PZ + LB)], [.06, .045], MADERA2, 6); w.tubo([(0, 5.45, PZ + .04), (0, 7.22, PZ + 2.15)], [.055, .04], MADERA2, 6)
# la luna de la vela, por los dos lados
for l in (1, -1):
    K = [(2.55 / 6 + .150 * math.cos(t), 4.05 / 7 + .135 * math.sin(t)) for t in np.linspace(.9, 5.4, 11)]; Q = [(2.55 / 6 + .085 + .115 * math.cos(t), 4.05 / 7 + .012 + .100 * math.sin(t)) for t in np.linspace(1.25, 5.05, 11)]
    g = lambda q: f(q[0] * 6, q[1] * 7) + v3(l * .035, 0, 0)
    for i in range(10): F = [g(K[i]), g(K[i + 1]), g(Q[i + 1]), g(Q[i])]; w.quad(*(F if l < 0 else [F[1], F[0], F[3], F[2]]), AZUL, 0)
q = Pieza('foque', (0, 0, PZ)); a, b, d = v3(0, 1.86, rz(1.1) - .34), v3(0, 6.35, PZ - .10), v3(0, 2.15, PZ - .25); N = 6
def g(i, j):
    t = j / N; s = i / 3; p = (a * (1 - s) + d * s) * (1 - t) + b * t; return p + v3(.36 * math.sin(math.pi * s * .92) * math.sin(math.pi * (.08 + .80 * t)) * (1 - t * .5), 0, 0)
for j in range(N):
    for i in range(3): q.doble(g(i, j), g(i + 1, j), g(i + 1, j + 1), g(i, j + 1), MENTA if j != 1 else CREMA, .55, (1, int(i == 2), int(j < N - 1), int(i == 0)))

# ---------------------------------------------------------------- lo que cambia al ponerle quilla en Quilla Vieja: forro azul con su filete de laton, tajamar, baupres y otro foque
k = Pieza('quilla'); FORRO, FILETE = (.27, .42, .68), LATON
for u0, u1 in zip(U, U[1:]):
    for l in (1, -1):
        for j, col in ((1, FORRO), (2, tono(FORRO, 1.14))): F = [punto(u0, j, l, -.025), punto(u1, j, l, -.025), punto(u1, j + 1, l, -.025), punto(u0, j + 1, l, -.025)]; k.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), col, .75, (1, 0, 1, 0))
        A, D = [punto(q, 3, l, -.05) for q in (u0, u1)]; e = v3(0, .045, 0); F = [A - e, D - e, D + e, A + e]; k.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), FILETE, .3, (0, 0, 0, 0))
for j in (1, 2): a, b, d, e = (punto(-1, q, l) + v3(0, 0, .02) for q, l in ((j, -1), (j, 1), (j + 1, 1), (j + 1, -1))); k.quad(a, b, d, e, FORRO, .75)
Q = [(z, y) for z, y in ((-3.05, -.44), (-3.62, -.10), (-3.86, .45), (-3.98, 1.0), (-4.10, 1.42))]      # el tajamar
for (z0, y0), (z1, y1) in zip(Q, Q[1:]):
    for l in (1, -1): F = [v3(l * .06, y0, z0 + .30), v3(l * .045, y0, z0), v3(l * .045, y1, z1), v3(l * .06, y1, z1 + .30)]; k.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), FILETE, .5, (0, 1, 0, 0))
    k.quad(v3(.045, y0, z0), v3(-.045, y0, z0), v3(-.045, y1, z1), v3(.045, y1, z1), tono(FILETE, 1.05), .2, (0, 0, 0, 0))
k.caja((0, -.78, .55), (.10, .72, 4.6), FORRO, .6)      # y la quilla, que casi siempre va debajo del agua
BP, BA = v3(0, 1.36, -3.55), v3(0, 2.34, -6.15); k.tubo([BP, BA], [.085, .045], MADERA2, 7); k.torno(BA, [(0, -.05), (.075, 0), (.075, .08), (0, .13)], LATON, 7, .4, eje=(0, .35, -.94)); k.tubo([BA, (0, 7.35, PZ)], [.012, .010], CUERDA, 3, 0, tapa=False); k.tubo([BA, (0, .25, -3.70)], [.012, .012], CUERDA, 3, 0, tapa=False)
o2 = Pieza('petifoque', (0, 0, PZ)); a2, b2, d2 = BA + v3(0, .06, .10), v3(0, 7.10, PZ - .12), v3(0, 2.35, -3.35); N2 = 7
def g2(i, j):
    t = j / N2; s = i / 3; p = (a2 * (1 - s) + d2 * s) * (1 - t) + b2 * t; return p + v3(.52 * math.sin(math.pi * s * .92) * math.sin(math.pi * (.08 + .80 * t)) * (1 - t * .5), 0, 0)
for j in range(N2):
    for i in range(3): o2.doble(g2(i, j), g2(i + 1, j), g2(i + 1, j + 1), g2(i, j + 1), FORRO if j in (1, 2) else CREMA, .55, (1, int(i == 2), int(j < N2 - 1), int(i == 0)))
rl = Pieza('enrollado'); rl.tubo([BP * (1 - q) + BA * q + v3(0, .15, 0) for q in np.linspace(.12, .92, 7)], [.05, .13, .11, .14, .11, .12, .04], CREMA, 7, cols=[CREMA, FORRO, CREMA, CREMA, FORRO, CREMA])      # con la vela recogida

# ---------------------------------------------------------------- el forro de cobre de Yunque: planchas a rompejuntas con sus clavos, de la quilla a un palmo largo por encima del agua
fo = Pieza('forro'); fo.V, fo.N, fo.C, fo.U, fo.L, fo.A = (list(q) for q in (k.V, k.N, k.C, k.U, k.L, k.A)); COBRE, CLAVO = (.88, .50, .33), (1., .80, .58); H4 = (.0, .30, .56, .68)
def cp(u, h, l, met): a = np.interp(h, [s[1] for s in S], [s[0] for s in S]); y0, y1 = quilla(u), regala(u); return v3(l * max(.0, manga(u) * a - met), y0 + (y1 - y0) * h, -u * L / 2 - .30 * h * max(0, u) ** 3)
JUNTAS = [U, [-1, -.86, -.58, -.30, -.02, .24, .46, .65, .81, .93, 1.], U]; ORDEN = {}
def placa(u0, u1, h0, h1, n, tono_):
    fo.alfa = n / 255; cortes = [u0] + [q for q in U if u0 + 1e-6 < q < u1 - 1e-6] + [u1]
    for l in (1, -1):
        for a, b in zip(cortes, cortes[1:]):
            F = [cp(a, h0, l, -.036), cp(b, h0, l, -.036), cp(b, h1, l, -.046), cp(a, h1, l, -.046)]; K = [tono(COBRE, tono_ * .90)] * 2 + [tono(COBRE, tono_ * 1.12)] * 2; m = (1, int(b == u1), 1, int(a == u0))
            fo.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), COBRE, .85, m if l > 0 else (m[0], m[3], m[2], m[1]), cols=K)
        largo = (u1 - u0) * L / 2; nc = max(2, round(largo / .24)); r = .021      # los clavos, a lo largo del canto de arriba y, donde se ve, tambien del de abajo
        for h, met in ((h1 - .035, -.053), (h0 + .035, -.046)):
            if h0 == 0 and h < .2: continue
            for i in range(nc):
                q = u0 + (u1 - u0) * (i + .5) / nc; o = cp(q, h, l, met); e = v3(0, 0, r * 1.25); g = v3(0, r * 1.25, 0); F = [o + e, o - g, o - e, o + g]; F = F if np.cross(F[2] - F[0], F[3] - F[1])[0] * l > 0 else F[::-1]; fo.quad(*F, CLAVO, 0)
n = 0
for i in range(10):
    for j in range(3): c0, c1 = JUNTAS[j][9 - i], JUNTAS[j][10 - i]; placa(c0, c1, H4[j], H4[j + 1], n, (1., .93, 1.06)[(i * 2 + j) % 3]); n += 1
    fo.alfa = (n - 1) / 255      # el remate de arriba, con la ultima de su columna
    for l in (1, -1): A, D = cp(U[9 - i], H4[-1], l, -.066), cp(U[10 - i], H4[-1], l, -.066); e = v3(0, .028, 0); F = [A - e, D - e, D + e, A + e]; fo.quad(*(F if l > 0 else [F[1], F[0], F[3], F[2]]), tono(COBRE, 1.22), .3, (0, 0, 0, 0))
fo.alfa = n / 255      # y a popa, el espejo, la pala del timon y la zapata de la quilla
for h0, h1, m_ in ((.0, .30, .92), (.30, H4[-1], 1.04)): a, b, d, e = (cp(-1, h_, l, -.01) + v3(0, 0, .035) for h_, l in ((h0, -1), (h0, 1), (h1, 1), (h1, -1))); fo.quad(a, b, d, e, tono(COBRE, m_), .85)
fo.caja((0, -.24, L / 2 + .16), (.10, .86, .50), COBRE, .7); fo.caja((0, -.755, .55), (.13, .80, 4.66), tono(COBRE, .94), .7); PLANCHAS = n + 1; fo.alfa = 1.

# ---------------------------------------------------------------- vela aferrada
h = Pieza('recogida', (0, 0, PZ)); h.tubo([(0, BY - .02, PZ + .05), (0, BY + .14, PZ + LB)], [.06, .045], MADERA2, 6); z = np.linspace(.18, LB - .25, 9)
h.tubo([(.03 * math.sin(k * 2.1), BY + .20 + .16 * a / LB, PZ + a) for k, a in enumerate(z)], [.09, .20, .17, .22, .18, .21, .16, .17, .06], CREMA, 7, cols=[CREMA, CORAL, CREMA, CREMA, CORAL, CREMA, CORAL, CREMA])
for a in (.75, 1.65, 2.6): h.torno((0, BY + .19 + .16 * a / LB, PZ + a), [(.215, -.03), (.235, 0), (.215, .03)], PARDO, 7, .3, eje=(0, 0, 1))
h.tubo([(0, BY + .5, PZ + .3), (0, BY + .42, PZ + 2.3)], [.05, .035], MADERA2, 5)
# ---------------------------------------------------------------- gallardete: hacia popa
y = Pieza('gallardete', (0, ALTO + .02, PZ)); e = [(0, .17), (.35, .155), (.7, .12), (1.05, .08), (1.4, .015)]
for (a0, b0), (a1, b1) in zip(e, e[1:]): y.doble(v3(.05 * math.sin(a0 * 5), ALTO + .02 - b0, PZ + a0), v3(.05 * math.sin(a1 * 5), ALTO + .02 - b1, PZ + a1), v3(.05 * math.sin(a1 * 5), ALTO + .02 + b1, PZ + a1), v3(.05 * math.sin(a0 * 5), ALTO + .02 + b0, PZ + a0), CORAL, .6, (1, 0, 1, 0))


# ---------------------------------------------------------------- GLB
def glb(ruta, piezas):
    b = bytearray(); vis, acc, mal, nod = [], [], [], []
    def mete(a, comp, tipo, norm=False, mm=False):
        while len(b) % 4: b.append(0)
        d = a.tobytes(); vis.append(dict(buffer=0, byteOffset=len(b), byteLength=len(d), target=34962)); b.extend(d); q = dict(bufferView=len(vis) - 1, componentType=comp, count=len(a), type=tipo)
        if norm: q['normalized'] = True
        if mm: q['min'] = [float(v) for v in a.min(0)]; q['max'] = [float(v) for v in a.max(0)]
        acc.append(q); return len(acc) - 1
    F = lambda a: np.asarray(a, np.float32)
    for p in piezas:
        N = F(p.N); N /= np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
        at = dict(POSITION=mete(F(p.V), 5126, 'VEC3', mm=True), NORMAL=mete(N, 5126, 'VEC3'), TEXCOORD_0=mete(F(p.U), 5126, 'VEC2'), TEXCOORD_1=mete(F(p.L), 5126, 'VEC2'), COLOR_0=mete((np.c_[np.array(p.C), np.array(p.A)] * 255 + .5).astype(np.uint8), 5121, 'VEC4', norm=True))
        mal.append(dict(name=p.n, primitives=[dict(attributes=at, material=0)])); nod.append(dict(name=p.n, mesh=len(mal) - 1, translation=[float(v) for v in p.o]))
    j = dict(asset=dict(version='2.0', generator='haz_barco.py'), scene=0, scenes=[dict(name='barco', nodes=list(range(len(nod))))], nodes=nod, meshes=mal, materials=[dict(name='mar')], accessors=acc, bufferViews=vis, buffers=[dict(byteLength=len(b))])
    J = json.dumps(j, separators=(',', ':')).encode(); J += b' ' * (-len(J) % 4); b += b'\0' * (-len(b) % 4); open(ruta, 'wb').write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(J) + 8 + len(b)) + struct.pack('<II', len(J), 0x4E4F534A) + J + struct.pack('<II', len(b), 0x004E4942) + bytes(b))


P = [c, w, q, h, r, y, k, o2, rl, fo]
glb(AQUI + '/barco.glb', P)
print({p.n: len(p.V) // 3 for p in P}, 'triangulos;', os.path.getsize(AQUI + '/barco.glb') // 1024, 'KB; timonel en z = %.2f, cubierta a %.2f; %d planchas' % (TZ + .62, .54, PLANCHAS))
