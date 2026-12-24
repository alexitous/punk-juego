"""Comprueba mundo.json y dice OK o FALLO de cada cosa. Sale con error si algo falla.
uso: python comprueba_mundo.py            todas las comprobaciones
     python comprueba_mundo.py --tabla    la tabla de poder, calculada con los numeros del juego (Markdown)"""
import heapq, json, math, os, re, sys
sys.dont_write_bytecode = True
import numpy as np
from PIL import Image
import pinta_mundo as P

AQUI = P.AQUI; JUEGO = os.path.dirname(AQUI.rstrip('/')) + '/'
D = P.carga(); I = {i['id']: i for i in D['islas']}; Z = {z['id']: z for z in D['zonas']}; ORD = sorted(D['zonas'], key=lambda z: z['orden']); PO = D['poder']; B = PO['base']
fallos = []


def dice(bien, que, detalle=''):
    print('%-6s %s%s' % ('OK' if bien else 'FALLO', que, ('  · ' + str(detalle)) if detalle != '' else ''))
    if not bien: fallos.append(que)


# ---------------------------------------------------------------- escala de poder

def mult(n): return PO['por_nivel'] ** (n - 1)


def golpes(vida, m):
    """golpes del combo fisico (6, 8, 6, 14...) que hacen falta para quitar esa vida"""
    n = 0
    while vida > 1e-6: vida -= B['jugador_combo'][n % 4] * m; n += 1
    return n


def aguanta(jug, ene, dano): return math.ceil(100 * mult(jug) / (dano * mult(ene)) - 1e-9)


def quieto(jug, ene, n):
    """segundos que dura el jugador sin moverse ante n rasos: cadena de sable cada 3,7 s y disparo cada 2,85 s, mitad y mitad"""
    return 100 * mult(jug) / (n * mult(ene) * (sum(B['raso_sable']) / 3.73 + B['raso_fusil'] / 2.85) / 2)


def tabla():
    f = lambda v: '%d' % round(v); r = lambda a, b: f(a) if f(a) == f(b) else '%s – %s' % (f(a), f(b)); F = PO['golpe_por_fruta']; T = [['', *['%s (%d–%d)' % (z['nombre'], *z['nivel']) for z in ORD]]]
    par = [(z['nivel'], PO['zonas'][z['id']]) for z in ORD]; an = [1, ORD[0]['nivel'][1], ORD[1]['nivel'][1]]
    T.append(['Vida del raso'] + [r(B['raso_vida'] * mult(a), B['raso_vida'] * mult(b)) for (a, b), _ in par])
    T.append(['Disparo de fusil'] + [r(B['raso_fusil'] * mult(a), B['raso_fusil'] * mult(b)) for (a, b), _ in par])
    T.append(['Cadena de sable (3 tajos)'] + [r(sum(B['raso_sable']) * mult(a), sum(B['raso_sable']) * mult(b)) for (a, b), _ in par])
    T.append(['Enemigos a la vez'] + ['%d – %d' % tuple(q['a_la_vez']) for _, q in par])
    T.append(['Nivel de las frutas'] + ['%d – %d' % tuple(q['frutas']) for _, q in par])
    T.append(['Tipo de mando'] + [q['mando'] for _, q in par])
    vm = [('dueno', 'dueno'), ('dueno', 'capitan'), ('dueno', 'mariscal')]
    T.append(['Vida del mando con fruta'] + [r(B['rival_vida'] * PO['vida_mando'][x] * mult(a), B['rival_vida'] * PO['vida_mando'][y] * mult(b)) for ((a, b), _), (x, y) in zip(par, vm)])
    T.append(['Golpe normal y golpe fuerte del mando'] + ['%s y %s → %s y %s' % (f(F[str(q['frutas'][0])][0] * mult(a)), f(F[str(q['frutas'][0])][1] * mult(a)), f(F[str(q['frutas'][1])][0] * mult(b)), f(F[str(q['frutas'][1])][1] * mult(b))) for (a, b), q in par])
    T.append(['**A tu nivel**: golpes para tumbar a un raso / disparos que aguantas'] + ['%d / %d' % (golpes(B['raso_vida'], 1), aguanta(1, 1, B['raso_fusil']))] * 3)
    T.append(['**Con el jugador de hoy** (nivel 1)'] + ['%d – %d / %d – %d' % (golpes(B['raso_vida'] * mult(a), 1), golpes(B['raso_vida'] * mult(b), 1), aguanta(1, a, B['raso_fusil']), aguanta(1, b, B['raso_fusil'])) for (a, b), _ in par])
    T.append(['**Recién llegado** de la zona anterior'] + ['nivel %d: %d / %d' % (j, golpes(B['raso_vida'] * mult(a), mult(j)), aguanta(j, a, B['raso_fusil'])) for ((a, _), _), j in zip(par, an)])
    T.append(['Lo que duras quieto ante un grupo, recién llegado'] + ['%.1f s' % quieto(j, a, q['a_la_vez'][0]) for ((a, _), q), j in zip(par, an)])
    print('\n'.join('| ' + ' | '.join(q) + ' |' + ('\n|' + '---|' * len(q) if i == 0 else '') for i, q in enumerate(T)).replace('.', ',')); j, a = ORD[0]['nivel'][1], ORD[2]['nivel'][0]
    print('\nPor el atajo, con nivel %d contra nivel %d: hacen falta %d golpes para tumbar a un raso, se aguantan %d disparos y el golpe fuerte de una fruta 8 quita el %d %% de la vida. Quien entra antes de tiempo, pierde.' % (j, a, golpes(B['raso_vida'] * mult(a), mult(j)), aguanta(j, a, B['raso_fusil']), round(F['8'][1] * mult(a) / mult(j))))


