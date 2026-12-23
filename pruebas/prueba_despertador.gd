extends "res://pruebas/base_siesta.gd"
## Despertador: se apunta, anda solo dos segundos hacia el rival, tiembla y hace 14 en 3 m con 0,8 s de aturdimiento.


func _corre() -> void:
	var j := await _prepara()
	var t: TecnicaDespertador = j.repertorio.actuales()[4]
	var boton: Vector2 = juego.botonera.centro(4)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.26
	j.rumbo = PI
	var p := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p + Vector3(0.0, 0, -6.5), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, p + Vector3(-1.8, 0, -7.4), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, p + Vector3(4.6, 0, -6.5), false)
	juego.seleccion.elegido = a
	await _espera(20)
	_toca(1, boton, true)
	await _espera(26)
	await _foto("1_apunta")
	_comprueba("apunta con su aro", j.repertorio.en_marcha() == t and _cuantas("Apunte") == 1)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("apuntando no se lanza otra", _cuantas("SiestaAlmohadon") == 0)
	_toca(1, boton, false)
	await _espera(3)
	_comprueba("sale el despertador", _cuantas("SiestaReloj") == 1 and _cuantas("Apunte") == 0)
	var r := t.reloj
	var z := r.global_position
	await _espera(25)
	await _foto("2_anda")
	await _espera(12)
	_comprueba("queda libre mientras el reloj anda", j.repertorio.en_marcha() == null and is_nan(j.apunta))
	await _espera(40)
	await _foto("3_llega")
	_comprueba("anda solo hacia el (%.1f m) y todavia no hiere" % z.distance_to(r.global_position), z.distance_to(r.global_position) > 3.0 and is_equal_approx(a.vida, 80.0))
	var sono := -1
	for k in 120:
		await _espera(1)
		if k == 44:
			await _foto("4_tiembla")
		if a.vida < 80.0:
			sono = k + 80
			break
	var enem := 0
	await _espera(2)
	await _foto("5_timbrazo")
	await _espera(6)
	await _foto("6_timbrazo_2")
	_comprueba("suena a los %.2f s de soltarlo" % (sono / 60.0), sono > 134 and sono < 152)
	_comprueba("14 a los que estan cerca (%.0f y %.0f)" % [80.0 - a.vida, 80.0 - b.vida], is_equal_approx(a.vida, 66.0) and is_equal_approx(b.vida, 66.0))
	_comprueba("al que esta a mas de 3 m, nada (%.0f)" % (80.0 - c.vida), is_equal_approx(c.vida, 80.0))
	for k in 80:
		if a._hace == Enemigo.Hace.AGUANTA:
			enem += 1
		await _espera(1)
	_comprueba("aturdido 0,8 s (%.2f)" % ((enem + 8) / 60.0), enem + 8 > 42 and enem + 8 < 56)
	await _espera(60)
	_comprueba("no queda nada", _nada())
	# toque corto: va derecho al rival
	_aparta([a, b, c])
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = p + Vector3(1.0, 0, -4.0)
	juego.seleccion.elegido = a
	await _espera(10)
	await _pulsa(4, 2)
	await _espera(60)
	_comprueba("con un toque corto va a por el (a %.1f m)" % _lejos(t.reloj, a), _lejos(t.reloj, a) < 1.4)
	await _espera(200)
	_comprueba("y le da", is_equal_approx(a.vida, 66.0))
	# una barrera protege
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = p + Vector3(0.0, 0, -6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(4, 2)
	await _espera(220)
	_comprueba("una barrera lo para (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	# sin nadie, al frente; y al perder el foco sale y no se queda a medias
	_aparta([a, b, c])
	juego.seleccion.elegido = null
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(50)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(40)
	_comprueba("al perder el foco sale y queda libre", j.repertorio.en_marcha() == null and is_nan(j.apunta) and _cuantas("Apunte") == 0 and _cuantas("SiestaReloj") == 1)
	await _espera(240)
	_comprueba("y no queda nada al final", _nada())
