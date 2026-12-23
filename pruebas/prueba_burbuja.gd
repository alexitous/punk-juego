extends "res://pruebas/abismo_comun.gd"
## Burbuja: absorbe hasta 70 y se hincha; al soltar o al llenarse revienta y devuelve la mitad, 12 como poco, a 4 m.


func _corre() -> void:
	await _prepara()
	var t: TecnicaBurbuja = j.repertorio.fruta[3]
	_comprueba("el hueco esta abierto", t.lista and t.id == "burbuja")
	var a := _planton(3.0)
	var lejos := _planton(5.6, 40.0)
	await _espera(5)
	# un toque: revienta con el minimo
	await _pulsa(3)
	await _espera(25)
	_comprueba("un toque la revienta con 12 (%.0f), y a 5,6 m no llega" % (a.vida_maxima - a.vida), is_equal_approx(a.vida, 68.0) and lejos.vida == lejos.vida_maxima)
	_comprueba("lo aparta (%.1f m)" % _lejos(a, j.global_position), _lejos(a, j.global_position) > 3.8)
	_comprueba("no deja nada puesto y recarga 9 s (%.1f)" % t.recarga, _libre(j) and not t.activa and t.recarga > 8.0)
	await _espera(60)
	_comprueba("ni nada en la escena", _restos().is_empty() and _suelto())
	# mantenida, le dan golpes: ni pierde vida ni lo aturden
	t.recarga = 0.0
	_repone(a, 2.6)
	j.vida = j.vida_maxima
	_toca(1, b.centro(3), true)
	await _espera(16)
	await _foto("1_burbuja")
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras dura no se lanza otra", j.repertorio.en_marcha() == t)
	var r0 := t.burbuja.radio()
	for k in 3:
		j.recibe(8.0, Vector3(0, 0, 1), 3.0)
		await _espera(1)
		j.aturde(1.0)
		j.eleva(5.0)
		if k == 1:
			await _foto("2_golpe")
		await _espera(14)
	_comprueba("24 de dano se quedan en ella: vida %.0f, guardado %.0f" % [j.vida, j.retenido], j.vida == j.vida_maxima and is_equal_approx(j.retenido, 24.0))
	_comprueba("un aturdimiento no la rompe ni la levanta (y %.2f)" % j.global_position.y, t.activa and j._aturdido == 0.0 and j.global_position.y < 0.05 and j.empuje.length() < 0.1)
	_comprueba("se hincha (%.2f -> %.2f m)" % [r0, t.burbuja.radio()], t.burbuja.radio() > r0 + 0.12)
	_comprueba("aparta a quien se acerque (%.2f m)" % _lejos(a, j.global_position), _lejos(a, j.global_position) > 1.4)
	j.recibe(36.0, Vector3(1, 0, 0), 3.0)
	await _espera(16)
	await _foto("3_casi_llena")
	# se anda con ella
	var joy := Vector2(210.0, b.size.y - 200.0)
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, 100), 5)
	await _espera(40)
	_toca(0, joy, false)
	_comprueba("se anda con ella (%.1f m), flotando a %.2f" % [p0.distance_to(j.global_position), j._modelo.position.y], p0.distance_to(j.global_position) > 0.8 and t.activa and j._modelo.position.y > 0.15)
	a.vida = a.vida_maxima
	a.global_position = j.global_position + Vector3(0, 0, -3.0)
	a.reset_physics_interpolation()
	_toca(1, b.centro(3), false)
	await _espera(6)
	await _foto("4_encoge")
	await _espera(5)
	await _foto("5_revienta")
	await _espera(5)
	await _foto("6_revienta_b")
	_comprueba("al soltar devuelve la mitad de 60 (%.0f)" % (a.vida_maxima - a.vida), is_equal_approx(a.vida, 50.0) and _libre(j))
	await _espera(80)
	# al llenarse revienta sola
	t.recarga = 0.0
	_repone(a, 3.0)
	_toca(1, b.centro(3), true)
	await _espera(12)
	for k in 5:
		j.recibe(18.0, Vector3(0, 0, 1), 3.0)
		await _espera(6)
	await _espera(12)
	_comprueba("al llenarse revienta sola, con 35 (%.0f)" % (a.vida_maxima - a.vida), not t.activa and is_equal_approx(a.vida, 45.0) and _libre(j))
	_toca(1, b.centro(3), false)
	await _espera(80)
	_comprueba("y no deja nada", _restos().is_empty() and _suelto() and j._modelo.position.y == 0.0 and j._aire_meta == 0.0)
	# de verdad: el pegador y las bolas del lanzador
	t.recarga = 0.0
	j.vida = j.vida_maxima
	_repone(a, 2.2)
	_repone(lejos, 6.5, 25.0)
	lejos.tipo = Enemigo.Tipo.LANZADOR
	a.despierto = true
	lejos.despierto = true
	_toca(1, b.centro(3), true)
	await _espera(230)
	await _foto("7_de_verdad")
	_comprueba("aguanta al pegador y las bolas (vida %.0f, guardado %.0f)" % [j.vida, j.retenido], j.vida == j.vida_maxima and (j.retenido >= 15.0 or not t.activa))
	_toca(1, b.centro(3), false)
	await _espera(30)
	a.despierto = false
	lejos.despierto = false
	_comprueba("y al acabar queda como antes", _libre(j))
	# encerrado con ella puesta: se rompe
	await _espera(60)
	t.recarga = 0.0
	_repone(a, 6.0)
	_toca(1, b.centro(3), true)
	await _espera(20)
	j.preso = true
	await _espera(20)
	_comprueba("si lo encierran, revienta", not t.activa and not j.retiene)
	j.preso = false
	_toca(1, b.centro(3), false)
	await _espera(60)
	_comprueba("y queda libre", _libre(j) and _suelto())
	# una barrera para el reventon
	t.recarga = 0.0
	_repone(a, 3.2)
	var m := _domo_de(a)
	await _espera(10)
	await _pulsa(3)
	await _espera(20)
	_comprueba("una barrera para el reventon (%d)" % m.paradas, a.vida == a.vida_maxima and m.paradas >= 1)
	m.deshace()
	await _espera(60)
	# perder el foco
	t.recarga = 0.0
	_toca(1, b.centro(3), true)
	await _espera(10)
	b._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(20)
	_comprueba("al perder el foco no se queda puesta", not t.activa and _libre(j))
	_toca(1, b.centro(3), false)
	await _espera(40)