# ---------------------------------------------------------------- geometria

def dist_poli(a, b):
    """distancia minima entre dos contornos, por puntos; 0 si uno mete un punto en el otro"""
    if any(P.dentro(p, b) for p in a[::3]) or any(P.dentro(p, a) for p in b[::3]): return 0.0
    return float(np.sqrt(((a[:, None] - b[None]) ** 2).sum(-1)).min())


def km_ruta(r): return max(0.0, float(np.hypot(*np.diff(P.linea_ruta(D, r, True), axis=0).T).sum()) - sum(sum(I[r[k]]['tamano_m']) / 4000 for k in ('de', 'a')))   # de orilla a orilla, con las islas a su tamaño real; nunca negativo, o `camino` no acabaria


def camino(desde, valen):
    d = {desde: 0.0}; c = [(0.0, desde)]
    while c:
        k, a = heapq.heappop(c)
        if k > d[a]: continue
        for r in D['rutas']:
            if r['tipo'] not in valen: continue
            for x, y in ((r['de'], r['a']), (r['a'], r['de'])):
                if x == a and k + KM[id(r)] < d.get(y, 1e9): d[y] = k + KM[id(r)]; heapq.heappush(c, (d[y], y))
    return d


def orden(v): o = np.argsort(np.argsort(v, kind='stable'), kind='stable').astype(float); v = np.asarray(v); return np.array([o[v == q].mean() for q in v])


if '--tabla' in sys.argv: tabla(); sys.exit()
KM = {id(r): km_ruta(r) for r in D['rutas']}; COSTA = {i['id']: [q for q in P.en_mundo(i, P.costa(i), D)] for i in D['islas']}

