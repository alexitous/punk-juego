extends "res://pruebas/base_prueba.gd"
## Grieta: una fila de puas de 12 m que hiere y levanta una vez a cada enemigo de su camino; una barrera la corta.


func _pulsa_corto(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("geoda")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: Tecnica = j.repertorio.actuales()[1]
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.24
	var p0 := j.global_position
	var cerca := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.2, 0, -5.0), false)
	var lejos := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(-0.3, 0, -10.5), false)
	var fuera := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(2.6, 0, -6.0), false)
	var pasado := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(-0.2, 0, -14.6), false)
	await _espera(20)
	await _pulsa_corto(1)
	await _espera(16)
	await _foto("1_anuncio")
	_comprueba("mientras pega esta en marcha", j.repertorio.en_marcha() == t)
	_toca(1, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(1, juego.botonera.centro(0), false)
	_comprueba("y no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	await _espera(6)
	juego.camara.guinada = 1.1
	await _foto("2_pega")
	juego.camara.guinada = 0.0
	var alto := 0.0
	var salta := -1
	var t0 := 0
	for k in 90:
		await _espera(1)
		if _cuantas("GeodaGrieta") > 0 and t0 == 0:
			t0 = k
		if k == t0 + 9 and t0 > 0:
			await _foto("3_corre")
		if k == t0 + 26 and t0 > 0:
			await _foto("4_golpe")
		if k == t0 + 43 and t0 > 0:
			juego.camara.guinada = -1.0
			juego.camara.distancia = 7.0
			await _espera(1)
			await _foto("5_entera")
			juego.camara.guinada = 0.0
			juego.camara.distancia = 3.6
		if k == t0 + 58 and t0 > 0:
			await _foto("6_se_hunde")
		alto = maxf(alto, cerca.global_position.y)
		if lejos.vida < 80.0 and salta < 0:
			salta = k - t0
	_comprueba("al que esta a 5 m le hace 20 y lo eleva (%.0f, %.2f m)" % [cerca.vida, alto], is_equal_approx(cerca.vida, 60.0) and alto > 0.8)
	_comprueba("al que esta a 10,5 m tambien, y solo una vez (%.0f), a los %.2f s" % [lejos.vida, salta / 60.0], is_equal_approx(lejos.vida, 60.0) and salta > 25 and salta < 50)
	_comprueba("al que esta a un lado no (%.0f)" % fuera.vida, is_equal_approx(fuera.vida, 80.0))
	_comprueba("ni al que esta a 14,6 m (%.0f)" % pasado.vida, is_equal_approx(pasado.vida, 80.0))
	_comprueba("recarga 5 s (%.1f)" % t.recarga, t.recarga > 3.0 and t.recarga < 5.0 and not t.activa and is_nan(j.apunta))
	await _espera(60)
	_comprueba("no queda nada en el suelo", _cuantas("GeodaGrieta") == 0 and _cuantas("GeodaPuas") == 0 and _cuantas("GeodaRaja") == 0)
	await _pulsa_corto(1)
	await _espera(3)
	_comprueba("durante la recarga no sale", not t.activa)
	# una barrera la corta
	await _espera(170)
	var d := Domo.new()
	d.duenno = lejos
	lejos.vida = 80.0
	cerca.vida = 80.0
	lejos.global_position = j.global_position + Vector3(0, 0, -7.5)
	cerca.global_position = j.global_position + Vector3(0.3, 0, -3.0)
	fuera.global_position = Vector3(20, 0, 20)
	pasado.global_position = j.global_position + Vector3(0, 0, -11.0)
	juego.add_child(d)
	await _espera(20)
	_comprueba("recargada", t.recarga <= 0.0)
	await _pulsa_corto(1, 1)
	await _espera(56)
	await _foto("7_barrera")
	await _espera(40)
	_comprueba("la barrera la corta: delante si, dentro y detras no (%.0f %.0f %.0f)" % [cerca.vida, lejos.vida, pasado.vida], is_equal_approx(cerca.vida, 60.0) and is_equal_approx(lejos.vida, 80.0) and is_equal_approx(pasado.vida, 80.0))
	d.deshace()
	# sin blanco sale hacia donde mira la camara
	for e: Enemigo in juego.enemigos:
		e.global_position = Vector3(0, 0, 60)
	await _espera(330)
	juego.camara.guinada = -PI * 0.5
	await _pulsa_corto(1, 1)
	await _espera(40)
	var g := juego.find_children("*", "GeodaGrieta", true, false)
	_comprueba("sin blanco corre al frente de la camara", g.size() == 1 and (g[0] as GeodaGrieta).hacia.x > 0.99)
	await _foto("8_al_frente")
	await _espera(120)
	_comprueba("y todo se borra", _cuantas("GeodaGrieta") == 0 and _cuantas("GeodaGuantes") == 0 and _cuantas("GeodaTrozos") == 0)
