"""Que se pisa en cada sitio de cada isla y a cuantos metros esta el mar, en casillas de dos metros, para los pasos y el ruido de la orilla. Lo saca de lo que ya hay: que
textura lleva el suelo (<barrio>_suelo.png, el azul) y el mapa dibujado (mapa.png), que dice donde hay agua, tablas y roca. Escribe guiones/sonido/suelos_datos.gd.
Con una isla nueva: `suelos.py [raiz de otra copia, si esta alli]` otra vez. A la que falte, el juego le pone lo que digan sus barrios."""
import base64, glob, os, re, sys, zlib
import numpy as np
from PIL import Image

R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CASILLA = 2.0
TIPOS = ["piedra", "tierra", "hierba", "arena", "madera", "agua"]
DE = {"adoquin": 0, "losa": 0, "tierra": 1, "hierba": 2, "arena": 3}


def constante(texto, nombre):
    return eval(re.search(r"const %s := (\{.*?\n\}|\[.*?\])" % nombre, texto, re.S).group(1))


def isla(datos, carpeta):
    t = open(datos).read()
    x0, z0, ancho, fondo = constante(t, "SUELO")
    n, m = int(np.ceil(ancho / CASILLA)), int(np.ceil(fondo / CASILLA))
    x, z = np.meshgrid(x0 + (np.arange(n) + 0.5) * CASILLA, z0 + (np.arange(m) + 0.5) * CASILLA)
    mapa = Image.open(carpeta + "mapa.png").convert("RGB")
    esc = mapa.size[0] / ancho
    q = np.asarray(mapa.resize((n, m), Image.BOX)).astype(int)
    medio = np.asarray(mapa).astype(int)[np.clip(((z - z0) * esc).astype(int), 0, mapa.size[1] - 1), np.clip(((x - x0) * esc).astype(int), 0, mapa.size[0] - 1)]
    r, g, b = medio[..., 0], medio[..., 1], medio[..., 2]
    tipo = np.full((m, n), 2)
    segunda = np.zeros((m, n), bool)
    for barrio, d in constante(t, "BARRIOS").items():
        s = np.asarray(Image.open("%s%s_suelo.png" % (carpeta, barrio)).convert("RGB"))[..., 2]
        u, v = (x - d[1]) / (d[3] - d[1]), (z - d[2]) / (d[4] - d[2])
        en = (u >= 0) & (u < 1) & (v >= 0) & (v < 1)
        dos = np.zeros((m, n), bool)
        dos[en] = s[(v[en] * s.shape[0]).astype(int), (u[en] * s.shape[1]).astype(int)] > 127
        tipo[en] = np.where(dos, DE[d[6]], DE[d[5]])[en]
        segunda |= dos
    gris = (medio.max(-1) - medio.min(-1) < 16) & (medio.mean(-1) > 170) & (medio.mean(-1) < 236)
    tipo[gris] = 0
    tabla = (r > 226) & (r < 243) & (g < r - 10) & (r - b > 32) & (r - b < 50) & ~segunda
    tipo[tabla] = 4
    agua = (q[..., 2] > q[..., 0] + 70) & (q[..., 2] > 180)
    tipo[agua] = 5
    # el mar es el agua que llega al borde del dibujo; un estanque, no
    mar = np.zeros((m, n), bool)
    pila = [(i, k) for i in range(m) for k in range(n) if agua[i, k] and (i in (0, m - 1) or k in (0, n - 1))]
    while pila:
        i, k = pila.pop()
        if 0 <= i < m and 0 <= k < n and agua[i, k] and not mar[i, k]:
            mar[i, k] = True
            pila += [(i + 1, k), (i - 1, k), (i, k + 1), (i, k - 1)]
    lejos = np.where(mar, 0.0, 99.0)
    for _ in range(40):            # cuanto falta para el mar, a pasos de una casilla
        p = np.pad(lejos, 1, constant_values=99.0)
        lejos = np.minimum.reduce([lejos] + [p[1 + a:m + 1 + a, 1 + c:n + 1 + c] + np.hypot(a, c) for a in (-1, 0, 1) for c in (-1, 0, 1) if a or c])
    junto = (tipo + 8 * np.minimum(31, np.round(lejos)).astype(int)).astype(np.uint8)
    cuenta = " ".join("%s %d" % (TIPOS[i], (tipo == i).sum()) for i in range(6))
    return [x0, z0, n, m, base64.b64encode(zlib.compress(junto.tobytes(), 9)).decode()], cuenta


if __name__ == "__main__":
    a = sys.argv[1] if len(sys.argv) > 1 else R
    todas = {"albada": (a + "/guiones/escenario/villa_datos.gd", a + "/escenario/")}
    for f in sorted(glob.glob(a + "/islas/*/datos.gd")):
        todas[os.path.basename(os.path.dirname(f))] = (f, os.path.dirname(f) + "/")
    with open(R + "/guiones/sonido/suelos_datos.gd", "w") as g:
        g.write("class_name SuelosDatos\nextends RefCounted\n## Lo escribe sonidos/taller/suelos.py: no se toca a mano. isla -> [x, z de la esquina, casillas de ancho, de fondo, lo que hay en cada una]\n\n")
        g.write("const CASILLA := %.1f\nconst ISLAS := {\n" % CASILLA)
        for k, (d, c) in todas.items():
            if any(b[5] not in DE for b in constante(open(d).read(), "BARRIOS").values()):
                continue          # la cubierta de un barco (Abordaje): no es una isla, y de lo que se pisa en ella se ocupa el juego
            v, cuenta = isla(d, c)
            print("%-12s %3d x %3d, %5d letras: %s" % (k, v[2], v[3], len(v[4]), cuenta))
            g.write('\t"%s": [%.1f, %.1f, %d, %d, "%s"],\n' % (k, *v))
        g.write("}\n")
