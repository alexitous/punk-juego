extends "res://pruebas/azar_comun.gd"
## Dados: rueda, rebota, ensenna una cara y hace justo ese dano. Las seis caras, una por una, y a quien no debe tocar.


## La cara del dado que mira hacia la camara: la que se lee
func _se_lee(d: AzarDado) -> int:
	var hacia := (AzarPiezas.ojo(d) - d.global_position).normalized()
	var mejor := -1
	var cuanto := -2.0
	for i in 6:
		var x := (d.global_basis.orthonormalized() * AzarPiezas.cara(i).z).dot(hacia)
		if x > cuanto:
			cuanto = x
			mejor = i
	return mejor if cuanto > 0.80 else -1


func _corre() -> void:
	await _prepara()
	var t := _t(0)
	_comprueba("los dados estan abiertos y en el boton grande", t.lista and t.id == "dados")
	var e := _planton(Vector3(0.0, 0.0, -5.0))
	var lado := _planton(Vector3(2.6, 0.0, -5.0))
	await _espera(10)
	# las seis caras
	for cara in 6:
		await _al_centro()
		_pon(e, Vector3(0.0, 0.0, -5.0))
		_pon(lado, Vector3(2.6, 0.0, -5.0))
		t.recarga = 0.0
		AzarSuerte.fija("dados", [cara])
		await _pulsa(0)
		var leida := -1
		var tardo := 0
		for k in 90:
			await _espera(1)
			var d := _uno(AzarDado) as AzarDado
			if d != null and d._hace == AzarDado.RUEDA and k == 14 and cara == 5:
				await _foto("01_rueda")
			if d != null and d._hace == AzarDado.PARADO and leida < 0:
				await _espera(5)
				leida = _se_lee(d)
				await _foto("02_ensenna_%d" % (cara + 1))
			if e.vida < e.vida_maxima and tardo == 0:
				tardo = k
				await _foto("03_golpe_%d" % (cara + 1))
		var d2 := _uno(AzarDado) as AzarDado
		_comprueba("cara %d: quita %.0f (toca %.0f) en %.2f s, y en el dado se lee un %d" % [cara + 1, e.vida_maxima - e.vida, AzarDado.DANO[cara], tardo / 60.0, leida + 1], is_equal_approx(e.vida_maxima - e.vida, AzarDado.DANO[cara]) and leida == cara)
		for k in 40:   # hasta que se clava
			if not is_instance_valid(d2) or d2._hace == AzarDado.CLAVADO:
				break
			await _espera(1)
		await _foto("04_clavado_%d" % (cara + 1))
		if is_instance_valid(d2):
			_comprueba("clavado en el suelo se sigue leyendo un %d" % (_se_lee(d2) + 1), _se_lee(d2) == cara or d2._t > AzarDado.QUEDA)
		_comprueba("al de al lado no le toca", is_equal_approx(lado.vida, lado.vida_maxima))
		await _espera(50)
	_comprueba("no queda ningun dado", _restos().is_empty() and _libre())
	# sin nadie: llega a los siete metros y ensenna su cara igual
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -12.0))
	_pon(lado, Vector3(200.0, 0.0, -12.0))
	t.recarga = 0.0
	AzarSuerte.fija("dados", [3])
	await _pulsa(0)
	var lejos := 0.0
	var vista := -1
	for k in 110:
		await _espera(1)
		var d := _uno(AzarDado) as AzarDado
		if d != null:
			lejos = maxf(lejos, -d.global_position.z)
			if d._hace == AzarDado.PARADO:
				vista = _se_lee(d)
	_comprueba("sin tocar a nadie rueda %.1f m, ensenna un %d y no hace dano a 12 m" % [lejos, vista + 1], lejos > 7.0 and lejos < 9.0 and vista == 3 and is_equal_approx(e.vida, e.vida_maxima))
	# el rival se aparta: el dado lo sigue y cae sobre el
	await _espera(30)
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -4.0))
	t.recarga = 0.0
	AzarSuerte.fija("dados", [4])
	await _pulsa(0)
	for k in 60:
		await _espera(1)
		var d := _uno(AzarDado) as AzarDado
		if d != null and d._hace in [AzarDado.SUBE, AzarDado.PARADO]:
			e.global_position.x += 3.5 / 60.0
	_comprueba("si se mueve, le cae encima igual (%.0f)" % e.vida, is_equal_approx(e.vida_maxima - e.vida, 12.0))
	# un domo ajeno lo para
	await _espera(60)
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	var domo := _domo_de(e)
	await _espera(40)
	t.recarga = 0.0
	AzarSuerte.fija("dados", [5])
	await _pulsa(0)
	await _espera(90)
	_comprueba("un domo lo para (%d paradas, vida %.0f)" % [domo.paradas, e.vida], domo.paradas >= 1 and is_equal_approx(e.vida, e.vida_maxima))
	domo.queue_free()
	# y una pared tambien
	await _espera(40)
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	var muro := _pared(Vector3(0.0, 1.5, -3.5), Vector3(8.0, 3.0, 0.4))
	await _espera(3)
	t.recarga = 0.0
	await _pulsa(0)
	var cruza := 0.0
	for k in 90:
		await _espera(1)
		var d := _uno(AzarDado) as AzarDado
		if d != null:
			cruza = minf(cruza, d.global_position.z)
	_comprueba("una pared lo para (llega a %.1f; la pared, a -3,3)" % cruza, cruza > -3.4 and is_equal_approx(e.vida, e.vida_maxima))
	muro.queue_free()
	# no se lanza otra a la vez ni antes de tiempo
	await _espera(40)
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -5.0))
	t.recarga = 0.0
	_toca(1, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(1), true)
	await _espera(1)
	_comprueba("mientras lo lanza no sale otra", j.repertorio.en_marcha() == t and not _t(1).activa)
	_toca(2, b.centro(1), false)
	_toca(1, b.centro(0), false)
	await _espera(30)
	await _pulsa(0)
	await _espera(4)
	_comprueba("recarga de 1,2 s: el segundo toque no saca otro (%d)" % _restos().size(), _restos().size() == 1 and t.recarga > 0.0)
	# andando: no se queda vuelto
	await _espera(90)
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, 100), 4)
	await _pulsa(0)
	await _espera(70)
	_comprueba("andando hacia atras lo lanza y luego vuelve a mirar adonde anda (%.2f)" % j.rumbo, is_nan(j.apunta) and absf(wrapf(j.rumbo, -PI, PI)) < 0.3)
	_toca(0, joy, false)
	# el rival desaparece con el dado en el aire
	await _espera(60)
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -4.0))
	t.recarga = 0.0
	await _pulsa(0)
	for k in 60:
		await _espera(1)
		var d := _uno(AzarDado) as AzarDado
		if d != null and d._hace == AzarDado.SUBE:
			_quita(e)
			break
	await _espera(110)
	_comprueba("si el rival desaparece, el dado cae y se va", _restos().is_empty() and _libre())
