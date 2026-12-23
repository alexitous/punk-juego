extends "res://pruebas/verbena_comun.gd"
## Globos: altura, ir de lado, un golpe pincha uno y baja, sin globos cae sentado, soltar, quedarse demasiado, caer encima de alguien y limpieza.


func _corre() -> void:
	await _prepara()
	var t: TecnicaGlobos = j.repertorio.fruta[2]
	_comprueba("el hueco esta abierto", t.lista and t.id == "globos")
	var e := _blanco(0.8, 2.5)
	await _espera(5)
	await _mira(0.45, 0.10, 4.2)
	_baja(2)
	await _espera(16)
	await _foto("1_se_hinchan")
	_comprueba("mientras se hinchan sigue en el suelo", j.global_position.y < 0.05 and j.repertorio.en_marcha() == t)
	await _espera(75)
	await _foto("2_sube")
	_baja(0, 2)
	await _espera(1)
	_sube(0, 2)
	_comprueba("colgado no puede hacer otra cosa", j.repertorio.en_marcha() == t)
	await _espera(70)
	_comprueba("sube hasta cuatro metros (%.2f)" % j.global_position.y, absf(j.global_position.y - 4.0) < 0.35)
	await _foto("3_arriba")
	# el pegador no lo alcanza
	var v := j.vida
	e.despierto = true
	await _espera(60)
	_comprueba("ahi no llegan los golpes", j.vida == v)
	# de lado
	var x := j.global_position
	await _joystick(Vector2(90, 0))
	await _espera(40)
	await _joystick(Vector2.ZERO)
	_comprueba("va de lado (%.2f m en 0,7 s)" % x.distance_to(j.global_position), x.distance_to(j.global_position) > 1.0 and j.global_position.y > 3.4)
	e.despierto = false
	# cada golpe pincha uno
	var antes := j.global_position.y
	j.recibe(1.0, Vector3.BACK, 1.0)
	await _espera(3)
	await _foto("4_pinchan_uno")
	_comprueba("un golpe pincha uno: quedan %d" % t.racimo.quedan, t.racimo.quedan == 4)
	await _espera(40)
	_comprueba("y baja (%.2f a %.2f)" % [antes, j.global_position.y], j.global_position.y < antes - 0.4)
	for k in 3:
		j.recibe(1.0, Vector3.BACK, 1.0)
		await _espera(20)
	_comprueba("queda uno y va bajo (%.2f)" % j.global_position.y, t.racimo.quedan == 1 and j.global_position.y < 2.4)
	await _foto("5_queda_uno")
	j.recibe(1.0, Vector3.BACK, 1.0)
	var y := j.global_position.y
	await _espera(12)
	await _foto("6_se_da_cuenta")
	_comprueba("sin globos se queda un instante en el aire", absf(j.global_position.y - y) < 0.1 and t.racimo == null)
	var k := 0
	while not j.is_on_floor() and k < 120:
		await _espera(1)
		k += 1
	await _espera(5)
	await _foto("7_cae_sentado")
	_comprueba("y cae sentado, sin poder hacer nada", _postura_de(j) == VerbenaCuerpo.SENTADO and not j.puede_actuar() and j.repertorio.en_marcha() == t)
	await _espera(70)
	_sube(2)
	_comprueba("a los 0,8 s se levanta y queda en recarga (%.1f)" % t.recarga, t.recarga > 3.0 and t.espera == 7.0 and j.repertorio.en_marcha() == null)
	await _espera(60)
	_comprueba("no queda nada", _limpio() and _restos().is_empty())
	# soltar en el aire: cae de pie y los globos se van
	_coloca()
	e.global_position = Vector3(0, 0, 60)
	t.recarga = 0.0
	_baja(2)
	await _espera(110)
	_sube(2)
	await _espera(10)
	await _foto("8_los_suelta")
	_comprueba("al soltar, los globos se van y el cae", _restos().any(func(n: Node) -> bool: return n is VerbenaRacimo and n.suelto) and j.global_position.y > 0.5)
	await _espera(60)
	_comprueba("de pie y sin perder el tiempo", j.puede_actuar() and j.repertorio.en_marcha() == null and j.global_position.y < 0.05)
	await _espera(120)
	_comprueba("no queda nada", _limpio() and _restos().is_empty())
	# encima de alguien
	_coloca()
	e.global_position = Vector3(0.2, 0.0, 0.3)
	e.vida = 80.0
	e._modelo.scale = Vector3.ONE
	t.recarga = 0.0
	_baja(2)
	await _espera(120)
	e.global_position = Vector3(j.global_position.x + 0.2, 0.0, j.global_position.z + 0.2)
	_sube(2)
	k = 0
	while t.planchados == 0 and k < 120:
		await _espera(1)
		k += 1
	await _espera(2)
	await _foto("9_encima")
	_comprueba("si cae encima de un rival, 4 de dano (%.0f), lo plancha y se queda sentado encima" % (80.0 - e.vida), e.vida == 76.0 and e._modelo.scale.y < 0.4 and _postura_de(j) == VerbenaCuerpo.SENTADO)
	await _espera(30)
	_comprueba("poco rato: a el no le ha dolido", j.puede_actuar() and j.repertorio.en_marcha() == null)
	await _espera(120)
	_comprueba("que luego recupera su talla", e._modelo.scale.is_equal_approx(Vector3.ONE))
	# demasiado rato: se pinchan solos
	_coloca()
	e.global_position = Vector3(0, 0, 60)
	t.recarga = 0.0
	_baja(2)
	await _espera(3)
	k = 3
	while t.racimo != null and k < 700:
		await _espera(1)
		k += 1
	_comprueba("a los %.1f s se han pinchado solos" % (k / 60.0), k > 60 * 7 and k < 60 * 9)
	await _espera(200)
	_sube(2)
	await _espera(30)
	_comprueba("no queda nada", _limpio() and _restos().is_empty())
	# soltar nada mas pulsar y cambiar de fruta en pleno vuelo
	t.recarga = 0.0
	_baja(2)
	_sube(2)
	await _espera(90)
	_comprueba("soltar nada mas pulsar no rompe nada", _limpio() and _restos().size() <= 1)
	t.recarga = 0.0
	_baja(2)
	await _espera(100)
	j.repertorio.come("panal")
	await _espera(200)
	_comprueba("si le cambian la fruta en el aire, queda limpio", _limpio() and _restos().is_empty() and j.global_position.y < 0.05 and j.golpeado.get_connections().is_empty())
