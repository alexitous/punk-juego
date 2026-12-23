extends "res://pruebas/base_tinta.gd"
## Buceo: se hunde, nada deprisa sin que lo vean ni lo toquen, sale con una columna y nunca se queda escondido.


func _corre() -> void:
	await _empieza()
	var t: Tecnica = j.repertorio.fruta[2]
	var e := _blanco(1.0, 9.0)
	var lejos := _blanco(-2.9, 9.4)
	await _espera(5)
	_baja(2)
	await _espera(7)
	await _foto("1_se_hunde")
	await _espera(10)
	_comprueba("hundido: escondido, oculto e intocable", not j._modelo.visible and j.oculto and j.intocable)
	var v := j.vida
	j.recibe(10.0, Vector3.BACK)
	_comprueba("bajo el suelo no le hacen nada", j.vida == v)
	_baja(0, 2)
	await _espera(2)
	_sube(0, 2)
	_comprueba("no sale otra habilidad", j.repertorio.en_marcha() == t)
	await _joystick(Vector2(0, -90))
	await _espera(14)
	var p := j.global_position
	await _espera(24)
	var va := j.global_position.distance_to(p) / 0.4
	await _foto("2_nada")
	_comprueba("nada a 8,5 m/s (%.2f)" % va, absf(va - 8.5) < 0.15)
	while j.global_position.z > -8.2:
		await _espera(1)
	await _joystick(Vector2.ZERO)
	await _espera(6)
	await _foto("3_al_lado")
	_sube(2)
	await _espera(5)
	await _foto("4_columna")
	var usado: float = t._usado
	_comprueba("al soltar sale, a la vista y vulnerable", j._modelo.visible and not j.oculto and not j.intocable)
	var alto := 0.0
	var salto := 0.0
	for k in 62:
		await _espera(1)
		alto = maxf(alto, e.global_position.y)
		salto = maxf(salto, j.global_position.y)
		if k == 7:
			await _foto("5_salto")
		if k == 16:
			await _foto("6_cae")
	_comprueba("18 al de al lado (%.1f) y lo eleva %.2f m" % [80.0 - e.vida, alto], is_equal_approx(e.vida, 62.0) and alto > 0.45 and Tintero.manchado(e))
	_comprueba("al que esta a mas de 2,3 m, nada (a %.1f m)" % Tintero.en_plano(lejos.global_position, j.global_position), lejos.vida == 80.0)
	_comprueba("el salto sube %.2f m y acaba limpio en el suelo" % salto, salto > 0.8 and salto < 1.3 and _limpio() and j.global_position.y < 0.02)
	_comprueba("recarga segun lo usado (%.1f s -> %.1f)" % [usado, t.espera], t.espera > 2.5 and t.espera < 5.0)
	await _espera(70)
	_comprueba("sus restos se han borrado", _restos().is_empty())
	# enemigos despiertos no lo siguen
	_retira(e)
	_retira(lejos)
	_coloca()
	var s := _blanco(0.0, 4.5, true)
	await _espera(10)
	t.recarga = 0.0
	_baja(2)
	await _joystick(Vector2(-90, 0))
	await _espera(75)
	await _joystick(Vector2.ZERO)
	var d := Tintero.en_plano(s.global_position, j.global_position)
	await _espera(80)
	_comprueba("el enemigo no lo sigue (%.1f m y luego %.1f)" % [d, Tintero.en_plano(s.global_position, j.global_position)], Tintero.en_plano(s.global_position, j.global_position) > 5.0)
	# sin soltar: cuatro segundos y fuera
	var k := 0
	while not j._modelo.visible and k < 200:
		await _espera(1)
		k += 1
	_comprueba("a los cuatro segundos sale solo (%.2f)" % t._usado, absf(t._usado - 4.0) < 0.05)
	_comprueba("y la recarga es de seis (%.1f)" % t.espera, is_equal_approx(t.espera, 6.0))
	_sube(2)
	await _espera(60)
	_comprueba("limpio despues", _limpio())
	_retira(s)
	# soltar nada mas pulsar
	t.recarga = 0.0
	await _tap(2, 1)
	await _espera(75)
	_comprueba("un toque corto entra y sale; recarga de dos (%.1f)" % t.espera, _limpio() and t.espera < 2.1 and j.global_position.y < 0.02)
	# la aplicacion pierde el foco con el dedo puesto
	t.recarga = 0.0
	_baja(2)
	await _espera(40)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(70)
	_comprueba("al perder el foco sale y queda limpio", _limpio())
	_sube(2)
	# le quitan la fruta a medias
	t.recarga = 0.0
	_baja(2)
	await _espera(40)
	j.repertorio.come("panal")
	await _espera(5)
	_comprueba("si pierde la fruta buceando, reaparece", not j.oculto and not j.intocable and j._modelo.visible and j._modelo.position.y == 0.0)
	_sube(2)
	await _come("tinta")
	t = j.repertorio.fruta[2]
	await _tap(2, 1)
	await _espera(15)
	_comprueba("(esta en pleno salto)", t._fase == TecnicaBuceo.Fase.SALTA)
	j.repertorio.come("panal")
	await _espera(5)
	_comprueba("si la pierde en pleno salto, tambien queda limpio", _limpio())
	await _espera(60)
	await _come("tinta")
	t = j.repertorio.fruta[2]
	# una barrera entre los dos
	_coloca()
	var g := _blanco(0.0, 1.6)
	var m := _tapia(g, j.global_position.z - 0.8)
	await _espera(5)
	await _tap(2, 1)
	await _espera(75)
	_comprueba("la barrera para la columna (%d)" % m.paradas, m.paradas >= 1 and g.vida == 80.0)
	m.queue_free()
	await _espera(90)
	_comprueba("todo limpio al final", _limpio() and _restos().is_empty())
