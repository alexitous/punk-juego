extends "res://pruebas/base_prueba.gd"
## Matar a quien lanza, o a quien recibe, en plena habilidad, y dejar que vuelva con otra fruta como en una partida.
## Pasa por las 85 en varios momentos: buscando al azar en peleas largas hay casos que no salen nunca.
## Se corre con el depurador, que es quien ve las llamadas a algo borrado: FRUTA=<una> pruebas/caza.sh muerte
## De paso mira que los dos queden como nuevos: visibles, sueltos y a su ritmo

const CUANDO := [2, 10, 24, 45, 80, 140]   ## cuadros desde que la lanza
const DEDO := 34                           ## los que mantiene el boton pulsado
const VUELVE := 200                        ## lo que tarda en volver, y un poco mas

var a: Bot
var b: Bot


func _corre() -> void:
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	var j: Jugador = juego.jugador
	j.global_position = Vector3(0, 0, 60)
	a = juego._bot("panal", Vector3(0, 0, 2.5))
	b = juego._bot("geoda", Vector3(0, 0, -2.5))
	a.pelea = false
	b.pelea = false
	await _espera(20)
	var base := juego.get_children()
	var raros := []
	var casos := 0
	var salvados := 0
	for id: String in _frutas():
		for i in 5:
			for cuando: int in CUANDO:
				for muere: Bot in [a, b]:
					for n in juego.get_children():
						if n not in base and not n is Bot:
							n.queue_free()
					_pon(b, "geoda" if id != "geoda" else "panal", -2.5)
					_pon(a, id, 2.5)
					await _espera(3)
					a.presa = b
					a.camara.guinada = 0.0
					var t: Tecnica = a.repertorio.fruta[i]
					print("CASO %s/%s muere %s a los %d" % [id, t.id, "el que lanza" if muere == a else "el otro", cuando])
					a.repertorio.lanza(t, a)
					var muerto := false
					for k in maxi(cuando, DEDO) + VUELVE:
						if k == DEDO:
							t.suelta(a)
						if k >= cuando and not muerto and k < cuando + 60:
							muere.recibe(999.0, Vector3.BACK)
							muerto = not muere.en_pie()
						await _espera(1)
					casos += 1
					salvados += int(not muerto)
					for q: Bot in [a, b]:
						if q.en_pie() and ((q.tempo != 1.0 and not q.has_meta(PenduloTempo.META)) or (q == muere and muerto and (not q._modelo.visible or q.oculto or q.intocable))):
							raros.append("%s/%s a los %d: %s visible %s oculto %s intocable %s tempo %.2f" % [id, t.id, cuando, "el que lanza" if q == a else "el otro", q._modelo.visible, q.oculto, q.intocable, q.tempo])
	print("-- %d casos; en %d aguanto vivo (intocable o protegido)" % [casos, salvados])
	for r: String in raros.slice(0, 12):
		print("-- raro: ", r)
	_comprueba("%d muertes en plena habilidad y todos vuelven como nuevos (%d raros)" % [casos - salvados, raros.size()], raros.is_empty() and casos > 0)


func _pon(q: Bot, fruta: String, z: float) -> void:
	q._limpia()
	q.tempo = 1.0
	q.vida = q.vida_maxima
	q._caido_t = -1.0
	q._usa = null
	q._idea = null
	q.global_position = Vector3(0, 0, z)
	q.rumbo = PI if z > 0.0 else 0.0
	q.reset_physics_interpolation()
	q._estrena(fruta)
