extends "res://pruebas/base_siesta.gd"
## Manta: cura 5 por segundo, recibe el 60 %, no se mueve, y al tercer golpe se le cae.


func _corre() -> void:
	var j := await _prepara()
	var t: TecnicaManta = j.repertorio.actuales()[2]
	j.regenera = 0.0
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.2
	j.rumbo = 0.35
	j.vida = 40.0
	await _espera(10)
	var boton: Vector2 = juego.botonera.centro(2)
	var p := j.global_position
	_toca(1, boton, true)
	await _espera(8)
	await _foto("1_se_tapa")
	_comprueba("tapado: recibe el 60 %", is_equal_approx(j.encaja, 0.6) and _cuantas("SiestaManta") == 1 and j.repertorio.en_marcha() == t)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -98), 4)
	await _espera(108)
	await _foto("2_duerme")
	_comprueba("cura 5 por segundo (en 2 s, %.1f)" % (j.vida - 40.0), absf(j.vida - 40.0 - 10.0) < 0.7)
	_comprueba("no se mueve aunque empuje el joystick (%.2f m)" % j.global_position.distance_to(p), j.global_position.distance_to(p) < 0.02)
	_toca(0, joy + Vector2(0, -98), false)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("tapado no da almohadazos", _cuantas("SiestaAlmohadon") == 0)
	for k in 3:
		var v := j.vida
		j.recibe(10.0, Vector3(0, 0, 1), 6.0)
		_comprueba("golpe %d: de 10 pierde 6 (%.1f)" % [k + 1, v - j.vida], absf(v - j.vida - 6.0) < 0.1)
		await _espera(6)
		await _foto("3_golpe_%d" % (k + 1))
		if k < 2:
			_comprueba("sigue tapado y sin moverse", j.repertorio.en_marcha() == t and _cuantas("SiestaManta") == 1 and j.global_position.distance_to(p) < 0.03)
		await _espera(20)
	_comprueba("al tercero se le cae y recibe entero", is_equal_approx(j.encaja, 1.0) and j.repertorio.en_marcha() == null and j._aire_meta == 0.0)
	_comprueba("y tarda mas en volver a taparse (%.1f)" % t.recarga, t.recarga > 6.0)
	_toca(1, boton, false)
	await _foto("4_en_el_suelo")
	await _espera(200)
	_comprueba("no queda nada", _nada())
	# soltarla: se levanta
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(40)
	_toca(1, boton, false)
	await _espera(20)
	_comprueba("al soltar se levanta (recarga %.1f)" % t.recarga, j.repertorio.en_marcha() == null and is_equal_approx(j.encaja, 1.0) and t.recarga > 3.0 and t.recarga <= 4.0)
	await _espera(120)
	# soltar nada mas pulsar
	t.recarga = 0.0
	await _pulsa(2, 1)
	await _espera(30)
	_comprueba("soltar nada mas pulsar no rompe nada", j.repertorio.en_marcha() == null and is_equal_approx(j.encaja, 1.0) and j._aire_meta == 0.0)
	# perder el foco
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(20)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(30)
	_comprueba("al perder el foco no se queda tapado", j.repertorio.en_marcha() == null and is_equal_approx(j.encaja, 1.0))
	# lo aturden: se destapa
	t.recarga = 0.0
	await _espera(100)
	_toca(1, boton, true)
	await _espera(20)
	j.aturde(0.5)
	await _espera(40)
	_toca(1, boton, false)
	_comprueba("si lo aturden se destapa", j.repertorio.en_marcha() == null and is_equal_approx(j.encaja, 1.0) and j._aire_meta == 0.0)
	await _espera(200)
	_comprueba("y no queda nada al final", _nada())
