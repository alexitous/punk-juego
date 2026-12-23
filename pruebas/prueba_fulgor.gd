extends "res://pruebas/base_eclipse.gd"
## Fulgor: lanza de luz de 14 m que atraviesa a todos los que pilla: 12; la tercera seguida, 20. Se repite andando; una barrera la para.


func _corre() -> void:
	await _prepara()
	var l := _quietos([Vector3(0.15, 0, -4.5), Vector3(-0.1, 0, -8.5), Vector3(0.1, 0, -15.5), Vector3(2.6, 0, -6.0)])
	await _espera(40)
	var t: TecnicaFulgor = j.repertorio.fruta[0]
	_toca(1, b.centro(0), true)
	await _espera(4)
	await _foto("1_anuncio")
	_toca(1, b.centro(0), false)
	await _espera(5)
	await _foto("2_lanza")
	await _espera(3)
	await _foto("3_lanza")
	await _espera(5)
	await _foto("4_acaba")
	await _espera(10)
	print("PERDIDO ", _perdido(l))
	_comprueba("12 a los dos que pilla en fila, nada al de 15,5 m ni al de al lado", _perdido(l) == [12.0, 12.0, 0.0, 0.0])
	await _espera(100)
	_comprueba("al acabar no queda nada puesto", _libre())
	# seguidas: aporrear el boton dos segundos
	_sana(l)
	var golpes := []
	for k in 122:
		if k % 6 == 0:
			_toca(1, b.centro(0), true)
		elif k % 6 == 2:
			_toca(1, b.centro(0), false)
		var v := l[0].vida
		await _espera(1)
		if v - l[0].vida > 0.1:
			golpes.append(v - l[0].vida)
			if golpes.size() == 3:
				await _foto("5_gruesa")
				await _espera(3)
				await _foto("6_gruesa")
			l[0].vida = 80.0
	_toca(1, b.centro(0), false)
	_comprueba("en 2 s caben %d lanzas y la tercera es la fuerte: %s" % [golpes.size(), golpes], golpes.size() in [4, 5] and golpes.slice(0, 4) == [12.0, 12.0, 20.0, 12.0])
	await _espera(100)
	# andando de lado
	_sana(l)
	for e in l:
		_lejos(e)
	_pon(l[0], Vector3(j.global_position.x, 0, j.global_position.z - 6))
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(95, 0), 5)
	await _espera(40)
	var x0 := j.global_position.x
	await _toque()
	await _espera(7)
	await _foto("7_andando")
	await _espera(14)
	_comprueba("dispara andando de lado (%.2f m en 0,4 s)" % (j.global_position.x - x0), j.global_position.x - x0 > 0.8 and l[0].vida == 68.0)
	_toca(0, joy + Vector2(95, 0), false)
	await _espera(60)
	# una barrera la para, y al de detras tampoco le llega
	_sana(l)
	juego.camara.guinada = 0.0
	var p := j.global_position
	_pon(l[0], p + Vector3(0.1, 0, -5.5))
	_pon(l[1], p + Vector3(0.1, 0, -9.5))
	var m := Domo.new()
	m.duenno = l[0]
	juego.add_child(m)
	await _espera(30)
	await _toque()
	await _espera(7)
	await _foto("8_barrera")
	await _espera(20)
	_comprueba("una barrera la para (%d parada, %s)" % [m.paradas, _perdido(l)], _perdido(l) == [0.0, 0.0, 0.0, 0.0] and m.paradas == 1)
	m.deshace()
	# una pared tambien
	for e in l:
		_lejos(e)
	_pon(l[1], p + Vector3(0.0, 0, -7.0))
	var pared := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(4, 4, 0.4)
	pared.add_child(forma)
	pared.position = p + Vector3(0, 1.5, -4.0)
	juego.add_child(pared)
	await _espera(60)
	await _toque()
	await _espera(20)
	_comprueba("una pared tambien (%s; acaba a %.1f m)" % [_perdido(l), t.ultimo_fin.distance_to(p)], l[1].vida == 80.0 and t.ultimo_fin.z > p.z - 4.0)
	pared.queue_free()
	# sin blanco, recta
	for e in l:
		_lejos(e)
	await _espera(60)
	await _toque()
	await _espera(7)
	await _foto("9_recta")
	_comprueba("sin blanco sale recta %.1f m" % t.ultimo_fin.distance_to(EclipseComun.mano(j)), absf(t.ultimo_fin.distance_to(EclipseComun.mano(j)) - 14.0) < 0.6)
	await _espera(190)
	_comprueba("no queda ningun nodo %s" % [_restos()], _restos().is_empty() and _libre())
	# cambiar de fruta con el brazo levantado
	await _toque()
	await _espera(16)
	t = null
	_comprueba("se puede cambiar de fruta con el brazo levantado", j._postura_meta == 1.0 and j.come("panal"))
	await _espera(5)
	_comprueba("y el brazo baja", j._postura_meta == 0.0 and is_nan(j.apunta))