# datos
n = len(I); por = {z['id']: sum(i['zona'] == z['id'] for i in D['islas']) for z in ORD}
dice(n == len(D['islas']) and all(re.fullmatch(r'[a-z0-9_]+', i) for i in I), 'Ids únicos y sin caracteres raros', '%d islas' % n)
no = [i['nombre'].lower() for i in D['islas']] + [z['nombre'].lower() for z in ORD] + [p['nombre'].lower() for p in D['pasos'] if not p.get('mudo')] + [f['nombre'].lower() for f in D['fronteras']]; dice(len(set(no)) == len(no), 'Nombres únicos (islas, mares, pasos y fronteras)', '%d nombres' % len(no))
dice(45 <= n <= 60 and min(por.values()) >= 12, 'Entre 45 y 60 islas con nombre, repartidas', ', '.join('%s %d' % (Z[k]['nombre'], v) for k, v in por.items()) + ', y %d islotes sin nombre' % len(D['islotes']))
CAMPOS = ('id', 'nombre', 'zona', 'pos', 'tamano_m', 'nivel', 'estado', 'bioma', 'paisaje', 'emblema', 'lugares', 'enemigos', 'motivo', 'vecinas', 'semilla', 'contorno', 'dibujo', 'prioridad'); mal = [(i['id'], c) for i in D['islas'] for c in CAMPOS if c not in i or (i[c] in ('', [], None) and c != 'prioridad')]
mal += [(i['id'], 'lugares') for i in D['islas'] if not (2 <= len(i['lugares']) <= (5 if i['estado'] == 'hecha' else 3)) or len(set(i['lugares'])) != len(i['lugares'])] + [(i['id'], 'bioma') for i in D['islas'] if i['bioma'] not in P.BIOMAS] + [(i['id'], 'emblema') for i in D['islas'] if i['dibujo']['emblema'] not in P.E.EMBLEMAS]; dice(not mal, 'Todos los campos rellenos, con dos o tres lugares por isla', mal or '')
em = [i['emblema'] for i in D['islas']] + [i['motivo'] for i in D['islas']]; dice(len(set(em)) == len(em) and len({i['dibujo']['emblema'] for i in D['islas']}) == n, 'Emblema, dibujo y motivo distintos en cada isla')
dice([i['id'] for i in D['islas'] if i['estado'] == 'hecha'] == ['albada'] and all(i['estado'] in ('hecha', 'pendiente') for i in D['islas']) and all(isinstance(i['prioridad'], int) and (i['prioridad'] == 0) == (i['estado'] == 'hecha') for i in D['islas']), 'Solo la isla de partida está hecha; las demás, con su prioridad', 'primeras: ' + ', '.join(i['nombre'] for i in D['islas'] if i['prioridad'] == 1))

# sitio
mal = []
for i in D['islas']:
    z = Z[i['zona']]; pz = P.pozas(D, z)
    for c in COSTA[i['id']]:
        if not all(P.dentro(p, z['poligono']) for p in c[::2]) and not any(all(math.dist(p, q[:2]) < q[2] for p in c[::2]) for q in pz): mal.append(i['id'])
dice(not mal, 'Cada isla entera dentro de su mar (o de su poza)', sorted(set(mal)) or '')
mal = []; cerca = (9, '')
L = list(D['islas'])
for a in range(len(L)):
    for b in range(a + 1, len(L)):
        if math.dist(L[a]['pos'], L[b]['pos']) > 2.6: continue
        d = min(dist_poli(p, q) for p in COSTA[L[a]['id']] for q in COSTA[L[b]['id']]); cerca = min(cerca, (d, '%s y %s' % (L[a]['nombre'], L[b]['nombre'])))
        if d < .10: mal.append((L[a]['id'], L[b]['id'], round(d, 2)))
dice(not mal, 'Ninguna isla pisa a otra, ni dibujadas %g veces mayores' % D['mundo']['escala_islas'], mal or 'las más juntas: %s, a %.2f km' % (cerca[1], cerca[0]))
f = D['mundo']['escala_islas'] / 1000; mal = [k for k, s in enumerate(D['islotes']) for i in D['islas'] if math.dist(s['pos'], i['pos']) < 1.6 and any(P.dentro(s['pos'], c) or np.hypot(*(c - s['pos']).T).min() < s['m'] * f / 2 for c in COSTA[i['id']])]; dice(not mal, 'Los islotes no pisan ninguna isla', mal or '')
mal = [(a['id'], b['id']) for a in ORD for b in ORD if a is not b and any(P.dentro(np.array(p) + (np.array(a['centro']) - p) * .004, b['poligono']) for p in a['poligono'])]; dice(not mal, 'Los tres mares no se montan unos sobre otros', mal or '')
w, h = D['mundo']['ancho_km'], D['mundo']['alto_km']; tie = sum(abs(P.area(c)) for q in COSTA.values() for c in q); mar = [abs(P.area(np.array(z['poligono']))) for z in ORD]; dice(tie / (w * h) < .2 and min(mar) > .13 * w * h, 'El mar manda en el mapa', 'agua %.0f %%; ' % (100 - 100 * tie / (w * h)) + ', '.join('%s %.0f km2' % (z['nombre'], a) for z, a in zip(ORD, mar)))
al = I['albada']; ar = sorted((i['tamano_m'][0] * i['tamano_m'][1] for i in D['islas'] if i['zona'] == al['zona']), reverse=True); pu = ar.index(al['tamano_m'][0] * al['tamano_m'][1]) + 1; dice(al['tamano_m'] == [210, 265] and pu <= len(ar) / 2, 'La isla de partida mide 210 x 265 m y es de las medianas o grandes de su mar', 'la %d.ª de %d' % (pu, len(ar)))

