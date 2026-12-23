extends "res://pruebas/prueba_pendulo.gd"
## Rebobina: vuelve por donde vino hasta donde estaba hace tres segundos, con la vida de entonces, y hiere a los del camino.


func _marca() -> PenduloMarca:
	for n in juego.get_children():
		if n is PenduloMarca and not n.is_queued_for_deletion():
			return n
	return null


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("pendulo")
	await _limpia()
	await _espera(15)
	var t: Tecnica = j.repertorio.actuales()[2]
	_comprueba("rebobina esta abierta", t.lista and t.id == "rebobina")
	# quieto y casi sin recuerdos: no rompe nada
	await _pulsa(2, 1)
	await _espera(40)
	_comprueba("recien comida tambien se puede", j.repertorio.en_marcha() == null and not j.intocable and j.camara.objetivo == j)
	t.recarga = 0.0
	# corre hacia delante torciendo; un enemigo junto al camino y otro lejos
	var cerca := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.0, 0, -9), false)
	var lejos := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-4.5, 0, -9), false)
	_camara(0.0, 0.34, 4.2)
	await _espera(10)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 4)
	var sitios := PackedVector3Array()
	var vidas := PackedFloat32Array()
	for k in 230:
		await _espera(1)
		sitios.append(j.global_position)
		vidas.append(j.vida)
		if k == 100:
			await _mueve(0, joy + Vector2(0, -100), joy + Vector2(25, -97), 2)
		if k == 170:
			j.recibe(40.0, Vector3.BACK, 0.0)
	_comprueba("la marca ensena donde estaba", _marca() != null and _marca()._esfera.visible and _marca().global_position.distance_to(sitios[-180]) < 0.4)
	_toca(0, joy, false)
	await _espera(2)
	sitios.append_array([j.global_position, j.global_position])
	vidas.append_array([j.vida, j.vida])
	var g: float = juego.camara.guinada
	juego.camara.guinada = g + PI - 0.12   # hacia atras, para ver la marca
	juego.camara.coloca()
	await _foto("01_marca")
	juego.camara.guinada = g
	juego.camara.coloca()
	sitios.append(j.global_position)
	var salida := j.global_position
	var v0 := j.vida
	var ve := cerca.vida
	_toca(1, juego.botonera.centro(2), true)
	await _espera(4)
	_toca(1, juego.botonera.centro(2), false)
	_comprueba("intocable mientras vuelve", j.intocable and j.repertorio.en_marcha() == t)
	var v1 := j.vida
	j.recibe(30.0, Vector3.BACK)
	_comprueba("no recibe dano", j.vida >= v1)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(1)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("no se lanza otra a la vez", _hay(PenduloAgujas) == 0)
	await _foto("02_vuelve")
	await _espera(6)
	await _foto("03_a_medias")
	var cuantas := 0
	var desvio := 0.0
	for k in 16:
		await _espera(1)
		if juego.camara.lente.is_position_behind(j.pecho()):
			desvio = 9.0
		else:
			desvio = maxf(desvio, absf(juego.camara.lente.unproject_position(j.pecho()).x / juego.botonera.size.x - 0.5))
		for n in juego.get_children():
			if n is PenduloSiluetas:
				cuantas = maxi(cuantas, n._todas.size())
		if k == 8:
			await _foto("04_llega")
	var meta := sitios[-182]
	_comprueba("vuelve a donde estaba hace 3 s (a %.2f m; camino de %.1f m)" % [j.global_position.distance_to(meta), salida.distance_to(meta)], j.global_position.distance_to(meta) < 0.6 and salida.distance_to(meta) > 8.0)
	_comprueba("recupera la vida de entonces (%.0f -> %.0f)" % [v0, j.vida], j.vida >= 99.0 and v0 < 75.0)
	_comprueba("el del camino pierde 14 (%.0f) y el de lejos nada (%.0f)" % [ve - cerca.vida, 80.0 - lejos.vida], is_equal_approx(ve - cerca.vida, 14.0) and is_equal_approx(lejos.vida, 80.0))
	_comprueba("deja %d siluetas" % cuantas, cuantas >= 4 and cuantas <= 6)
	_comprueba("no se sale de la pantalla (se aparta %.2f del centro)" % desvio, desvio < 0.42)
	_comprueba("ya no es intocable y la camara lo sigue a el", not j.intocable and j.camara.objetivo == j and j.repertorio.en_marcha() == null)
	await _foto("05_ha_llegado")
	await _espera(50)
	_comprueba("las siluetas se borran", _hay(PenduloSiluetas) == 0)
	_comprueba("recarga de diez segundos", t.recarga > 8.0 and t.recarga < 10.0)
	# anda normal despues
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 4)
	var p0 := j.global_position
	await _espera(50)
	_comprueba("despues anda como siempre (%.1f m)" % p0.distance_to(j.global_position), p0.distance_to(j.global_position) > 2.0 and not j._atras)
	# la marca: solo en modo fruta y con esta fruta
	await _espera(20)
	_toca(1, juego.botonera.caja_selector().position + Vector2(40, 38), true)
	await _espera(2)
	_toca(1, juego.botonera.caja_selector().position + Vector2(40, 38), false)
	await _espera(12)
	_comprueba("en modo fisico no hay marca", j.repertorio.modo == Repertorio.Modo.FISICO and _marca() == null)
	_toca(1, juego.botonera.caja_selector().position + Vector2(200, 38), true)
	await _espera(2)
	_toca(1, juego.botonera.caja_selector().position + Vector2(200, 38), false)
	await _espera(3)
	_comprueba("en modo fruta vuelve", _marca() != null)
	_toca(0, joy, false)
	# menos vida entonces que ahora: no la pierde
	j.vida = 30.0
	await _espera(4)
	j.vida = 90.0
	for k in 176:
		await _espera(1)
	t.recarga = 0.0
	var antes := j.vida
	await _pulsa(2)
	await _espera(30)
	_comprueba("si tenia menos vida, se queda la de ahora (%.0f)" % j.vida, j.vida >= antes)
	# una barrera ajena protege al del camino
	cerca.vida = 80.0
	cerca.global_position = j.global_position + Vector3(0.0, 0.0, -1.1)
	var m := _muro(j.global_position.z - 0.6, cerca)
	t.recarga = 0.0
	await _espera(20)
	await _pulsa(2)
	await _espera(30)
	_comprueba("una barrera lo protege", is_equal_approx(cerca.vida, 80.0) and m.paradas == 1)
	m.queue_free()
	await _come("geoda")
	await _espera(15)
	_comprueba("con otra fruta no queda marca ni nada", _marca() == null and _hay(PenduloSiluetas) == 0 and not j.intocable)
