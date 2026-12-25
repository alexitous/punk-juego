"""Dibuja las mallas que saca mallas.gd, con las cuentas de comun_pieza.gdshader mas o menos: desde atras (como se ven jugando), de lado y de frente.
uso: mallas.py <mallas.json> <salida.png>. Lo llama mallas.sh"""
import base64, json, sys
import numpy as np
from PIL import Image, ImageDraw

d = json.load(open(sys.argv[1]))
sale = sys.argv[2]
T = 300
LUZ = np.array([-0.42, 0.58, 0.70]); LUZ = LUZ / np.linalg.norm(LUZ)
SOMBRA = np.array([0.68, 0.62, 0.78])
TINTA = np.array([0.05, 0.04, 0.047])
OTRO = np.array([0.10, 0.09, 0.10])


def giro(guinada, cabeceo):
    a, b = np.radians(guinada), np.radians(cabeceo)
    y = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    x = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
    return x @ y


def dibuja(m, R, otro):
    v = np.frombuffer(base64.b64decode(m["v"]), np.float32).reshape(-1, 3).astype(float)
    n = np.frombuffer(base64.b64decode(m["n"]), np.float32).reshape(-1, 3).astype(float)
    c = np.frombuffer(base64.b64decode(m["c"]), np.float32).reshape(-1, 4).astype(float)
    u = np.frombuffer(base64.b64decode(m["u"]), np.float32).reshape(-1, 2).astype(float)
    q = np.frombuffer(base64.b64decode(m["q"]), np.float32).reshape(-1, 2).astype(float)
    i = np.frombuffer(base64.b64decode(m["i"]), np.int32).reshape(-1, 3)
    p, nn = v @ R.T, n @ R.T
    lo, hi = p.min(0), p.max(0)
    k = (T - 24) / max(hi[0] - lo[0], hi[1] - lo[1])
    tinta = c[:, 3] < 0.5
    p = p + nn * tinta[:, None] * (1.6 / k)
    x = (p[:, 0] - (lo[0] + hi[0]) / 2) * k + T / 2
    y = T / 2 - (p[:, 1] - (lo[1] + hi[1]) / 2) * k
    z = p[:, 2] * k
    img = np.ones((T, T, 3)) * np.array([0.80, 0.76, 0.68])
    zb = np.full((T, T), -1e9)
    for a, b, e in i:
        ar = (x[b] - x[a]) * (y[e] - y[a]) - (x[e] - x[a]) * (y[b] - y[a])
        if ar <= 1e-6:       # en Godot la cara buena va en el sentido del reloj
            continue
        x0, x1 = int(max(0, np.floor(min(x[a], x[b], x[e])))), int(min(T - 1, np.ceil(max(x[a], x[b], x[e]))))
        y0, y1 = int(max(0, np.floor(min(y[a], y[b], y[e])))), int(min(T - 1, np.ceil(max(y[a], y[b], y[e]))))
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        wa = ((x[b] - gx) * (y[e] - gy) - (x[e] - gx) * (y[b] - gy)) / ar
        wb = ((x[e] - gx) * (y[a] - gy) - (x[a] - gx) * (y[e] - gy)) / ar
        we = 1 - wa - wb
        zz = wa * z[a] + wb * z[b] + we * z[e]
        s = (wa >= -1e-3) & (wb >= -1e-3) & (we >= -1e-3) & (zz > zb[y0:y1 + 1, x0:x1 + 1])
        if not s.any():
            continue
        if tinta[a]:
            col = np.broadcast_to(TINTA, gx.shape + (3,))
        else:
            base = np.broadcast_to(c[a, :3], gx.shape + (3,)).copy()
            uu = wa * u[a, 0] + wb * u[b, 0] + we * u[e, 0]
            vv = wa * u[a, 1] + wb * u[b, 1] + we * u[e, 1]
            que = int(q[a, 0] + 0.5)
            r = {3: lambda: np.abs(((uu + vv) * 1.9) % 1 - .5) < .25, 4: lambda: np.abs((uu * 3.0) % 1 - .5) < .25}.get(que)
            if r is not None:
                base[r()] = otro
            if que == 2:
                base[np.abs(((vv * 26 + 1.6 * np.sin(uu * 5)) * .31) % 1 - .5) < .065] *= .7
            N = wa[..., None] * nn[a] + wb[..., None] * nn[b] + we[..., None] * nn[e]
            N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-6)
            l = N @ LUZ
            col = np.where((l > .045)[..., None], base, base * SOMBRA)
            col = np.where((l > .72)[..., None], np.minimum(base * 1.10 + .045, 1), col)
        img[y0:y1 + 1, x0:x1 + 1][s] = col[s]
        zb[y0:y1 + 1, x0:x1 + 1][s] = zz[s]
    return Image.fromarray((img.clip(0, 1) * 255).astype(np.uint8))


# la camara mira a -Z: para ver algo que mira a +Z desde atras se le da media vuelta
VISTAS = [("desde atras", giro(180 + 14, 20)), ("de lado", giro(-90, 6)), ("de frente", giro(18, 14))]
nombres = list(d)
hoja = Image.new("RGB", (T * 3 + 12, (T + 22) * len(nombres)), "white")
for f, k in enumerate(nombres):
    ImageDraw.Draw(hoja).text((4, f * (T + 22) + 4), k + "   " + " | ".join(v[0] for v in VISTAS), fill="black")
    for j, (_, R) in enumerate(VISTAS):
        hoja.paste(dibuja(d[k], R, OTRO), (j * (T + 6), f * (T + 22) + 22))
hoja.save(sale)
print(sale, hoja.size)