# niveles
ra = [z['nivel'] for z in ORD]; dice(all(a[1] < b[0] for a, b in zip(ra, ra[1:])) and all(a[0] < a[1] for a in ra), 'Tramos de nivel de los mares sin solaparse', ' | '.join('%d–%d' % tuple(q) for q in ra))
mal = [i['id'] for i in D['islas'] if not (Z[i['zona']]['nivel'][0] <= i['nivel'][0] < i['nivel'][1] <= Z[i['zona']]['nivel'][1])]; dice(not mal, 'Cada isla, dentro del tramo de su mar', mal or '')
dice(all(min(i['nivel'][0] for i in D['islas'] if i['zona'] == z['id']) == z['nivel'][0] and max(i['nivel'][1] for i in D['islas'] if i['zona'] == z['id']) == z['nivel'][1] for z in ORD), 'Cada mar usa su tramo entero')
sal = [round(PO['por_nivel'] ** (b[0] - a[1]), 2) for a, b in zip(ra, ra[1:])]; dice(sal[1] > 1.5 and sal[1] > 1.4 * sal[0], 'El salto a la tercera zona es mucho mayor que a la segunda', 'vida y daño enemigos por %.2f y por %.2f de golpe' % tuple(sal))
ru = D['ruta_principal']; mal = [(a, b) for a, b in zip(ru, ru[1:]) if I[b]['nivel'][0] < I[a]['nivel'][0] or I[b]['nivel'][1] < I[a]['nivel'][1]]; dice(not mal, 'El nivel no baja en toda la ruta principal', mal or '%d islas, de %s a %s' % (len(ru), I[ru[0]]['nombre'], I[ru[-1]]['nombre']))
une = {frozenset((r['de'], r['a'])): r['tipo'] for r in D['rutas']}; mal = [(a, b) for a, b in zip(ru, ru[1:]) if une.get(frozenset((a, b))) not in ('principal', 'paso')]; dice(not mal and {i['zona'] for i in map(I.get, ru)} == set(Z), 'La ruta principal va de isla en isla sin saltos y pasa por los tres mares', mal or '')
for z in ORD:
    d = camino(z['entrada'], ('principal', 'desvio')); q = [(d[i['id']], sum(i['nivel']) / 2) for i in D['islas'] if i['zona'] == z['id'] and i['id'] in d]; a, b = [orden([v[k] for v in q]) for k in (0, 1)]; c = float(np.corrcoef(a, b)[0, 1]); dice(c > .8, 'En %s el nivel sube al alejarse de la entrada' % z['nombre'], 'correlación de orden %.2f' % c)

# rutas
d = camino('albada', ('principal', 'desvio', 'paso')); mal = [i for i in I if i not in d and i not in ('tropezon', 'cuenco_negro')]; todo = camino('albada', ('principal', 'desvio', 'paso', 'atajo')); dice(not mal and len(todo) == n, 'Todas las islas se alcanzan por las rutas', mal or 'sin el atajo, todas menos las dos de Los Rebotes')
mal = [(r['de'], r['a']) for r in D['rutas'] if r['de'] not in I or r['a'] not in I]; ve = {i: set() for i in I}; [(ve[r['de']].add(r['a']), ve[r['a']].add(r['de'])) for r in D['rutas']]; mal += [i for i in I if set(I[i]['vecinas']) != ve[i]]; dice(not mal, 'Las vecinas de cada isla coinciden con las rutas, en los dos sentidos', mal or '%d tramos' % len(D['rutas']))
mal = [(r['de'], r['a'], r['tipo']) for r in D['rutas'] if (I[r['de']]['zona'] != I[r['a']]['zona']) != (r['tipo'] == 'paso') and r['tipo'] != 'atajo']; dice(not mal, 'De un mar a otro solo se va por un paso o por el atajo', mal or '')
mal = []
for r in D['rutas']:
    q = P.linea_ruta(D, r)
    for i in D['islas']:
        if i['id'] in (r['de'], r['a']): continue
        if any(P.dentro(p, c) for c in COSTA[i['id']] for p in q[::2]): mal.append((r['de'], r['a'], 'cruza ' + i['id']))
