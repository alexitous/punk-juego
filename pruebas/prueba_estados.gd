extends "res://pruebas/base_prueba.gd"
## Lo que comparten todas las frutas: lista para elegirlas, estados de los personajes, senuelos, proyectiles, aros y poses.


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _espera(20)
	# lista de frutas
	_toca(1, b.caja_fruta().get_center(), true)
	await _espera(2)
	_toca(1, b.caja_fruta().get_center(), false)
	await _espera(2)
	await _foto("1_lista")
	var ult: Rect2 = b.caja_opcion(Frutas.TODAS.size() - 1)
	_comprueba("la lista cabe en la pantalla", ult.end.y < b.size.y and range(3).all(func(k: int) -> bool: return b.caja_opcion(k).end.x < b.size.x))
	for id: String in Frutas.TODAS:
		_comprueba("%s tiene cinco habilidades" % id, Frutas.tecnicas(id).size() == 5)
	var i := Frutas.TODAS.find("geoda")
	_toca(1, b.caja_opcion(i).get_center(), true)
	await _espera(2)
	_toca(1, b.caja_opcion(i).get_center(), false)
	await _espera(2)
	_comprueba("tocar una la elige y cierra la lista", j.repertorio.id_fruta == "geoda" and not b._abierta)
	# enemigos: andar, frenar, congelar
	for e: Enemigo in juego.enemigos:
		e.despierto = false
		e.global_position = Vector3(0, 0, 60)
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -9))
	await _espera(40)
	var z := e.global_position.z
	await _espera(30)
	var normal := e.global_position.z - z
	z = e.global_position.z
	for k in 30:
		e.frena(0.4, 0.1)
		await _espera(1)
	var frenado := e.global_position.z - z
	_comprueba("frena al 40 %% (%.2f -> %.2f m en medio segundo)" % [normal, frenado], frenado > normal * 0.3 and frenado < normal * 0.5)
	e.tempo = 0.25
	z = e.global_position.z
	await _espera(30)
	var lento := e.global_position.z - z
	_comprueba("a camara lenta avanza la cuarta parte (%.2f m)" % lento, lento > normal * 0.15 and lento < normal * 0.35)
	e.tempo = 0.0
	z = e.global_position.z
	await _espera(30)
	_comprueba("congelado no se mueve", absf(e.global_position.z - z) < 0.001)
	e.tempo = 1.0
	# aturdir y elevar
	e.aturde(1.2)
	await _espera(10)
	z = e.global_position.z
	e.recibe(5.0, Vector3.BACK, 0.0)
	await _espera(55)
	_comprueba("aturdido 1,2 s aunque le peguen", absf(e.global_position.z - z) < 0.02)
	e.eleva(6.0)
	var alto := 0.0
	for k in 60:
		await _espera(1)
		alto = maxf(alto, e.global_position.y)
	_comprueba("eleva a 6 m/s: sube %.2f m y vuelve al suelo" % alto, alto > 0.7 and alto < 1.3 and e.global_position.y < 0.05)
	# esconderse
	await _espera(90)
	var v0 := j.vida
	j.oculto = true
	j.esconde(true)
	j.global_position = Vector3(7, 0, 0)
	j.reset_physics_interpolation()
	await _espera(200)
	await _foto("2_escondido")
	_comprueba("escondido: no lo sigue (a %.1f m) ni le pega" % e.global_position.distance_to(j.global_position), e.global_position.distance_to(j.global_position) > 4.0 and j.vida >= v0)
	j.oculto = false
	j.esconde(false)
	# senuelo
	var s := Luchador.new()
	s.vida_maxima = 30.0
	s.vida = 30.0
	juego.add_child(s)
	s.global_position = Vector3(-4, 0, -2)
	e.objetivo = s
	await _espera(300)
	_comprueba("el enemigo ataca al senuelo (le quedan %.0f)" % s.vida, s.vida < 30.0)
	s.queue_free()
	await _espera(3)
	_comprueba("sin senuelo vuelve al jugador", e.objetivo == j)
	# dano retenido
	e.retiene = true
	var ve := e.vida
	e.recibe(10.0, Vector3.BACK)
	e.recibe(7.0, Vector3.BACK)
	_comprueba("retiene el dano", e.vida == ve and is_equal_approx(e.retenido, 17.0))
	e.retiene = false
	# jugador: coraza, intocable, cura
	e.despierto = false
	j.vida = 60.0
	j.encaja = 0.3
	j.aplomo = 0.0
	j.recibe(10.0, Vector3.BACK, 5.0)
	_comprueba("con coraza pierde 3 y no se mueve", is_equal_approx(j.vida, 57.0) and j.empuje.length() < 0.01)
	j.intocable = true
	j.recibe(10.0, Vector3.BACK, 5.0)
	_comprueba("intocable", is_equal_approx(j.vida, 57.0))
	j.intocable = false
	j.encaja = 1.0
	j.aplomo = 1.0
	j.cura(20.0)
	_comprueba("se cura 20", is_equal_approx(j.vida, 77.0))
	# proyectil devuelto
	e.global_position = Vector3(j.global_position.x, 0, j.global_position.z - 6.0)
	e.vida = 80.0
	var p := Proyectil.new()
	p.de = e
	juego.add_child(p)
	p.global_position = j.pecho() + Vector3(0, 0, -2.0)
	p.velocidad = Vector3(0, 0, 11)
	p.tempo = 0.2
	await _espera(5)
	p.tempo = 1.0
	p.devuelve(j, e.pecho() - p.global_position)
	await _espera(50)
	_comprueba("un proyectil devuelto hiere a quien lo lanzo (%.0f)" % e.vida, e.vida < 80.0)
	# aro, humo y punteria
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.45
	e.global_position = Vector3(j.global_position.x + 1.0, 0, j.global_position.z - 5.0)
	var a := Apunte.crea(j, 2.6, Color(0.85, 0.35, 0.55), 14.0)
	await _espera(20)
	_comprueba("el aro va al blanco", a.blanco == e and a.punto().distance_to(e.global_position) < 0.4)
	Efectos.aro(juego, j.global_position, 3.0, Color(0.55, 0.30, 0.75), 0.6)
	Efectos.humo(juego, j.global_position + Vector3(-1.4, 0.3, 0.2), Color(0.75, 0.72, 0.70), 9, 0.26)
	await _espera(12)
	await _foto("3_efectos")
	a.queue_free()
	# poses y gestos nuevos
	juego.camara.guinada = j.rumbo + PI + 0.5
	juego.camara.cabeceo = 0.12
	juego.camara.distancia = 2.7
	for n in ["empuja", "alza", "invoca"]:
		j.postura(true, 0.0, n)
		await _espera(25)
		await _foto("4_" + n)
	j.postura(false)
	await _espera(20)
	for par in [["tira", 22], ["tira", 32], ["gancho", 6], ["planta", 25], ["planta", 45], ["mazazo", 14], ["mazazo", 24], ["mazazo", 32], ["rueda", 12], ["rueda", 24]]:
		j.gesto(par[0])
		await _espera(int(par[1] * 2))
		await _foto("5_%s_%d" % par)
		j.deja_gesto(par[0])
		await _espera(20)
