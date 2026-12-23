extends "res://pruebas/azar_comun.gd"
## Ruleta: gira con los rivales encima y se para con un gajo debajo de cada uno: rojo 24, negro 6; en el cero, 24 a todos y cura 20.


func _r() -> AzarRuleta:
	return _uno(AzarRuleta) as AzarRuleta


func _corre() -> void:
	await _prepara()
	var t := _t(2)
	_comprueba("la ruleta esta abierta", t.lista and t.id == "ruleta")
	var e := _planton(Vector3(0.0, 0.0, -6.0))
	var otro := _planton(Vector3(200.0, 0.0, 0.0))
	await _espera(10)
	# los tres resultados, con el rival quieto
	for caso: Array in [["rojo", 0, 24.0], ["negro", 1, 6.0], ["cero", 2, 24.0]]:
		await _al_centro(0.34, 3.8)
		_pon(e, Vector3(0.0, 0.0, -6.0))
		_pon(otro, Vector3(200.0, 0.0, 0.0))
		j.regenera = 0.0
		j.vida = 50.0
		t.recarga = 0.0
		AzarSuerte.fija("ruleta", [caso[1]])
		_toca(1, b.centro(2), true)
		await _espera(24)
		if caso[1] == 0:
			_comprueba("apuntando hay un aro sobre el rival y anda despacio", (t as TecnicaRuleta).apunte != null and (t as TecnicaRuleta).apunte.punto().distance_to(e.global_position) < 0.4 and t.paso() < 1.0)
			await _foto("01_apunta")
		_toca(1, b.centro(2), false)
		await _espera(2)
		_comprueba("al soltar ya puede lanzar otra", j.repertorio.en_marcha() == null and _r() != null)
		var salio := e.global_position
		var tardo := 0
		var subio := 0.0
		for k in 170:
			await _espera(1)
			if k == 50 and caso[1] == 0:
				await _foto("02_gira")
			if e.vida < e.vida_maxima and tardo == 0:
				tardo = k
				await _espera(4)
				await _foto("03_%s" % caso[0])
			subio = maxf(subio, e.global_position.y)
			if tardo > 0 and k == tardo + 26:
				await _foto("04_%s_despues" % caso[0])
		var r := _r()
		_comprueba("%s: quita %.0f (toca %.0f) a los %.1f s, lo levanta %.2f m y lo arrastra %.1f m" % [caso[0], e.vida_maxima - e.vida, caso[2], tardo / 60.0, subio, e.global_position.distance_to(salio)], is_equal_approx(e.vida_maxima - e.vida, caso[2]) and tardo > 110 and tardo < 145)
		if caso[1] == 2:
			_comprueba("y el cero cura 20 (%.0f)" % j.vida, is_equal_approx(j.vida, 70.0))
		else:
			_comprueba("sin cero no cura (%.0f)" % j.vida, is_equal_approx(j.vida, 50.0))
		await _espera(70)
		_comprueba("no queda nada", _restos().is_empty() and _libre())
	# lo que cobra cada uno es lo que tiene bajo los pies, aunque ande
	j.vida = 100.0
	var mal := 0
	var colores := {}
	for v in 8:
		await _al_centro(0.34, 3.8)
		_pon(e, Vector3(0.0, 0.0, -6.0))
		_pon(otro, Vector3(1.4, 0.0, -7.2))
		t.recarga = 0.0
		AzarSuerte.fija("ruleta", [v % 2])
		await _pulsa(2, 6)
		var antes := {}
		for k in 170:
			await _espera(1)
			var r := _r()
			if r == null:
				continue
			if r._t < AzarRuleta.DURA:
				e.global_position += Vector3(cos(v * 1.3), 0.0, sin(v * 1.3)) * 0.022
			elif r._t < AzarRuleta.DURA + 0.02:
				for x: Enemigo in [e, otro]:   # para cuando se mira, el golpe ya lo ha movido unos centimetros: vale tambien donde estaba
					var vale := false
					for p: Vector3 in [antes[x], x.global_position]:
						var d := p - r.global_position
						var color: int = AzarPiezas.COLORES[AzarRuleta.gajo_en(atan2(d.x, d.z), r._giro)]
						if not vale:
							colores[color] = colores.get(color, 0) + 1
						vale = vale or is_equal_approx(x.vida_maxima - x.vida, AzarRuleta.DANO[color] if Vector2(d.x, d.z).length() < AzarPiezas.FUERA + 0.15 else 0.0)
					mal += int(not vale)
				break
			antes = {e: e.global_position, otro: otro.global_position}
		await _espera(90)
	_comprueba("a dos que se mueven, ocho veces: cada uno cobra lo que pisa (colores %s, %d mal)" % [colores, mal], mal == 0 and colores.size() >= 2)
	# fuera de la rueda no pasa nada
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	_pon(otro, Vector3(4.2, 0.0, -6.0))
	t.recarga = 0.0
	AzarSuerte.fija("ruleta", [2])
	await _pulsa(2, 6)
	await _espera(170)
	_comprueba("fuera de la rueda no toca (%.0f)" % otro.vida, is_equal_approx(otro.vida, otro.vida_maxima))
	_comprueba("recarga de diez segundos", t.recarga > 6.0 and t.recarga < 8.0)
	await _espera(70)
	# sin rival: se abre delante y el cero cura igual
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, 200.0))
	_pon(otro, Vector3(0.0, 0.0, 200.0))
	j.vida = 30.0
	t.recarga = 0.0
	AzarSuerte.fija("ruleta", [2])
	await _pulsa(2, 40)
	await _espera(4)
	var donde: Vector3 = _r().global_position if _r() else Vector3.ZERO
	await _espera(150)
	_comprueba("sin rival se abre a %.1f m y el cero lo cura (%.0f)" % [donde.length(), j.vida], donde.length() > 3.0 and is_equal_approx(j.vida, 50.0))
	await _espera(80)
	# un domo ajeno: ni lo mueve ni lo hiere
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	var domo := _domo_de(e)
	await _espera(40)
	t.recarga = 0.0
	AzarSuerte.fija("ruleta", [0])
	await _pulsa(2, 6)
	await _espera(170)
	_comprueba("bajo un domo ni lo arrastra ni lo hiere (%.2f m)" % e.global_position.distance_to(Vector3(0.0, 0.0, -6.0)), is_equal_approx(e.vida, e.vida_maxima) and e.global_position.distance_to(Vector3(0.0, 0.0, -6.0)) < 0.1)
	domo.queue_free()
	await _espera(70)
	# una pared cruza la rueda: a nadie lo mete en ella
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	_pon(otro, Vector3(1.8, 0.0, -5.6))
	var muro := _pared(Vector3(0.0, 1.5, -7.2), Vector3(14.0, 3.0, 0.4))
	t.recarga = 0.0
	AzarSuerte.fija("ruleta", [0])
	await _pulsa(2, 6)
	var fondo := 0.0
	for k in 175:
		await _espera(1)
		fondo = minf(fondo, minf(e.global_position.z, otro.global_position.z))
	_comprueba("con una pared en medio nadie la atraviesa (llegan a %.2f; la pared, a -7,00)" % fondo, fondo > -6.75 and e.vida < e.vida_maxima)
	muro.queue_free()
	_pon(otro, Vector3(200.0, 0.0, 0.0))
	await _espera(70)
	# apuntando no se lanza otra; si la aplicacion pierde el foco, sale
	t.recarga = 0.0
	_toca(1, b.centro(2), true)
	await _espera(10)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("apuntando no se lanza otra", _uno(AzarDado) == null and j.repertorio.en_marcha() == t)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(3)
	_comprueba("sin foco se suelta sola", j.repertorio.en_marcha() == null and _r() != null)
	_toca(1, b.centro(2), false)
	# el rival desaparece girando
	await _espera(40)
	_quita(e)
	await _espera(240)
	_comprueba("si el rival desaparece no pasa nada", _restos().is_empty() and _libre())
