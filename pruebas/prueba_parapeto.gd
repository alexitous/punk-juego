extends "res://pruebas/base_frutas2.gd"
## Parapeto: tapa por delante, no por detras; tres golpes y uno mas por cada dos trozos. Al soltar sale empujado siete metros.


func _golpe(de: Vector3) -> bool:
	return Barrera.detiene(get_tree(), de + Vector3.UP * 1.1, j.pecho(), 0.1, a) != null


func _corre() -> void:
	await _prepara("derribo", 4.5)
	var t := _t(3) as TecnicaParapeto
	await _limpio(4.5)
	juego.botonera._pulsa(3)
	await _espera(25)
	var frente := j.global_position + j.global_basis.z * 3.0
	var detras := j.global_position - j.global_basis.z * 3.0
	_comprueba("para lo que viene de frente y no lo que viene de atras", _golpe(frente) and not _golpe(detras) and is_instance_valid(t.valla))
	for k in 2:
		await _espera(16)
		_golpe(frente)
	await _espera(4)
	_comprueba("al tercero se rompe, y entonces no hay nada que empujar", not t.activa and _cuantas("DerriboParapeto") == 0 and _cuantas("DerriboEmpuje") == 0)
	juego.botonera._suelta(3)
	await _espera(30)
	DerriboCascote.de(j).suma(4, j.global_position, [Color.WHITE])
	await _limpio(4.5)
	juego.botonera._pulsa(3)
	await _espera(20)
	var van := 0
	for k in 9:
		if not t.activa:
			break
		_golpe(frente)
		van += 1
		await _espera(16)
	juego.botonera._suelta(3)
	_comprueba("con cuatro trozos aguanta cinco (%d)" % van, van == 5)
	DerriboCascote.de(j).gasta()
	await _espera(60)
	# empujada
	for trozos: int in [0, 10]:
		DerriboCascote.de(j).gasta()
		DerriboCascote.de(j).suma(trozos, j.global_position, [Color.WHITE])
		await _limpio(4.5)
		var z := a.global_position
		await _pulsa(3, 30)
		await _espera(3)
		var sale := _cuantas("DerriboEmpuje") == 1
		await _espera(80)
		_comprueba("con %d trozos, empujada hace %.0f y lo aparta %.1f m" % [trozos, 90.0 - a.vida, z.distance_to(a.global_position)], sale and is_equal_approx(90.0 - a.vida, 10.0 + trozos) and z.distance_to(a.global_position) > 1.2 and _cuantas("DerriboEmpuje") == 0)
	DerriboCascote.de(j).gasta()
	await _limpio(9.5)
	await _pulsa(3, 30)
	await _espera(90)
	_comprueba("a nueve metros y medio no llega (%.0f)" % a.vida, is_equal_approx(a.vida, 90.0))
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(3, 30)
	await _espera(90)
	_comprueba("un domo la para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	await _nada_raro(3, 0)
	await _final(3, 40, 200)
