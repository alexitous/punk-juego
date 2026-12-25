extends "res://pruebas/base_frutas2.gd"
## Concha: dentro nada le hace dano; cada golpe lo manda seis metros rodando, rebota en las paredes y atropella. Si rueda mucho sale mareado.


func _corre() -> void:
	await _prepara("caracol", 12.0)
	var t := _t(2) as TecnicaConcha
	await _limpio(12.0)
	juego.botonera._pulsa(2)
	await _espera(30)
	_comprueba("dentro no se le ve y es una barrera", not j._modelo.visible and is_instance_valid(t.concha) and t.concha.bloquea())
	var v := j.vida
	j.recibe(30.0, Vector3(1, 0, 0), 4.0)
	await _espera(100)
	_comprueba("un golpe de 30 no le quita nada (%.0f) y lo manda %.1f m" % [j.vida, j.global_position.x], j.vida >= v and j.global_position.x > 5.0 and j.global_position.x < 7.0 and absf(j.global_position.z) < 0.3)
	# lo que pregunta por barreras da en la concha, y tambien la manda rodando
	var z := j.global_position
	Barrera.detiene(get_tree(), j.pecho() + Vector3(0, 0, -4), j.pecho(), 0.1, a)
	await _espera(60)
	_comprueba("lo que da en la concha tambien (%.1f m hacia atras)" % (j.global_position.z - z.z), j.global_position.z - z.z > 4.5)
	var solto := await _hasta(func() -> bool: return not t.activa, 200)
	_comprueba("a los cuatro segundos sale, y mareado de tanto rodar (%.1f m)" % t.rodado, solto >= 0 and t.rodado > TecnicaConcha.MAREA and not j.puede_actuar())
	juego.botonera._suelta(2)
	await _espera(80)
	_comprueba("se le pasa, y no le queda nada puesto: %s" % _puesto(), j.puede_actuar() and _puesto() == "" and j._modelo.visible)
	# atropella
	await _limpio(4.0)
	juego.botonera._pulsa(2)
	await _espera(30)
	j.recibe(5.0, Vector3(0, 0, -1), 2.0)
	await _espera(60)
	juego.botonera._suelta(2)
	_comprueba("si rueda por encima de alguien, 5 (%.0f)" % (90.0 - a.vida), is_equal_approx(a.vida, 85.0))
	await _espera(80)
	# contra una pared
	await _limpio(40.0)
	var muro := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(1, 4, 8)
	muro.add_child(forma)
	muro.position = Vector3(4.0, 2.0, 0)
	juego.add_child(muro)
	await _espera(5)
	juego.botonera._pulsa(2)
	await _espera(25)
	j.recibe(5.0, Vector3(1, 0, 0), 2.0)
	var tope := 0.0
	for k in 90:
		tope = maxf(tope, j.global_position.x)
		await _espera(1)
	juego.botonera._suelta(2)
	_comprueba("rebota en la pared (llega a %.1f y acaba en %.1f)" % [tope, j.global_position.x], tope > 2.0 and tope < 3.6 and j.global_position.x < tope - 1.0)
	muro.queue_free()
	await _espera(90)
	# quieto dentro no se mueve aunque se toque el joystick
	await _limpio(40.0)
	juego.botonera._pulsa(2)
	_joystick(Vector2(0, -1))
	await _espera(60)
	_joystick(Vector2.ZERO)
	juego.botonera._suelta(2)
	_comprueba("dentro no anda (%.2f m)" % Comun.llano(j.global_position).length(), Comun.llano(j.global_position).length() < 0.8)
	await _espera(60)
	await _nada_raro(2, 0)
	await _final(2, 30, 200)
