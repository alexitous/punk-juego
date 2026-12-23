extends "res://pruebas/base_prueba.gd"
## Centella: 9 m en 0,2 s hacia el joystick o al frente, 14 de dano cerca del camino, intocable, dos cargas; se para ante una barrera.


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _come("nimbo")
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
		e.reset_physics_interpolation()
	var t: TecnicaCentella = j.repertorio.fruta[2]
	var a := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0.5, 0, -4.5), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(3.2, 0, -5.0), false)
	juego.camara.guinada = 0.0
	await _espera(40)
	await _foto("1_antes")
	var p0 := j.global_position
	_toca(1, b.centro(2), true)
	var cuadros := 0
	var salto := 0.0
	var oculto := true
	var cam := juego.camara.lente.global_position as Vector3
	await _espera(1)
	while (t.activa or cuadros == 0) and cuadros < 40:
		if cuadros in [3, 7]:
			await _foto("2_rayo_%d" % cuadros)
		if t.activa:
			oculto = oculto and not j._modelo.visible and j.intocable
			j.recibe(10.0, Vector3.BACK)
		await _espera(1)
		cuadros += 1
	_toca(1, b.centro(2), false)
	_comprueba("recorre %.2f m en %.2f s" % [j.global_position.distance_to(p0), t._t], absf(j.global_position.distance_to(p0) - 9.0) < 0.15 and absf(t._t - 0.2) < 0.03)
	_comprueba("va al frente de la camara", j.global_position.z < p0.z - 8.5)
	_comprueba("en el camino es intocable y no se ve; despues si", oculto and j.vida == 100.0 and j._modelo.visible and not j.intocable)
	_comprueba("hiere a quien pilla (%.0f) y no al que esta a 3 m (%.0f)" % [a.vida, c.vida], a.vida == 66.0 and c.vida == 80.0)
	await _foto("3_llega")
	cam = juego.camara.lente.global_position
	for k in 30:
		await _espera(1)
		salto = maxf(salto, cam.distance_to(juego.camara.lente.global_position))
		cam = juego.camara.lente.global_position
		if k == 12:
			await _foto("4_quemado")
	_comprueba("la camara lo alcanza sin saltos (%.2f m por fotograma como mucho)" % salto, salto < 0.75)
	_comprueba("queda una carga y puede repetir", t.cargas == 1 and t.puede() and t.recarga > 0.0)
	await _espera(20)
	_comprueba("la quemadura se borra", juego.find_children("*", "Node3D", false, false).filter(func(n: Node) -> bool: return n is EstelaNimbo).is_empty())
	# hacia el joystick, a la derecha, y a continuacion la otra carga no queda
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(100, 0), 4)
	p0 = j.global_position
	_toca(1, b.centro(2), true)
	await _espera(2)
	_toca(1, b.centro(2), false)
	_toca(0, joy + Vector2(100, 0), false)
	await _espera(4)
	await _foto("5_de_lado")
	await _espera(14)
	_comprueba("hacia el joystick (%.1f a la derecha, %.1f de fondo)" % [j.global_position.x - p0.x, j.global_position.z - p0.z], j.global_position.x - p0.x > 8.0 and absf(j.global_position.z - p0.z) < 1.5)
	_comprueba("sin cargas no sale", t.cargas == 0 and not t.puede())
	p0 = j.global_position
	_toca(1, b.centro(2), true)
	await _espera(3)
	_toca(1, b.centro(2), false)
	await _espera(10)
	_comprueba("y no se mueve", j.global_position.distance_to(p0) < 0.3 and j._modelo.visible)
	var k := 0
	while t.cargas < 1 and k < 400:
		await _espera(1)
		k += 1
	var k2 := 0
	while t.cargas < 2 and k2 < 400:
		await _espera(1)
		k2 += 1
	_comprueba("la segunda tarda 4 s en volver (%.2f)" % (k2 / 60.0), absf(k2 / 60.0 - 4.0) < 0.1 and t.recarga == 0.0)
	# barrera
	juego.camara.guinada = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0.3, 0, -6.0)
	var m := Domo.new()
	m.duenno = a
	juego.add_child(m)
	await _espera(30)
	_toca(1, b.centro(2), true)
	await _espera(2)
	_toca(1, b.centro(2), false)
	await _espera(4)
	await _foto("6_barrera")
	await _espera(14)
	_comprueba("se para delante de una barrera (a %.2f m del centro)" % j.global_position.distance_to(a.global_position), j.global_position.distance_to(a.global_position) > 2.38 and j.global_position.distance_to(a.global_position) < 3.2 and a.vida == 80.0 and m.paradas == 1)
	m.deshace()
	await _espera(60)
	_comprueba("no queda nada puesto", j._modelo.visible and not j.intocable and j._aire_meta == 0.0 and j.repertorio.en_marcha() == null)
