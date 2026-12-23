extends "res://pruebas/prueba_pendulo.gd"
## Aguja: se clava, sigue al enemigo y repite el golpe; en el suelo tambien. Una barrera la para.


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("pendulo")
	await _limpia()
	await _espera(15)
	var t: Tecnica = j.repertorio.actuales()[0]
	_comprueba("la aguja esta abierta", t.lista and t.id == "aguja")
	# a un enemigo quieto
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.9, 0, -5), false)
	await _espera(5)
	_camara(0.0, 0.22, 3.6)
	await _espera(10)
	_toca(1, juego.botonera.centro(0), true)
	await _espera(7)
	await _foto("01_sale")
	_toca(1, juego.botonera.centro(0), false)
	await _espera(3)
	await _foto("02_vuela")
	await _espera(9)
	_comprueba("8 al clavarse (quedan %.0f)" % e.vida, is_equal_approx(e.vida, 72.0))
	await _foto("03_clavada")
	await _espera(40)
	_comprueba("no repite antes de tiempo", is_equal_approx(e.vida, 72.0))
	await _espera(24)
	await _foto("04_sale_hacia_atras")
	await _espera(9)
	await _foto("05_repite")
	await _espera(10)
	_comprueba("y otros 8 al repetirse (quedan %.0f)" % e.vida, is_equal_approx(e.vida, 64.0))
	await _espera(30)
	_comprueba("sin agujas no queda nada", _hay(PenduloAgujas) == 0 and is_nan(j.apunta) and j.repertorio.en_marcha() == null)
	# sigue al enemigo: se mueve despues de clavarse y la repeticion le alcanza igual
	e.vida = 80.0
	await _pulsa(0)
	await _espera(16)
	e.despierto = true
	await _espera(50)
	await _foto("06_sigue_al_enemigo")
	await _espera(30)
	_comprueba("sigue al que anda y le repite (quedan %.0f)" % e.vida, is_equal_approx(e.vida, 64.0))
	e.despierto = false
	e.global_position = Vector3(200, 0, 200)
	# al suelo, sin nadie delante: quien pase cerca cuando se repite lo nota, y el que esta lejos no
	await _espera(40)
	await _pulsa(0)
	await _espera(48)
	var a: PenduloAgujas = null
	for n in juego.get_children():
		if n is PenduloAgujas:
			a = n
	var p := a.vivas[0].punta if a != null and not a.vivas.is_empty() else Vector3.ZERO
	_comprueba("sin blanco se clava en el suelo a %.1f m" % p.distance_to(j.global_position), a != null and a.vivas[0].hace == PenduloAgujas.CLAVADA and p.distance_to(j.global_position) > 14.0 and p.distance_to(j.global_position) < 17.5)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(p.x + 0.7, 0, p.z), false)
	var l := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(p.x - 2.0, 0, p.z), false)
	_camara(0.0, 0.3, 3.6)
	await _espera(100)
	_comprueba("la del suelo repite a quien esta encima (%.0f) y no al de al lado (%.0f)" % [c.vida, l.vida], is_equal_approx(c.vida, 72.0) and is_equal_approx(l.vida, 80.0))
	l.global_position = Vector3(200, 0, 220)
	# cinco toques seguidos andando
	c.vida = 80.0
	c.global_position = j.global_position + Vector3(1.2, 0, -9)
	c.reset_physics_interpolation()
	await _espera(40)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(80, 0), 4)
	var x0 := j.global_position.x
	var mas := 0
	for k in 5:
		await _pulsa(0, 3)
		for i in 15:
			await _espera(1)
			for n in juego.get_children():
				if n is PenduloAgujas:
					mas = maxi(mas, n.vivas.size())
		if k == 3:
			await _foto("07_andando")
	_toca(0, joy + Vector2(80, 0), false)
	_comprueba("se lanza andando (%.1f m) y caben %d a la vez" % [j.global_position.x - x0, mas], j.global_position.x - x0 > 1.5 and mas >= 3 and mas <= PenduloAgujas.MAXIMO)
	await _espera(130)
	_comprueba("cinco manecillas, dos golpes cada una (quedan %.0f)" % c.vida, c.vida <= 0.5)
	# aporreando el boton no se pasa del ritmo ni de ocho vivas
	c.vida = 9999.0
	c.global_position = j.global_position + Vector3(0.5, 0, -7)
	var antes := c.vida
	mas = 0
	for k in 40:
		_toca(1, juego.botonera.centro(0), true)
		await _espera(2)
		_toca(1, juego.botonera.centro(0), false)
		await _espera(2)
		for n in juego.get_children():
			if n is PenduloAgujas:
				mas = maxi(mas, n.vivas.size())
	await _foto("08_muchas")
	await _espera(140)
	var golpes := roundi((antes - c.vida) / 8.0)
	_comprueba("aporreando 2,7 s: %d golpes, %d vivas a la vez" % [golpes, mas], golpes >= 16 and golpes <= 22 and mas <= 8)
	# una barrera la para
	c.vida = 80.0
	c.global_position = j.global_position + Vector3(0.0, 0, -8)
	var m := _muro(j.global_position.z - 4.0, c)
	await _espera(5)
	await _pulsa(0)
	await _espera(18)
	await _foto("09_barrera")
	await _espera(100)
	_comprueba("una barrera la para (%d)" % m.paradas, is_equal_approx(c.vida, 80.0) and m.paradas == 1)
	m.queue_free()
	# el enemigo desaparece con la aguja puesta
	await _pulsa(0)
	await _espera(20)
	juego.enemigos.erase(c)
	c.queue_free()
	await _espera(60)
	_comprueba("si el enemigo desaparece, la aguja tambien", _hay(PenduloAgujas) == 0)
	# lanzar y enseguida otra habilidad, o cambiar de fruta: no se queda mirando a un lado
	await _pulsa(0)
	await _pulsa(4, 40)
	await _espera(50)
	_comprueba("aguja y enseguida campanada: no se queda vuelto", is_nan(j.apunta))
	await _pulsa(0)
	await _espera(5)
	await _come("geoda")
	await _espera(40)
	_comprueba("aguja y cambiar de fruta: tampoco", is_nan(j.apunta) and _hay(PenduloAgujas) <= 1)
	await _espera(120)
	await _come("pendulo")
	# nunca mas de ocho
	var muchas := PenduloAgujas.new()
	muchas.quien = j
	juego.add_child(muchas)
	for k in 12:
		muchas.lanza(j.pecho(), j.pecho() + Vector3(k - 6, -1.0, -9))
	await _espera(2)
	_comprueba("doce de golpe: quedan %d" % muchas.vivas.size(), muchas.vivas.size() <= PenduloAgujas.MAXIMO)
	await _espera(170)
	_comprueba("y se borran todas", _hay(PenduloAgujas) == 0)
	_comprueba("al final no queda nada puesto", is_nan(j.apunta) and j.repertorio.en_marcha() == null)
