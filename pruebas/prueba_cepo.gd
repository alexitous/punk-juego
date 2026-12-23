extends "res://pruebas/zarza_comun.gd"
## Cepo: las raices corren hasta el blanco, lo dejan preso 2,6 s con los que tenga al lado, y siempre los sueltan.


func _corre() -> void:
	await _prepara()
	var t: Tecnica = j.repertorio.fruta[2]
	_comprueba("el hueco esta abierto", t.lista and t.id == "cepo")
	# sin nadie cerca
	await _pulsa(2)
	await _espera(2)
	_comprueba("sin objetivo no gasta la recarga", not t.activa and t.recarga == 0.0 and t.puede() and _restos().is_empty())
	await _foto("0_sin_objetivo")
	# tres despiertos: el blanco, uno pegado y otro a 2,6 m de el
	var a := _planton(8.0, 6.0)
	var c := _planton(8.6, 15.0, Enemigo.Tipo.LANZADOR)
	var libre := _planton(8.4, -14.0)
	await _mira(0.0, 0.34, 4.4)
	var s0 := a.global_position
	_toca(1, b.centro(2), true)
	_toca(1, b.centro(2), false)
	await _espera(3)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras tanto no sale otra", j.repertorio.en_marcha() == t)
	var tarda := 5
	while not a.preso and tarda < 90:
		await _espera(1)
		tarda += 1
		if tarda in [14, 22]:
			await _foto("1_corren_%02d" % tarda)
	_comprueba("llegan en %.2f s" % (tarda / 60.0), tarda < 34)
	_comprueba("atrapa al blanco y al que tiene al lado, no al que esta a mas de 1,9 m", a.preso and c.preso and not libre.preso)
	for e: Enemigo in [a, c, libre]:
		e.despierto = true
	libre.despierto = false
	s0 = a.global_position
	var s1 := c.global_position
	var movido := 0.0
	var dura := 0
	while a.preso and dura < 400:
		await _espera(1)
		dura += 1
		movido = maxf(movido, maxf(a.global_position.distance_to(s0), c.global_position.distance_to(s1)))
		if dura in [5, 12]:
			await _foto("2_brotan_%02d" % dura)
		if dura == 30:
			juego.camara.objetivo = a
			await _mira(0.5, 0.16, 3.0)
			dura += 3
			await _espera(18)
			dura += 18
			await _foto("3_presos_a")
		if dura == 90:
			juego.camara.guinada = -0.7
			await _espera(4)
			dura += 4
			await _foto("3_presos_b")
	_comprueba("presos %.2f s sin moverse (%.3f m)" % [dura / 60.0, movido], absf(dura / 60.0 - 2.6) < 0.1 and movido < 0.02)
	_comprueba("pierden 4 cada medio segundo (%.0f y %.0f)" % [a.vida_maxima - a.vida, c.vida_maxima - c.vida], is_equal_approx(a.vida, 60.0) and is_equal_approx(c.vida, 60.0) and libre.vida == libre.vida_maxima)
	await _espera(12)
	await _foto("4_se_marchitan")
	await _espera(110)
	_comprueba("quedan libres y vuelven a andar (%.2f m)" % a.global_position.distance_to(s0), not a.preso and not c.preso and is_inf(a.techo) and a.global_position.distance_to(s0) > 0.4)
	_comprueba("no queda nada en la escena", _restos().is_empty())
	juego.camara.objetivo = j
	for e: Enemigo in [a, c, libre]:
		_aparta(e)
	# una barrera las para
	t.recarga = 0.0
	var d := _planton(7.0)
	var m := _domo_de(d)
	await _mira(0.0)
	await _espera(20)
	await _pulsa(2)
	await _espera(26)
	await _foto("5_barrera")
	await _espera(20)
	_comprueba("la barrera las para (%d)" % m.paradas, m.paradas == 1 and not d.preso and d.vida == d.vida_maxima)
	m.deshace()
	await _espera(60)
	# el que cae a medias queda libre
	t.recarga = 0.0
	d.vida = 7.0
	await _pulsa(2)
	await _espera(100)
	_comprueba("si cae a medias, queda libre", not d.en_pie() and not d.preso)
	await _espera(70)
	_comprueba("y las raices se van", _restos().is_empty())
	await _espera(200)
	# si las raices desaparecen de golpe, o se cambia de fruta
	_comprueba("vuelve a levantarse", d.en_pie())
	t.recarga = 0.0
	await _pulsa(2)
	await _espera(45)
	var antes := d.preso
	_restos()[0].queue_free()
	await _espera(2)
	_comprueba("si el nodo se borra, los suelta", antes and not d.preso)
	await _espera(80)
	t.recarga = 0.0
	await _pulsa(2)
	await _espera(45)
	antes = d.preso
	j.come("panal")
	await _espera(200)
	_comprueba("al cambiar de fruta acaba solo", antes and not d.preso and _restos().is_empty())