dice(not mal, 'Ninguna ruta atraviesa otra isla', mal or '')
for a, b in zip(ORD, ORD[1:]): q = [p['nombre'] for p in D['pasos'] if set(p['entre']) == {a['id'], b['id']}]; dice(bool(q), 'Hay paso entre %s y %s' % (a['nombre'], b['nombre']), ', '.join(q))
mal = [(p['id'], k) for p in D['pasos'] for k in p['llaves'] if k not in I or Z[I[k]['zona']]['orden'] > min(2, max(Z[q]['orden'] for q in p['entre']))]; mal += [f_['id'] for f_ in D['fronteras'] if not f_['pasos'] or any(p not in [q['id'] for q in D['pasos']] for p in f_['pasos'])]; dice(not mal, 'Lo que abre cada paso se consigue antes de cruzarlo', mal or '')
for z in ORD: q = [i for i in D['islas'] if i['zona'] == z['id'] and i['segura']]; dice(bool(q) and all(i['enemigos']['a_la_vez'] == 0 for i in q) and I[z['base']] in q and (z['base'] == z['entrada'] or z['base'] in ve[z['entrada']]), 'Base segura en %s, junto a la entrada' % z['nombre'], ', '.join(i['nombre'] for i in q))

# enemigos
mal = [i['id'] for i in D['islas'] if not i['segura'] and not (PO['zonas'][i['zona']]['a_la_vez'][0] <= i['enemigos']['a_la_vez'] <= PO['zonas'][i['zona']]['a_la_vez'][1])]; mal += [z for z, q in PO['zonas'].items() if q['a_la_vez'][1] > B['tope_a_la_vez']]; mal += [i['id'] for i in D['islas'] for t in i['enemigos']['tropa'] + ([i['enemigos']['mando']['tipo']] if i['enemigos']['mando'] else []) if t not in PO['tipos']]; dice(not mal, 'Enemigos a la vez dentro de lo de su mar y del tope del juego', mal or 'nunca más de %d' % B['tope_a_la_vez'])
due = [(i['enemigos']['mando']['fruta'], i) for i in D['islas'] if i['enemigos']['mando'] and i['enemigos']['mando']['tipo'] == 'dueno']; fr = PO['frutas_nivel']; mal = [q for q, i in due if not (PO['zonas'][i['zona']]['frutas'][0] <= fr[q] <= PO['zonas'][i['zona']]['frutas'][1])]; dice(sorted(q for q, _ in due) == sorted(fr) and not mal, 'Las 17 frutas tienen dueño, una vez cada una y en el mar de su nivel', mal or '')

# los numeros salen del juego
def lee(ruta, patron):
    t = open(JUEGO + 'guiones/' + ruta, encoding='utf-8').read(); return [float(q) for q in re.findall(patron, t)]
try:
    ob = {'vida del jugador': (lee('combate/luchador.gd', r'var vida_maxima := ([\d.]+)'), [B['jugador_vida']]), 'combo': (lee('combate/combo.gd', r'\["golpe\d", [\d.]+, [\d.]+, ([\d.]+), [\d.]+\]'), B['jugador_combo']), 'vida del raso': (lee('marines/marine.gd', r'const RASO := ([\d.]+)'), [B['raso_vida']]), 'sable': (lee('marines/tecnica_sable.gd', r'"dano": ([\d.]+)'), B['raso_sable']), 'fusil': (lee('marines/tecnica_fusil.gd', r'const DANO := ([\d.]+)'), [B['raso_fusil']]), 'culatazo': (lee('marines/tecnica_culatazo.gd', r'const DANO := ([\d.]+)'), [B['raso_culatazo']]), 'carga': (lee('marines/tecnica_carga.gd', r'const DANO := ([\d.]+)'), [B['raso_carga']]), 'rival': (lee('bots/bot.gd', r'const VIDA := ([\d.]+)'), [B['rival_vida']]), 'tope': (lee('principal.gd', r'_pedido\("marines"\)\), 0, (\d+)\)'), [B['tope_a_la_vez']])}
    t = open(JUEGO + 'guiones/frutas/frutas.gd', encoding='utf-8').read(); ni = {k: int(v) for k, v in re.findall(r'"(\w+)": (\d+)', re.search(r'const _PODER := \{(.*?)\}', t).group(1))}
    for k in fr:
        r = '%sguiones/frutas/%s/fruta_%s.gd' % (JUEGO, k, k); q = re.search(r'const PODER := (\d+)', open(r, encoding='utf-8').read())
        if q: ni[k] = int(q.group(1))
    mal = [k for k, (a, b) in ob.items() if a != [float(q) for q in b]] + [k for k in fr if ni.get(k) != fr[k]]; dice(not mal, 'La escala parte de los números que hay hoy en el código del juego', mal or 'jugador %d, raso %d, fusil %d, 17 frutas' % (B['jugador_vida'], B['raso_vida'], B['raso_fusil']))
