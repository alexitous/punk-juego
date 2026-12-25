"""Lo que se lee de un arranque de pruebas/arranca.sh: registro, lo que se pedia en la direccion, cuantos enemigos tocan y los errores que haya."""
import json, sys

log, pide, tocan, mal = sys.argv[1:]
e = [json.loads(l[7:]) for l in open(log, errors='replace') if l.startswith('ESTADO ')]
if not e:
    print(f'FALLO {pide or "(nada)"}: no arranca')
    sys.exit(1)
e = e[-1]
hay, isla = len(e['bots']), e['viaje']['isla']
quiere = next((p[5:] for p in pide.split('&') if p.startswith('isla=')), 'albada')
bien = hay == int(tocan) and not mal and isla == quiere
print(f'{"OK    " if bien else "FALLO "}{pide or "(nada)"}: en {isla}, {hay} enemigos de {tocan}{"; " + mal if mal else ""}')
sys.exit(not bien)
