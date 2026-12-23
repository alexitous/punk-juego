extends "res://pruebas/base_prueba.gd"
## Alfil: el se vuelve la pieza, pasa por encima del rival, gira en la esquina y vuelve por la otra diagonal: 12 cada pasada. Una barrera lo para.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _nada() -> bool:
	return _cuantas("GambitoPieza") == 0 and _cuantas("GambitoCasillas") == 0 and _cuantas("GambitoTrozos") == 0


func _pulsa(cuadros := 2) -> void:
	_toca(1, juego.botonera.centro(1), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(1), false)


func _libre(j: Jugador) -> bool:
	return j.repertorio.en_marcha() == null and not j.intocable and j._modelo.visible and is_nan(j.apunta) and j.camara.aleja == 0.0


## Una pared de casa, de lado a lado, a esos metros por delante
func _pared(j: Jugador, lejos: float) -> StaticBody3D:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(30.0, 6.0, 0.4)
	f.shape = b
	c.add_child(f)
	c.position = Vector3(j.global_position.x, 3.0, j.global_position.z - lejos - 0.2)
	juego.add_child(c)
	return c


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("gambito")
	await _espera(20)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaAlfil = j.repertorio.actuales()[1]
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.32
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -4.0), false)
	var fuera := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(-2.8, 0, -2.4), false)
	await _espera(15)
	await _pulsa(1)
	_comprueba("en marcha e intocable", j.repertorio.en_marcha() == t and j.intocable)
	await _espera(5)
	await _foto("1_se_cierra")
	_toca(2, juego.botonera.centro(0), true)
	await _espera(1)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	var una := 80.0
	var esquina := Vector3.ZERO
	for k in 90:
		await _espera(1)
		if k == 11:
			await _foto("2_ida")
		if t._vuelve and esquina == Vector3.ZERO:
			una = a.vida
			esquina = j.global_position
			await _espera(2)
			await _foto("3_esquina")
		if t._vuelve and t._t > t._tiempos[2] + 0.13 and t._t < t._tiempos[2] + 0.147:
			await _foto("4_vuelta")
		if not t.activa:
			break
	var fin := j.global_position
	_comprueba("a la ida hace 12 (%.0f) y a la vuelta otros 12 (%.0f)" % [una, a.vida], is_equal_approx(una, 68.0) and is_equal_approx(a.vida, 56.0))
	_comprueba("la esquina queda detras del rival (%.2f m) y el lado de vuelta mide 5 (%.2f)" % [esquina.distance_to(p0), fin.distance_to(esquina)], esquina.distance_to(p0) > 4.4 and esquina.distance_to(p0) < 5.2 and absf(fin.distance_to(esquina) - 5.0) < 0.25)
	var angulo := rad_to_deg((p0 - esquina).angle_to(fin - esquina))
	_comprueba("los dos lados son diagonales de tablero: %.0f grados" % angulo, absf(angulo - 90.0) < 4.0)
	_comprueba("al que no pilla no le hace nada (%.0f)" % fuera.vida, is_equal_approx(fuera.vida, 80.0))
	_comprueba("acaba libre, visible y en recarga (%.1f)" % t.recarga, _libre(j) and t.recarga > 3.5 and t.recarga < 5.0)
	await _espera(3)
	await _foto("5_llega")
	await _pulsa()
	await _espera(2)
	_comprueba("en recarga no sale", not t.activa)
	await _espera(70)
	_comprueba("no queda nada", _nada())
	# barrera
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0, 0, -4.6)
	fuera.global_position = Vector3(0, 0, 60)
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(20)
	await _pulsa()
	for k in 40:
		await _espera(1)
		if t._vuelve:
			break
	_comprueba("se para delante de una barrera (a %.2f m) y no hiere (%.0f)" % [j.global_position.distance_to(a.global_position), a.vida], j.global_position.distance_to(a.global_position) > 2.3 and is_equal_approx(a.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(80)
	_comprueba("y acaba libre", _libre(j) and _nada())
	# sin rival: hacia donde diga el joystick
	t.recarga = 0.0
	a.global_position = Vector3(0, 0, 60)
	await _espera(5)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(98, 0), 4)
	var p1 := j.global_position
	await _pulsa()
	for k in 40:
		await _espera(1)
		if t._vuelve:
			break
	_comprueba("sin rival va hacia el joystick (%.1f a la derecha)" % (j.global_position.x - p1.x), j.global_position.x - p1.x > 4.4)
	_toca(0, joy + Vector2(98, 0), false)
	await _espera(90)
	# una pared: se para medio metro antes y vuelve
	t.recarga = 0.0
	juego.camara.guinada = 0.0
	var pared := j.global_position.z - 3.0
	var w := _pared(j, 3.0)
	await _espera(5)
	await _pulsa()
	var hondo := INF
	for k in 60:
		await _espera(1)
		hondo = minf(hondo, j.global_position.z - pared)
	_comprueba("ante una pared se para a medio metro (%.2f)" % hondo, hondo > 0.4 and hondo < 0.65 and _libre(j))
	w.queue_free()
	await _espera(60)
	# le paran el tiempo a medias: sigue por donde iba
	t.recarga = 0.0
	juego.camara.guinada = 0.0
	var p2 := j.global_position
	await _pulsa()
	await _espera(12)
	j.tempo = 0.0
	await _espera(20)
	var quieto := j.global_position
	j.tempo = 1.0
	await _espera(70)
	_comprueba("con el tiempo parado se queda a medias y luego termina", quieto.is_finite() and quieto.distance_to(p2) > 0.3 and quieto.distance_to(p2) < 4.9 and _libre(j) and j.global_position.distance_to(p2) > 6.0)
	await _espera(40)
	# lo encierran a medias: se corta y no deja nada puesto
	t.recarga = 0.0
	await _pulsa()
	await _espera(14)
	j.preso = true
	await _espera(4)
	_comprueba("si lo encierran a medias se acaba y vuelve a verse", _libre(j))
	j.preso = false
	await _espera(80)
	_comprueba("no queda nada al final", _nada() and _libre(j))