except OSError as e: dice(False, 'La escala parte de los números que hay hoy en el código del juego', e)

# rotulos e imagenes
P.FRUTAS.update(PO['frutas_nombre']); V = P.vistas(D)
for nom, v in list(V.items()):
    for w_ in [v] + ([v.tira] if v.tira else []):
        F, R = P.rotulos(w_, D); caj = [(r['texto'], r['caja']) for r in R if r['caja']] + [(c['que'], c['caja']) for c in F]; sin = [r['texto'] for r in R if not r['caja']]; pis = [(a, b) for k, (a, p) in enumerate(caj) for b, q in caj[k + 1:] if p[0] < q[2] and q[0] < p[2] and p[1] < q[3] and q[1] < p[3]]; fu = [a for a, c in caj if c[0] < 0 or c[1] < 0 or c[2] > w_.W or c[3] > w_.H]
        fal = [i['nombre'] for i in D['islas'] if i['zona'] == w_.zona and i['id'] not in {r['id'] for r in R}] if nom != 'mapa_movil' and w_ is v else []
        fal += ['%s, más cerca de otra isla' % r['texto'] for r in R if r['caja'] and r['que'] == 'isla' and r['ajena'] < r['suya']]
        if v.tira and w_ is v: R2 = P.rotulos(v.tira, D)[1]; fal = [q for q in fal if q not in {r['texto'] for r in R2}]
        dice(not (sin or pis or fu or fal), 'Rótulos de %s: ninguno pisa a otro ni se sale, y cada uno junto a su isla' % w_.nombre, (sin, pis, fu, fal) if sin or pis or fu or fal else '%d nombres; letra de %.0f px' % (len(R), w_.letra))
for nom, (an, tope) in {'mapa_mundo': (4096, 8), 'zona_1': (2400, 8), 'zona_2': (2400, 8), 'zona_3': (2400, 8), 'mapa_movil': (1600, 8)}.items():
    r = AQUI + nom + '.png'
    if not os.path.exists(r): dice(False, 'Está pintado ' + nom); continue
    im = Image.open(r); mb = os.path.getsize(r) / 1e6; dice(im.size[0] == an and mb < tope and im.info.get('mundo') == P.huella(D), '%s.png al día y con su tamaño' % nom, '%d x %d, %.1f MB' % (*im.size, mb))
dice(os.path.exists(AQUI + '.gdignore') and os.path.getsize(AQUI + '.gdignore') == 0, 'mundo/.gdignore vacío: Godot no importa ni exporta la carpeta')

try:
    t = open(JUEGO + 'docs/MUNDO.md', encoding='utf-8').read(); mal = [i['nombre'] for i in D['islas'] if '| **%s**' % i['nombre'] not in t or '| %d–%d | %d x %d |' % (*i['nivel'], *i['tamano_m']) not in t] + [q['nombre'] for q in ORD + D['pasos'] + D['fronteras'] if q['nombre'] not in t]; dice(not mal, 'docs/MUNDO.md cuenta las mismas islas, niveles y medidas que el JSON', mal or '')
except OSError as e: dice(False, 'docs/MUNDO.md cuenta las mismas islas, niveles y medidas que el JSON', e)

km = sorted(KM[id(r)] for r in D['rutas']); v = D['mundo']['barco_m_s']; print('\nTramos: de %.1f a %.1f km; con un barco de %d m/s, de %.0f a %.0f s, y %.0f s el normal. Ruta principal: %.0f km, %.0f min de mar.' % (km[0], km[-1], v, km[0] * 1000 / v, km[-1] * 1000 / v, km[len(km) // 2] * 1000 / v, *(lambda q: (q, q * 1000 / v / 60))(sum(KM[id(r)] for r in D['rutas'] if r['tipo'] == 'principal' or frozenset((r['de'], r['a'])) in {frozenset(p) for p in zip(ru, ru[1:])}))))
print('\nRESULTADO: %s' % ('TODO OK' if not fallos else '%d FALLOS: %s' % (len(fallos), '; '.join(fallos)))); sys.exit(bool(fallos))
