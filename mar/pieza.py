"""Con lo que se hacen los modelos del mar (haz_barco.py, haz_patrullera.py): cuadros, cajas, tubos y tornos, y el GLB.
Cada cara lleva en TEXCOORD_0 lo lejos que queda de sus cantos (0 y 1 en el borde) y en TEXCOORD_1.x la fuerza de su linea: lo que pide sombreadores/mar_pieza.gdshader. Proa hacia -Z y metros."""
import json, math, os, struct
import numpy as np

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


def glb(ruta, piezas, de='haz_barco.py'):
    """un nodo por pieza, con su origen; todas con el mismo material, que se cambia en el juego"""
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
    j = dict(asset=dict(version='2.0', generator=de), scene=0, scenes=[dict(name='barco', nodes=list(range(len(nod))))], nodes=nod, meshes=mal, materials=[dict(name='mar')], accessors=acc, bufferViews=vis, buffers=[dict(byteLength=len(b))])
    J = json.dumps(j, separators=(',', ':')).encode(); J += b' ' * (-len(J) % 4); b += b'\0' * (-len(b) % 4); open(ruta, 'wb').write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(J) + 8 + len(b)) + struct.pack('<II', len(J), 0x4E4F534A) + J + struct.pack('<II', len(b), 0x004E4942) + bytes(b))
