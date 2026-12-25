"""Pasa mundo.json al juego: escribe guiones/mundo/carta_datos.gd (class_name CartaDatos), con lo que hace falta para navegar y para dibujar la carta.
mundo.json sigue siendo la fuente de verdad: si se cambia, se vuelve a pasar esto. Las distancias salen en metros enteros, con x al este y z al sur.
Los emblemas del mapa se graban forma a forma y se les da bulto, para que la silueta de cada isla en el mar sea la misma que en el mapa.
uso: /root/rl-venv/bin/python mundo/al_juego.py"""
import json, math, os, sys
sys.dont_write_bytecode = True
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import emblemas as E
import pinta_mundo as P

D = json.load(open(AQUI + '/mundo.json', encoding='utf-8'))
SALE = AQUI + '/../guiones/mundo/carta_datos.gd'
TIPOS = ['arena', 'pinar', 'roja', 'otono', 'aguja', 'ceniza']
RAYA = .024      # lo que mide de ancho una linea de grueso 1, en partes del emblema

km = lambda p: [int(round(v * 1000)) for v in p]
def hexa(c): return int(c[1:], 16) if isinstance(c, str) else (int(c[0]) << 16) + (int(c[1]) << 8) + int(c[2])
def plano(p): return [int(round(v)) for q in p for v in q]


def aligera(p, tol):
    """quita del contorno cerrado los puntos que no cambian la forma en mas de `tol` metros (Douglas-Peucker)"""
    p = np.asarray(p, float); n = len(p); a = 0; b = int(np.argmax(np.hypot(*(p - p[0]).T))); quedan = {a, b}; pila = [(a, b), (b, n)]
    while pila:
        i, j = pila.pop(); q = p[i + 1:j]; u, v = p[i], p[j % n]; w = v - u; L = max(1e-9, math.hypot(*w))
        if len(q) == 0: continue
        d = np.abs((q[:, 0] - u[0]) * w[1] - (q[:, 1] - u[1]) * w[0]) / L; k = int(d.argmax())
        if d[k] > tol: quedan.add(i + 1 + k); pila += [(i, i + 1 + k), (i + 1 + k, j)]
    return p[sorted(quedan)]


# ---------------------------------------------------------------- los emblemas, con bulto

class Lapiz:
    """recibe lo que las miniaturas pintan directamente con ImageDraw"""
    def __init__(s, m): s.m = m
    def _u(s, q): return [(a, -b) for a, b in zip(q[::2], q[1::2])]
    def rectangle(s, q, fill=None): (a, b), (c, d) = s._u(q); s.m.poli([(a, d), (c, d), (c, b), (a, b)], fill)
    def ellipse(s, q, fill=None): (a, b), (c, d) = s._u(q); s.m.elip((a + c) / 2, (b + d) / 2, abs(c - a) / 2, abs(b - d) / 2, fill)
    def polygon(s, q, fill=None): s.m.poli([(a, -b) for a, b in q], fill)
    def line(s, *a, **k): pass


class Graba(E.Pluma):
    """una Pluma que apunta las formas en vez de pintarlas. x a la derecha, y hacia arriba, en partes del emblema"""
    def __init__(s, formas, x=0., y=0., u=1., sem=0):
        super().__init__(None, x, -y, u, 1., sem); s.f = formas; s.yy = y; s.d = Lapiz(Graba.crudo(formas))

    @staticmethod
    def crudo(formas):
        class C: pass
        c = C(); c.poli = lambda pts, col: formas.append(['p', col, [tuple(q) for q in pts], 1]); c.elip = lambda x, y, a, b, col: formas.append(['e', col, (x, y, a, b), 1]); return c

    def en(s, x, y, k=1.): return Graba(s.f, s.x + x * s.u, s.yy + y * s.u, s.u * k, int(s.r.integers(1 << 30)))
    def m(s, pts): return [(s.x + a * s.u, s.yy + b * s.u) for a, b in pts]
    def linea(s, pts, col, g=1.):
        pts = s.m(pts)
        if s.f and s.f[-1][0] == 'l' and s.f[-1][2] == pts: s.f.pop()      # debajo iba su borde de tinta
        s.f.append(['l', col, pts, g * RAYA])
    def poli(s, pts, col, som=.38, lin=1., tin=None, inc=.22): s.f.append(['p', col, s.m(pts), 0])
    def elip(s, cx, cy, rx, ry, col, som=.34, lin=1., tin=None): s.f.append(['e', col, (*s.m([(cx, cy)])[0], rx * s.u, ry * s.u), 0])
    def bolas(s, bb, col, lin=1., som=True): s.f.append(['b', col, [(*s.m([(x, y)])[0], r * s.u) for x, y, r in bb]])


def corte(pts, y):
    """[x izquierda, x derecha] del poligono a esa altura, y cuantas veces lo cruza"""
    xs = []
    for (a, b), (c, d) in zip(pts, pts[1:] + pts[:1]):
        if (b > y) != (d > y): xs.append(a + (c - a) * (y - b) / (d - b))
    return (min(xs), max(xs), len(xs)) if xs else (0, 0, 0)


