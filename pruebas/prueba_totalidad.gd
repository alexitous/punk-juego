extends "res://pruebas/base_eclipse.gd"
## Totalidad: 0,8 s tapando el sol (encaja mejor), 8 s de noche (mas rapido y x1,5 de dano) y un destello final de 54 en 10 m.
## Lo importante: la noche se quita siempre, tambien si cambia de fruta, si cae o si se borra de golpe.


func _filos() -> int:
	return get_tree().root.find_children("FiloEclipse*", "MeshInstance3D", true, false).size()


func _tapadas() -> int:
	return juego.find_children("*", "GeometryInstance3D", true, false).filter(func(g: GeometryInstance3D) -> bool: return g.material_overlay != null).size()


func _de_noche() -> bool:
	return EclipseNoche.hay(juego) != null


func _corre() -> void:
	await _prepara()
	var l := _quietos([Vector3(-1.6, 0, -4.5), Vector3(2.8, 0, -7.0), Vector3(-6.0, 0, -9.5), Vector3(0.6, 0, -13.0)])
	for e in l:
		e.vida_maxima = 200.0
		e.vida = 200.0
		e.aplomo = 0.0
	await _espera(40)
	var t: TecnicaTotalidad = j.repertorio.fruta[4]
	var f: TecnicaFulgor = j.repertorio.fruta[0]
	_toca(1, b.centro(4), true)
	await _espera(20)
	await _foto("01_sol")
	_toca(1, b.centro(4), false)
	_comprueba("durante el anuncio no se lanza otra ni es de noche", j.repertorio.en_marcha() == t and not _de_noche())
	var antes := j.vida
	j.recibe(20.0, Vector3.BACK, 0.0)
	_comprueba("mientras tapa el sol encaja mejor (de 20 le llegan %.1f)" % (antes - j.vida), absf(antes - j.vida - 20.0 * EclipseTotal.CUBRE) < 0.05)
	await _espera(18)
	await _foto("02_se_tapa")
	var k := 0
	while not _de_noche() and k < 60:
		await _espera(1)
		k += 1
	await _espera(2)
	await _foto("03_cae_la_noche")
	await _espera(10)
	await _foto("04_cae_la_noche")
	await _espera(10)
	await _foto("05_cae_la_noche")
	await _espera(26)
	await _foto("06_noche")
	_comprueba("es de noche: se oscurece el escenario (%d mallas) y llevan filo los %d luchadores (%d)" % [_tapadas(), get_tree().get_nodes_in_group(Luchador.GRUPO).size(), _filos()], _de_noche() and _tapadas() >= 1 and _filos() == get_tree().get_nodes_in_group(Luchador.GRUPO).size() and not t.activa)
	_comprueba("y ya de noche encaja como siempre (%.2f)" % j.encaja, j.encaja == 1.0)
	# mas dano
	j.seleccion.elegido = l[0]
	await _toque(0)
	await _espera(6)
	await _foto("07_fulgor_de_noche")
	await _espera(16)
	_comprueba("Fulgor hace 18 en vez de 12 (%s)" % [_perdido(l)], l[0].vida == 182.0)
	_sana(l)
	j.seleccion.elegido = null
	# mas rapido
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -150), 5)
	var tope := 0.0
	for q in 80:
		await _espera(1)
		tope = maxf(tope, Vector2(j.velocity.x, j.velocity.z).length())
		if q == 40:
			await _foto("08_corre")
	_toca(0, joy + Vector2(0, -150), false)
	_comprueba("corre mas (%.1f m/s en vez de 6,6)" % tope, tope > 8.2 and tope < 9.0)
	await _espera(10)
	# uno que llega de noche tambien se ve
	var nuevo := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + Vector3(4.0, 0, 3.0), true)
	await _espera(20)
	_comprueba("a quien llega de noche tambien se le ve", _filos() == get_tree().get_nodes_in_group(Luchador.GRUPO).size())
	nuevo.despierto = false
	_lejos(nuevo)
	# el final: sitios fijos alrededor
	var p := j.global_position
	juego.camara.guinada = 0.0
	_pon(l[0], p + Vector3(-2.0, 0, -4.0))
	_pon(l[1], p + Vector3(-4.5, 0, 8.0))
	_pon(l[2], p + Vector3(-7.5, 0, -8.6))
	_pon(l[3], p + Vector3(2.5, 0, -4.5))
	var m := Domo.new()
	m.duenno = l[3]
	juego.add_child(m)
	k = 0
	while t.total.fase == EclipseTotal.Fase.REINA and k < 600:
		await _espera(1)
		k += 1
	await _espera(30)
	await _foto("09_avisa")
	_comprueba("dura 8 s (%.2f con el aviso)" % (EclipseTotal.DURA), _de_noche() and j.has_meta(EclipseComun.EN_TOTALIDAD))
	while is_instance_valid(t.total) and t.total.fase == EclipseTotal.Fase.AVISA:
		await _espera(1)
	await _espera(3)
	await _foto("10_diamante")
	await _espera(6)
	await _foto("11_diamante")
	await _espera(8)
	await _foto("12_amanece")
	await _espera(30)
	print("PERDIDO ", _perdido(l))
	_comprueba("54 en 10 m, nada mas lejos ni dentro de un domo: %s" % [_perdido(l)], _perdido(l) == [54.0, 54.0, 0.0, 0.0] and m.paradas >= 1)
	_comprueba("se hace de dia y no queda nada puesto (%d filos)" % _filos(), not _de_noche() and _filos() + _tapadas() == 0 and not j.has_meta(EclipseComun.EN_TOTALIDAD) and j.freno() == 1.0 and _libre())
	await _foto("13_de_dia")
	_comprueba("recarga 25 s (%.1f)" % t.recarga, t.recarga > 12.0 and not t.puede())
	m.deshace()
	_sana(l)
	await _espera(30)
	j.seleccion.elegido = l[0]
	await _toque(0)
	await _espera(24)
	_comprueba("y Fulgor vuelve a hacer 12 (%s)" % [_perdido(l)], l[0].vida == 188.0)
	j.seleccion.elegido = null
	await _espera(60)
	# otro toque adelanta el final, pero no un toque doble
	t.recarga = 0.0
	_sana(l)
	await _toque(4)
	await _espera(70)
	await _toque(4)
	await _espera(10)
	_comprueba("un toque doble no la corta", t.total.reina())
	await _espera(80)
	await _toque(4)
	await _espera(60)
	_comprueba("otro toque en plena noche adelanta el final (%s)" % [_perdido(l)], l[0].vida == 146.0)
	await _espera(60)
	_comprueba("y amanece", not _de_noche() and _filos() + _tapadas() == 0)
	# cambio de fruta en plena noche
	t.recarga = 0.0
	_sana(l)
	await _toque(4)
	await _espera(120)
	var habia := _de_noche()
	t = null
	f = null
	_comprueba("se cambia de fruta en plena noche", habia and j.come("panal"))
	await _espera(50)
	_comprueba("y amanece sin golpe ni nada puesto (%d filos, %s)" % [_filos(), _perdido(l)], not _de_noche() and _filos() + _tapadas() == 0 and not j.has_meta(EclipseComun.EN_TOTALIDAD) and _perdido(l) == [0.0, 0.0, 0.0, 0.0] and j.freno() == 1.0 and _libre())
	# un bot que cae a mitad, y otro que se borra
	for caso in ["cae", "se borra"]:
		var bot: Bot = juego._bot("eclipse", j.global_position + Vector3(2, 0, -5))
		bot.pelea = false
		await _espera(30)
		bot.repertorio.lanza(bot.repertorio.fruta[4], bot)
		await _espera(130)
		await _foto("14_bot_%s" % caso.replace(" ", "_"))
		habia = _de_noche() and bot.has_meta(EclipseComun.EN_TOTALIDAD)
		if caso == "cae":
			bot.recibe(500.0, Vector3.BACK, 2.0)
		else:
			juego.bots.erase(bot)
			bot.queue_free()
		await _espera(50)
		_comprueba("si el bot %s, amanece (%d filos)" % [caso, _filos()], habia and not _de_noche() and _filos() + _tapadas() == 0)
		if caso == "cae":
			juego.bots.erase(bot)
			bot.queue_free()
			await _espera(5)
	# uno que cae mientras tapa el sol
	var otro: Bot = juego._bot("eclipse", j.global_position + Vector3(2, 0, -5))
	otro.pelea = false
	await _espera(30)
	otro.repertorio.lanza(otro.repertorio.fruta[4], otro)
	await _espera(15)
	var tapando := otro.encaja < 0.5
	otro.recibe(2000.0, Vector3.BACK, 0.0)
	await _espera(50)
	_comprueba("si cae mientras tapa el sol, ni anochece ni se queda protegido (%.2f)" % otro.encaja, tapando and otro.encaja == 1.0 and not _de_noche())
	juego.bots.erase(otro)
	otro.queue_free()
	await _espera(5)
	await _come("eclipse")
	# dos a la vez
	var par: Bot = juego._bot("eclipse", j.global_position + Vector3(2, 0, -5))
	par.pelea = false
	par.vida_maxima = 500.0
	par.vida = 500.0
	j.vida = j.vida_maxima
	await _espera(30)
	await _toque(4)
	await _espera(120)
	par.repertorio.lanza(par.repertorio.fruta[4], par)
	await _espera(100)
	var noches := juego.get_children().filter(func(n: Node) -> bool: return n is EclipseNoche).size()
	var los_dos := j.has_meta(EclipseComun.EN_TOTALIDAD) and par.has_meta(EclipseComun.EN_TOTALIDAD)
	await _toque(4)
	await _espera(100)
	var sigue_de_noche := _de_noche() and not j.has_meta(EclipseComun.EN_TOTALIDAD) and par.has_meta(EclipseComun.EN_TOTALIDAD)
	(par.repertorio.fruta[4] as TecnicaTotalidad).total.remata()
	await _espera(110)
	_comprueba("con dos a la vez hay una sola noche (%d) y dura hasta que acaba el ultimo" % noches, noches == 1 and los_dos and sigue_de_noche and not _de_noche() and _filos() + _tapadas() == 0)
	juego.bots.erase(par)
	par.queue_free()
	j.repertorio.fruta[4].recarga = 0.0
	j.vida = j.vida_maxima
	await _espera(5)
	# aunque borren los nodos a la fuerza
	await _toque(4)
	await _espera(100)
	habia = _de_noche()
	for n in juego.get_children():
		if n is EclipseTotal or n is EclipseNoche:
			n.queue_free()
	await _espera(10)
	_comprueba("si borran sus nodos tampoco deja nada", habia and not _de_noche() and _filos() + _tapadas() == 0 and not j.has_meta(EclipseComun.EN_TOTALIDAD))
	await _espera(200)
	_comprueba("no queda ningun nodo %s" % [_restos()], _restos().is_empty() and _libre())
