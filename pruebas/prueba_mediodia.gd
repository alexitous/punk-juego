extends "res://pruebas/base_eclipse.gd"
## Mediodia: se apunta y se suelta; el sol baja y hace 34 en 4 m, y deja el suelo ardiendo 4 s: 3 cada medio segundo. Una barrera lo para.


func _corre() -> void:
	await _prepara()
	var l := _quietos([Vector3(0.0, 0, -7.0), Vector3(3.4, 0, -7.6), Vector3(-5.2, 0, -8.0)])
	for e in l:
		e.aplomo = 0.0
	await _espera(40)
	var t: TecnicaMediodia = j.repertorio.fruta[3]
	_toca(1, b.centro(3), true)
	await _espera(30)
	await _foto("1_apunta")
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("apuntando no se lanza otra", j.repertorio.en_marcha() == t)
	_toca(1, b.centro(3), false)
	await _espera(22)
	await _foto("2_baja")
	await _espera(8)
	await _foto("3_baja")
	var k := 0
	while is_instance_valid(t.sol) and t.sol.fase == EclipseSol.Fase.BAJA and k < 60:
		await _espera(1)
		k += 1
	await _espera(2)
	await _foto("4_golpe")
	_comprueba("34 a los que estan a menos de 4 m y nada al de 5,2: %s" % [_perdido(l)], _perdido(l) == [34.0, 34.0, 0.0])
	await _espera(8)
	await _foto("5_golpe")
	await _espera(22)
	await _foto("6_ocaso")
	await _espera(40)
	await _foto("7_arde")
	_pon(l[2], t.sol.global_position + Vector3(-3.0, 0, 0.5))
	k = 0
	while is_instance_valid(t.sol) and k < 300:
		await _espera(1)
		k += 1
		if is_instance_valid(t.sol) and absf(t.sol._t - 3.85) < 0.009:
			await _foto("8_se_apaga")
	print("PERDIDO ", _perdido(l))
	_comprueba("el suelo quema 3 cada medio segundo, 24 en total (%.0f), y tambien a quien entra despues (%.0f)" % [80.0 - l[0].vida - 34.0, 80.0 - l[2].vida], is_equal_approx(80.0 - l[0].vida, 58.0) and l[2].vida < 72.0 and fmod(80.0 - l[2].vida, 3.0) == 0.0)
	_comprueba("recarga 10 s (%.1f) y queda libre" % t.recarga, t.recarga > 4.5 and _libre())
	# toque corto: al blanco. Con una barrera, ni golpe ni fuego
	_sana(l)
	_lejos(l[1])
	_lejos(l[2])
	_pon(l[0], j.global_position + Vector3(0, 0, -6.0))
	var m := Domo.new()
	m.duenno = l[0]
	juego.add_child(m)
	juego.camara.guinada = 0.0
	await _espera(30)
	t.recarga = 0.0
	await _toque(3)
	await _espera(34)
	await _foto("9_barrera")
	await _espera(120)
	_comprueba("una barrera lo para (%d) y no arde nada" % m.paradas, l[0].vida == 80.0 and m.paradas == 1 and not is_instance_valid(t.sol))
	m.deshace()
	await _espera(40)
	# el de al lado de una barrera ajena no se libra, y el de dentro si
	_pon(l[1], j.global_position + Vector3(0.0, 0, -9.5))
	m = Domo.new()
	m.duenno = l[1]
	juego.add_child(m)
	j.seleccion.elegido = l[0]
	await _espera(10)
	t.recarga = 0.0
	await _toque(3)
	await _espera(60)
	_comprueba("al de dentro de un domo no le llega (%s)" % [_perdido(l)], l[1].vida == 80.0 and l[0].vida <= 46.0)
	m.deshace()
	j.seleccion.elegido = null
	await _espera(330)
	_comprueba("no queda ningun nodo %s" % [_restos()], _restos().is_empty() and _libre())
	# perder el foco apuntando
	t.recarga = 0.0
	_toca(1, b.centro(3), true)
	await _espera(20)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(60)
	_comprueba("al perder el foco lo suelta y termina", not t.activa and _libre())
	_toca(1, b.centro(3), false)
	await _espera(10)
	t = null
	_comprueba("se cambia de fruta con el suelo ardiendo", j.come("panal"))
	await _espera(330)
	_comprueba("y se apaga solo %s" % [_restos()], _restos().is_empty())
