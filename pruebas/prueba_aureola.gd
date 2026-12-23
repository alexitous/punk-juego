extends "res://pruebas/base_eclipse.gd"
## Aureola: disco delante, hacia el rival, 3 s como mucho. Para los golpes y los disparos de frente y devuelve 10 a quien los manda; por detras no.


func _despierta(e: Enemigo, donde: Vector3) -> void:
	_pon(e, donde)
	e.vida = e.vida_maxima
	e.despierto = true
	e._hace = Enemigo.Hace.ESPERA
	e._pausa = 0.0


func _corre() -> void:
	await _prepara()
	var t: TecnicaAureola = j.repertorio.fruta[2]
	var peg := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -1.3), true)
	await _espera(2)
	# un golpe cuerpo a cuerpo: se queda en el disco y vuelve
	_despierta(peg, Vector3(0.0, 0, -1.3))
	_toca(1, b.centro(2), true)
	await _espera(5)
	await _foto("1_nace")
	_comprueba("al pulsar hay una barrera", get_tree().get_nodes_in_group(Barrera.GRUPO).size() == 1 and t.activa)
	var s := t.escudo
	var k := 0
	while s.paradas == 0 and k < 120:
		await _espera(1)
		k += 1
	await _espera(3)
	await _foto("2_para")
	k = 0
	while is_instance_valid(s) and s.devueltos == 0 and k < 30:
		await _espera(1)
		k += 1
	await _espera(2)
	await _foto("3_devuelve")
	await _espera(10)
	_comprueba("para el golpe (%.0f de vida) y devuelve 10 (%.0f)" % [j.vida, peg.vida], j.vida == 100.0 and s.paradas >= 1 and is_equal_approx(80.0 - peg.vida, 10.0))
	# otra a la vez, no
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	# se acaba sola
	_lejos(peg)
	peg.despierto = false
	k = 0
	while t.activa and k < 200:
		await _espera(1)
		k += 1
	_comprueba("se acaba sola a los 3 s (%.2f) y recarga 9 (%.1f)" % [t._t, t.recarga], absf(t._t - 3.0) < 0.05 and t.recarga > 8.9)
	_toca(1, b.centro(2), false)
	await _espera(4)
	await _foto("4_se_cierra")
	await _espera(40)
	_comprueba("no queda nada %s" % [_restos().filter(func(n: String) -> bool: return n != "eclipse_rayos.gd")], _libre() and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	# un disparo
	var lan := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(1.5, 0, -7.5), true)
	await _espera(2)
	_despierta(lan, Vector3(1.5, 0, -7.5))
	t.recarga = 0.0
	j.vida = 100.0
	_toca(1, b.centro(2), true)
	await _espera(3)
	s = t.escudo
	k = 0
	while is_instance_valid(s) and s.devueltos == 0 and k < 170:
		await _espera(1)
		k += 1
	await _espera(2)
	await _foto("5_disparo_devuelto")
	await _espera(10)
	_comprueba("para el disparo (%.0f) y le devuelve 10 a quien lo tiro (%.0f)" % [j.vida, lan.vida], j.vida == 100.0 and is_equal_approx(80.0 - lan.vida, 10.0))
	var d := lan.global_position - j.global_position
	_comprueba("mira siempre hacia el rival (%.2f)" % absf(angle_difference(s.angulo, atan2(d.x, d.z))), absf(angle_difference(s.angulo, atan2(d.x, d.z))) < 0.1)
	_toca(1, b.centro(2), false)
	await _espera(2)
	_comprueba("si se suelta antes, recarga menos (%.1f)" % t.recarga, t.recarga > 3.6 and t.recarga < 9.0)
	await _espera(60)
	# por detras no protege
	lan.despierto = false
	_pon(lan, j.global_position + Vector3(0.0, 0, -6.0))
	j.seleccion.elegido = lan
	_despierta(peg, j.global_position + Vector3(0.0, 0, 1.3))
	t.recarga = 0.0
	j.vida = 100.0
	_toca(1, b.centro(2), true)
	k = 0
	while j.vida >= 100.0 and k < 150:
		await _espera(1)
		k += 1
	await _foto("6_por_detras")
	_comprueba("por detras no protege (%.0f)" % j.vida, j.vida < 100.0)
	_toca(1, b.centro(2), false)
	j.seleccion.elegido = null
	peg.despierto = false
	_lejos(peg)
	await _espera(60)
	# soltar nada mas pulsar y perder el foco
	t.recarga = 0.0
	await _toque(2, 1)
	await _espera(30)
	_comprueba("soltar enseguida no deja nada", _libre() and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	t.recarga = 0.0
	_toca(1, b.centro(2), true)
	await _espera(20)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(40)
	_comprueba("al perder el foco termina", not t.activa and _libre() and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	_toca(1, b.centro(2), false)
	await _espera(150)
	_comprueba("no queda ningun nodo %s" % [_restos()], _restos().is_empty())
