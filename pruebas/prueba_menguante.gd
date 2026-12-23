extends "res://pruebas/base_eclipse.gd"
## Menguante: media luna que sale 10 m y vuelve: 16 a la ida y 16 a la vuelta a todos los que pilla. Una barrera la devuelve.


func _corre() -> void:
	await _prepara()
	var l := _quietos([Vector3(0.0, 0, -4.0), Vector3(1.4, 0, -7.5), Vector3(-3.2, 0, -6.0), Vector3(0.2, 0, -13.5)])
	for e in l:
		e.aplomo = 0.0
	await _espera(40)
	var t: TecnicaMenguante = j.repertorio.fruta[1]
	_toca(1, b.centro(1), true)
	await _espera(7)
	await _foto("1_nace")
	_toca(1, b.centro(1), false)
	await _espera(9)
	await _foto("2_sale")
	await _espera(6)
	await _foto("3_lejos")
	var k := 0
	while is_instance_valid(t.luna) and t.luna.fase < EclipseLuna.Fase.VUELVE and k < 90:
		await _espera(1)
		k += 1
	print("PERDIDO ", _perdido(l))
	_comprueba("a la ida, 16 a los dos de en medio (tambien al que roza); nada a 3,2 m a un lado ni a 13,5 m", _perdido(l) == [16.0, 16.0, 0.0, 0.0])
	var lejos := t.luna.global_position.distance_to(j.global_position)
	_comprueba("llega a %.1f m" % lejos, absf(lejos - 10.4) < 0.6)
	_comprueba("mientras vuela se puede hacer otra cosa", not t.activa)
	await _espera(10)
	await _foto("4_vuelve")
	await _espera(12)
	await _foto("5_vuelve")
	await _espera(40)
	print("PERDIDO ", _perdido(l))
	_comprueba("a la vuelta, otros 16", _perdido(l) == [32.0, 32.0, 0.0, 0.0])
	_comprueba("recarga 5 s (%.1f) y no deja lanzarla otra vez" % t.recarga, t.recarga > 2.5 and not t.puede())
	await _espera(100)
	_comprueba("no queda nada puesto ni nodos %s" % [_restos().filter(func(n: String) -> bool: return n != "eclipse_rayos.gd")], _libre() and not is_instance_valid(t.luna))
	# vuelve a donde este, aunque ande
	_sana(l)
	for e in l:
		_lejos(e)
	t.recarga = 0.0
	await _toque(1)
	await _espera(20)
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(110, 0), 5)
	var cerca := 99.0
	k = 0
	while is_instance_valid(t.luna) and k < 200:
		cerca = minf(cerca, EclipseComun.llano(t.luna.global_position - j.global_position).length())
		await _espera(1)
		k += 1
	_toca(0, joy + Vector2(110, 0), false)
	_comprueba("vuelve a su mano aunque se mueva (a %.2f m, en %.1f s)" % [cerca, k / 60.0], cerca < 1.0 and k < 150)
	await _espera(40)
	# barrera: rebota y no hiere al de dentro ni al de detras
	juego.camara.guinada = 0.0
	var p := j.global_position
	_pon(l[0], p + Vector3(0.0, 0, -5.5))
	_pon(l[1], p + Vector3(0.3, 0, -9.0))
	_pon(l[2], p + Vector3(0.6, 0, -2.0))
	var m := Domo.new()
	m.duenno = l[0]
	juego.add_child(m)
	await _espera(30)
	j.seleccion.elegido = l[0]
	t.recarga = 0.0
	await _toque(1)
	await _espera(16)
	await _foto("6_barrera")
	await _espera(60)
	_comprueba("una barrera la devuelve: %s, %d parada" % [_perdido(l), m.paradas], _perdido(l) == [0.0, 0.0, 32.0, 0.0] and m.paradas == 1)
	m.deshace()
	j.seleccion.elegido = null
	# una pared tambien
	_sana(l)
	_lejos(l[0])
	_lejos(l[2])
	_pon(l[1], p + Vector3(0.0, 0, -7.0))
	var pared := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(6, 4, 0.4)
	pared.add_child(forma)
	pared.position = p + Vector3(0, 1.5, -4.5)
	juego.add_child(pared)
	await _espera(60)
	t.recarga = 0.0
	await _toque(1)
	var hondo := 0.0
	for q in 80:
		await _espera(1)
		if is_instance_valid(t.luna):
			hondo = minf(hondo, t.luna.global_position.z - p.z)
	_comprueba("una pared tambien (llega a %.1f m)" % -hondo, hondo > -4.4 and l[1].vida == 80.0)
	pared.queue_free()
	# no se lanza otra en los primeros momentos, y cambiar de fruta con ella en el aire no deja nada
	t.recarga = 0.0
	await _toque(1)
	await _toque(0)
	_comprueba("mientras la lanza no sale otra", j.repertorio.en_marcha() == t)
	await _espera(26)
	t = null
	_comprueba("se cambia de fruta con la luna en el aire", j.come("panal"))
	await _espera(200)
	_comprueba("y no queda nada %s" % [_restos()], _restos().is_empty() and _libre())
