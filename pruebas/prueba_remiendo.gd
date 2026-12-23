extends "res://pruebas/base_hilvan.gd"
## Remiendo: tres parches, cada uno para un golpe de hasta 15; de uno mayor pasa lo que sobra; duran 10 s y dejan usar lo demas.


func _corre() -> void:
	await _prepara()
	var t: TecnicaRemiendo = _tec(2)
	_comprueba("el tercer boton es el Remiendo", t.lista and t.id == "remiendo")
	var e := _rival(Vector3(0, 0, 60))
	await _coloca(0.35, 0.14)
	juego.camara.distancia = 3.0
	await _boton(2)
	await _espera(8)
	await _foto("01_se_cosen")
	_comprueba("mientras se los cose no lanza otra", j.repertorio.en_marcha() == t)
	await _espera(30)
	await _foto("02_puestos")
	await _foto_de("03_de_lado", j.global_position + Vector3.UP * 1.0, Vector3(2.6, 0.5, 1.6), 44.0)
	await _foto_de("03_del_otro", j.global_position + Vector3.UP * 1.0, Vector3(-2.4, 0.5, 1.9), 44.0)
	_comprueba("tres parches, 12 s de recarga (%.1f) y queda libre" % t.recarga, t.puestos() == 3 and t.recarga > 11.0 and j.repertorio.en_marcha() == null)
	# tres golpes normales: ninguno le quita vida
	j.recibe(9.0, Vector3(0, 0, 1), 3.0)
	await _espera(3)
	await _foto("04_salta_uno")
	await _espera(8)
	await _foto("05_cae")
	_comprueba("el primer golpe se lo lleva un parche (vida %.1f, quedan %d)" % [j.vida, t.puestos()], j.vida > 99.9 and t.puestos() == 2)
	_comprueba("y el marcador sigue en su sitio", j.marcador != null)
	_comprueba("apenas lo mueve (%.2f m)" % j.global_position.length(), j.global_position.length() < 0.25)
	# uno grande: pasa lo que sobra de 15
	j.recibe(40.0, Vector3(1, 0, 0), 3.0)
	await _espera(2)
	_comprueba("de uno de 40 pasan 25 (vida %.1f, quedan %d)" % [j.vida, t.puestos()], absf(j.vida - 75.0) < 0.2 and t.puestos() == 1)
	# con uno puesto se puede usar lo demas
	await _boton(0)
	await _espera(4)
	_comprueba("con parches se puede pelear", j.repertorio.en_marcha() == _tec(0))
	await _espera(60)
	j.vida = 60.0
	j._sin_dano = 0.0
	j.recibe(15.0, Vector3(0, 0, -1), 3.0)
	await _espera(2)
	_comprueba("el tercero para uno de 15 justos (vida %.1f)" % j.vida, absf(j.vida - 60.0) < 0.2 and t.puestos() == 0)
	await _espera(4)
	j.recibe(10.0, Vector3(0, 0, -1), 3.0)
	_comprueba("sin parches, el golpe llega entero (vida %.1f)" % j.vida, absf(j.vida - 50.0) < 0.2 and j.encaja == 1.0 and j.aplomo == 1.0)
	await _suelto("gastados los tres")

	# los golpes de verdad de un muneco
	await _coloca()
	await _boton(2)
	await _espera(40)
	_pon(e, Vector3(0, 0, -1.2))
	e.despierto = true
	await _hasta(func() -> bool: return t.puestos() < 3, 300)
	_comprueba("un golpe de un muneco tambien (vida %.1f)" % j.vida, j.vida > 99.9 and t.puestos() == 2)
	e.despierto = false
	_pon(e, Vector3(0, 0, 60))
	# a los 10 s se acaban solos
	var pasan := 40
	for k in 700:
		if t.puestos() == 0:
			break
		pasan += 1
		if k == 480:
			await _foto("06_se_aflojan")
		await _espera(1)
	_comprueba("a los 10 s se van", t.puestos() == 0 and j.encaja == 1.0 and j.aplomo == 1.0)
	await _suelto("a los 10 s")

	# cambiar de fruta con ellos puestos, y dos veces seguidas
	await _coloca()
	await _boton(2)
	await _espera(40)
	t.recarga = 0.0
	await _boton(2)
	await _espera(40)
	_comprueba("ponerselos otra vez no los acumula (%d)" % t.puestos(), t.puestos() == 3 and is_equal_approx(j.encaja, HilvanParches.NADA))
	_comprueba("cambia de fruta", j.come("panal"))
	await _espera(3)
	j.recibe(10.0, Vector3(0, 0, -1), 3.0)
	_comprueba("y los parches se van con ella (vida %.1f)" % j.vida, absf(j.vida - 90.0) < 0.2 and j.encaja == 1.0)
	await _suelto("tras cambiar de fruta")