def bulto(formas):
    """a cada forma, su bulto: [clase, color, z o medio fondo, numeros en centesimas]
    0 macizo de fondo recto; 1 torneado (a cada altura, una elipse); 2 calcomania pegada delante y detras; 3 elipsoide; 4 bolas; 5 palo"""
    sal = []; frente = []      # frente: funciones (x, y) -> cuanto sobresale ahi lo que ya hay, o -1

    def hasta(x, y): return max([-1.] + [f(x, y) for f in frente])
    c = lambda v: int(round(v * 100))
    for f in formas:
        k, col = f[0], hexa(f[1])
        if k == 'l': sal.append([5, col, max(1, c(f[3] / 2)), *[c(v) for q in f[2] for v in q]]); continue
        if k == 'b':
            sal.append([4, col, 0, *[c(v) for q in f[2] for v in q]])
            frente += [lambda x, y, q=q: math.sqrt(max(0, q[2] ** 2 - (x - q[0]) ** 2 - (y - q[1]) ** 2)) or -1. for q in f[2]]; continue
        if k == 'e':
            x, y, a, b = f[2]; pts = [(x + a * math.cos(t), y + b * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
        else: pts = f[2]
        xs = [q[0] for q in pts]; ys = [q[1] for q in pts]; w, h = max(xs) - min(xs), max(ys) - min(ys); m = ((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2)
        z = [hasta(m[0] + (q[0] - m[0]) * .8, m[1] + (q[1] - m[1]) * .8) for q in pts] + [hasta(*m)]
        if min(z) > 0 or (f[3] and max(z) > 0):      # cae entera dentro de otra: se le pega
            if k == 'e': pts = pts[::2] if max(w, h) < .12 else pts
            sal.append([2, col, c(max(z) + .012), *[c(v) for q in pts for v in q]]); continue
        if k == 'e':
            d = min(a, max(b, .5 * a)); sal.append([3, col, c(d), c(x), c(y), c(a), c(b)])
            frente.append(lambda X, Y, x=x, y=y, a=a, b=b, d=d: d * math.sqrt(max(0, 1 - ((X - x) / a) ** 2 - ((Y - y) / b) ** 2)) or -1.); continue
        nv = sorted({round(v, 3) for v in ys}); medios = [(p + q) / 2 for p, q in zip(nv, nv[1:]) if q - p > .004]
        recto = medios and all(corte(pts, v)[2] == 2 for v in medios) and w < 3.2 * h and w > .05
        if recto:
            niv = []; tope = 7
            for i, v in enumerate(nv):
                e = min(.002, h * .01); a, b, _ = corte(pts, v + (e if i < len(nv) - 1 else -e)); niv.append((v, (a + b) / 2, (b - a) / 2))
                if 0 < i < len(nv) - 1:      # un escalon: el radio cambia de golpe a esa altura
                    a, b, _ = corte(pts, v - e)
                    if abs((b - a) / 2 - niv[-1][2]) > .02: niv.insert(-1, (v, (a + b) / 2, (b - a) / 2))
            while len(niv) > tope:      # quita el nivel que menos se nota
                q = min(range(1, len(niv) - 1), key=lambda i: abs(niv[i][2] - np.interp(niv[i][0], [niv[i - 1][0], niv[i + 1][0] + 1e-6], [niv[i - 1][2], niv[i + 1][2]]))); niv.pop(q)
            fondo = min(1., max(.45, 1.1 * h / w)); sal.append([1, col, c(fondo), *[c(v) for q in niv for v in q]])
            frente.append(lambda X, Y, p=list(pts), fondo=fondo: (lambda a, b, n: fondo * math.sqrt(max(0, ((b - a) / 2) ** 2 - (X - (a + b) / 2) ** 2)) or -1. if n else -1.)(*corte(p, Y)))
        else:
            d = max(.02, min(.30, .42 * min(w, h)), max(z) + .015 if max(z) > 0 else 0); sal.append([0, col, c(d), *[c(v) for q in pts for v in q]])
            def dentro(X, Y, p=list(pts), d=d):
                n = 0
                for (a, b), (e, g) in zip(p, p[1:] + p[:1]):
                    if (b > Y) != (g > Y) and a + (e - a) * (Y - b) / (g - b) > X: n += 1
                return d if n % 2 else -1.
            frente.append(dentro)
    return sal


def emblema(i):
    f = []; E.EMBLEMAS[i['dibujo']['emblema']](Graba(f, sem=i['semilla'])); return bulto(f)


# ---------------------------------------------------------------- lo que se escribe

Z = {z['id']: k for k, z in enumerate(D['zonas'])}
def de_zona(k): return Z.get(k, -1)
def anillos(i, huecos=False):
    r = []
    for a in P.costa(i, huecos):
        if P.area(a) < 0: a = a[::-1]
        r.append(plano(aligera(a, 1.0 if i.get('recto') else 1.5)))
    return r


def isla(i):
    d = i['dibujo']; e = i['enemigos']; q = dict(nombre=i['nombre'], zona=Z[i['zona']], pos=km(i['pos']), talla=i['tamano_m'], nivel=i['nivel'], segura=i['segura'], clave=i.get('clave', 0), bioma=i['bioma'], alto=i['alto'], playa=i['playa'],
             pisos=i['pisos'], contorno=anillos(i), vecinas=i['vecinas'], se_ve=i['emblema'], hay=i['motivo'], emblema=d['emblema'], mide=d['talla'], en=d['en'], semilla=i['semilla'],
             adornos=[[a[0], a[1], a[2]] + ([hexa(a[3])] if len(a) > 3 else []) for a in d['adornos']])
    if i.get('huecos'): q['huecos'] = anillos(i, True)
    if e['mando']: q['manda'] = [e['mando']['quien'], e['mando'].get('fruta') or '']      # lo ensena el mapa de ese mar (Progreso.MAPAS)
    return q


def zona(z):
    p = z['paleta']; return dict(id=z['id'], nombre=z['nombre'], rotulo=z['rotulo_peligro'], nivel=z['nivel'], centro=km(z['centro']), corriente=z['corriente'], agua=[hexa(c) for c in p['agua']], fuerza=p['fuerza'],
                                 **{k: hexa(p[k]) for k in ('veta', 'brillo', 'clara', 'arena', 'borde', 'tinta', 'cinta')}, poligono=plano(np.array(z['poligono']) * 1000))


g = lambda v: json.dumps(v, ensure_ascii=False, separators=(',', ':')).replace('true', 'true').replace('null', 'null')
L = ['class_name CartaDatos', '## El mundo para navegarlo: mares, pasos, islas e islotes. LO ESCRIBE mundo/al_juego.py a partir de mundo/mundo.json: no se toca a mano.',
     '## Metros del mundo, con x al este y z al sur. Los contornos van en metros de su isla, seguidos (x, z, x, z...). Los colores, 0xRRGGBB. Se lee con Carta y con IslasMar.', '',
     'const MUNDO := %s' % g(km([D['mundo']['ancho_km'], D['mundo']['alto_km']])), 'const BARCO := %.1f      ## metros por segundo' % D['mundo']['barco_m_s'], 'const AUMENTO := %.1f     ## en la carta, las islas se dibujan estas veces mayores' % D['mundo']['escala_islas'],
     'const SOMERA := %s     ## lo que no se navega' % g([hexa(c) for c in D['somera']['paleta']]), 'const ZONAS := [']
L += ['\t%s,' % g(zona(z)) for z in D['zonas']] + [']', 'const FRONTERAS := [']
L += ['\t%s,' % g(dict(id=f['id'], nombre=f['nombre'], entre=[de_zona(q) for q in f['entre']], que_es=f['que_es'], linea=plano(np.array(f.get('linea', [])).reshape(-1, 2) * 1000))) for f in D['fronteras']] + [']', 'const PASOS := [']
L += ['\t%s,' % g(dict(id=f['id'], nombre=f['nombre'], entre=[de_zona(q) for q in f['entre']], punto=km(f['abre'][0][:2] if 'pozas' in f else f['punto']), radio=int(f['radio'] * 1000), resumen=f['resumen'], que_es=f['que_es'], llaves=f['llaves'], piden=f['piden'])) for f in D['pasos']] + [']', '## de, a, y si es la ruta principal (1), un desvio (0) o el atajo (2)', 'const RUTAS := [']
L += ['\t' + ' '.join(g([r['de'], r['a'], {'principal': 1, 'atajo': 2}.get(r['tipo'], 0)]) + ',' for r in D['rutas']), ']', '## tierra, segundo tono, arena y cortado', 'const BIOMAS := {']
usa = {i['bioma'] for i in D['islas']}
L += ['\t' + ' '.join('"%s":%s,' % (k, g([hexa(c) for c in v])) for k, v in P.BIOMAS.items() if k in usa), '}', 'const ISLAS := {']
L += ['\t"%s": %s,' % (i['id'], g(isla(i))) for i in D['islas']] + ['}', 'const TIPOS := %s' % g(TIPOS), '## x, z, lo que mide y su tipo', 'const ISLOTES := [']
s = [v for q in D['islotes'] for v in (*km(q['pos']), q['m'], TIPOS.index(q['tipo']))]
L += ['\t' + g(s)[1:-1], ']', '## tipo, x, z', 'const DECORADO := %s' % g([[q['tipo'], *km(q['pos'])] for q in D['decorado']]), '## Cada forma: clase, color, bulto y centesimas (al_juego.py, bulto())', 'const EMBLEMAS := {']
hechos = {}
for i in D['islas']: hechos.setdefault(i['dibujo']['emblema'], emblema(i))
L += ['\t"%s":%s,' % (k, g(v)) for k, v in hechos.items()] + ['}', '']
open(SALE, 'w', encoding='utf-8').write('\n'.join(L))
print('%d KB, %d islas, %d islotes, %d emblemas con %d formas' % (os.path.getsize(SALE) // 1024, len(D['islas']), len(D['islotes']), len(hechos), sum(map(len, hechos.values()))))
print('puntos de contorno por isla: %.0f' % np.mean([sum(len(a) // 2 for a in anillos(i)) for i in D['islas']]))
