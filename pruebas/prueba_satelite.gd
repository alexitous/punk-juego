extends "res://pruebas/orbita_comun.gd"
## Satelite: tres lunas alrededor; cada toque manda una en curva, hiere 9 y vuelve en 1,4 s; las otras rozan con 4. Se van al cambiar de fruta.


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _prepara()
	var t: Tecnica = j.repertorio.actuales()[0]
	_comprueba("el satelite esta abierto", t.lista and t.id == "satelite")
	var l := _lunas()
	_comprueba("al comer la fruta salen tres lunas, colgadas de el", l != null and l.todas.size() == 3 and l.todas.all(func(u: LunasOrbita.Una) -> bool: return u.crece >= 1.0))
	var radios := l.todas.map(func(u: LunasOrbita.Una) -> float: return u.sitio.distance_to(l._centro()))
	_comprueba("a la distancia de su orbita (%s)" % [radios.map(func(r: float) -> float: return snappedf(r, 0.01))], radios.all(func(r: float) -> bool: return absf(r - LunasOrbita.ORBITA) < 0.02))
	_camara(0.0, 0.24)
	await _espera(4)
	await _foto("1_orbitan")
	# lanzar una contra uno que esta a 6 m
	var e := _saco(Vector3(0.6, 0, -6))
	var otro := _saco(Vector3(5.0, 0, -9))
	await _espera(10)
	await _pulsa(0)
	var lado := 0.0
	var fuera := 0
	var dado := -1
	var lejos := 0.0
	var vuelve := -1
	for k in 110:
		await _espera(1)
		var idas := l.todas.filter(func(u: LunasOrbita.Una) -> bool: return u.hace in [LunasOrbita.VA, LunasOrbita.VIENE])
		fuera = maxi(fuera, idas.size())
		if not idas.is_empty():
			var p: Vector3 = idas[0].sitio
			var recta := Geometry3D.get_closest_point_to_segment(p, j.pecho(), e.pecho())
			if dado < 0:
				lado = maxf(lado, Vector2(p.x - recta.x, p.z - recta.z).length())
			lejos = maxf(lejos, PiezasOrbita.llano(p - j.global_position).length())
		elif fuera > 0 and vuelve < 0:
			vuelve = k
		if dado < 0 and e.vida < e.vida_maxima:
			dado = k
			await _foto("3_da")
		if k == 8:
			await _foto("2_sale")
		if k == 34:
			await _foto("4_vuelve")
	_comprueba("hace 9 de dano (%.0f) y solo a uno (%.0f)" % [80.0 - e.vida, 80.0 - otro.vida], is_equal_approx(80.0 - e.vida, 9.0) and otro.vida == 80.0)
	_comprueba("no va recta: se aparta %.2f m de la linea al ir" % lado, lado > 1.0)
	_comprueba("vuelve a su sitio en %.2f s" % (vuelve / 60.0), vuelve > 70 and vuelve < 100)
	_comprueba("y a los demas se los puede volver a lanzar", l.todas.all(func(u: LunasOrbita.Una) -> bool: return u.hace == LunasOrbita.GIRANDO) and _libre())
	# cinco toques seguidos: salen las tres y los demas esperan a que vuelva alguna
	e.vida = 80.0
	e.global_position = Vector3(0.6, 0, -6)
	fuera = 0
	for k in 5:
		await _pulsa(0, 2)
		await _espera(11)
		fuera = maxi(fuera, l.todas.filter(func(u: LunasOrbita.Una) -> bool: return u.hace != LunasOrbita.GIRANDO).size())
		if k == 2:
			await _foto("5_las_tres")
	await _espera(140)
	_comprueba("cinco toques: salen las tres (%d) y el que sobra espera (dano %.0f)" % [fuera, 80.0 - e.vida], fuera == 3 and is_equal_approx(80.0 - e.vida, 36.0))
	# las que dan vueltas rozan a quien se arrima; no mas de una vez cada 0,9 s
	e.vida = 80.0
	otro.global_position = Vector3(40, 0, 0)
	e.global_position = j.global_position + Vector3(0.1, 0, -1.3)
	e.empuje = Vector3.ZERO
	await _espera(30)
	await _foto("6_roce")
	await _espera(20)
	_comprueba("rozan con 4 (%.0f)" % (80.0 - e.vida), is_equal_approx(80.0 - e.vida, 4.0))
	# andando van con el
	e.global_position = Vector3(40, 0, 5)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -110), 4)
	await _espera(60)
	await _foto("7_andando")
	_comprueba("andando van con el (%.1f m/s)" % j.rapidez, j.rapidez > 3.0 and l.todas.all(func(u: LunasOrbita.Una) -> bool: return u.sitio.distance_to(l._centro()) < LunasOrbita.ORBITA + 0.15))
	_toca(0, joy + Vector2(0, -110), false)
	await _espera(30)
	# un domo ajeno las para
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(0, 0, -6)
	var d := _muro(0.0, e)
	juego.camara.guinada = 0.0
	await _espera(20)
	await _pulsa(0)
	await _espera(100)
	_comprueba("un domo la para (%d paradas) y la luna vuelve" % d.paradas, d.paradas >= 1 and e.vida == 80.0 and l.todas.all(func(u: LunasOrbita.Una) -> bool: return u.hace == LunasOrbita.GIRANDO))
	d.deshace()
	await _espera(40)
	# en modo fisico se recogen
	j.repertorio.cambia(Repertorio.Modo.FISICO)
	await _espera(30)
	_comprueba("en modo fisico se recogen", l.todas.all(func(u: LunasOrbita.Una) -> bool: return u.crece == 0.0))
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	await _espera(30)
	_comprueba("y vuelven con la fruta", l.todas.all(func(u: LunasOrbita.Una) -> bool: return u.crece == 1.0))
	# sin nadie delante sale igual, y con una fuera se cambia de fruta
	e.global_position = Vector3(40, 0, 5)
	await _espera(5)
	await _pulsa(0)
	await _espera(10)
	_comprueba("sin rival tambien sale", l.todas.any(func(u: LunasOrbita.Una) -> bool: return u.hace == LunasOrbita.VA))
	await _come("geoda")
	await _espera(26)
	_comprueba("al cambiar de fruta desaparecen", _lunas() == null and _libre())
	await _espera(80)
	_comprueba("y no queda nada suelto", _hay(TrozosOrbita) == 0)
