extends "res://pruebas/azar_comun.gd"
## Bote: tres iguales, 48 en cinco metros; dos, 24; ninguna, 8 y un coscorron. Y en los rodillos se lee lo que ha salido.


func _m() -> AzarBote:
	return _uno(AzarBote) as AzarBote


## El dibujo que mira hacia la camara en cada rodillo, segun como ha quedado girado
func _se_lee(m: AzarBote) -> Array:
	var l := []
	for i in 3:
		var g: Basis = m._cuerpo.global_basis.orthonormalized() * Basis(Vector3.RIGHT, m._vuelta(i, m._t))   # sin pantalla el MultiMesh no guarda lo que se le pone
		var hacia := (AzarPiezas.ojo(m) - m.global_position)
		hacia.y = 0.0
		var mejor := 0
		for c in 6:
			if (g * Basis(Vector3.RIGHT, PI / 3.0 * c).z).dot(hacia) > (g * Basis(Vector3.RIGHT, PI / 3.0 * mejor).z).dot(hacia):
				mejor = c
		l.append(mejor)
	return l


func _corre() -> void:
	await _prepara()
	var t := _t(4)
	_comprueba("el bote esta abierto", t.lista and t.id == "bote")
	var e := _planton(Vector3(0.5, 0.0, -6.0))
	var otro := _planton(Vector3(200.0, 0.0, 0.0))
	await _espera(10)
	j.regenera = 0.0
	for caso: Array in [["ninguna", 0, 8.0, 0.0], ["dos", 1, 24.0, 2.5], ["tres", 2, 48.0, 4.4]]:
		await _al_centro(0.26, 3.6)
		_pon(e, Vector3(0.5, 0.0, -6.0))
		_pon(otro, Vector3(0.5 + caso[3], 0.0, -6.0) if caso[3] > 0.0 else Vector3(200.0, 0.0, 0.0))
		t.recarga = 0.0
		AzarSuerte.fija("bote", [caso[1]])
		await _pulsa(4)
		await _espera(6)
		if caso[1] == 0:
			await _foto("01_cae")
		await _espera(34)
		_comprueba("a los 0,7 s ya puede lanzar otra", j.repertorio.en_marcha() == null and _m() != null)
		if caso[1] == 0:
			await _foto("02_giran")
		var m := _m()
		var leidos := []
		var parados := []
		var tardo := 0
		var golpes := 0
		var vida := e.vida
		for k in 260:
			await _espera(1)
			if m == null or not is_instance_valid(m):
				break
			if caso[1] == 2 and m._t > m._acaba - 0.1 and m._t < m._acaba + 0.02:
				await _foto("05_se_van")
			if parados.size() < m._parados:
				parados.append(m._t)
				if m._parados == 3:
					await _espera(8)
					m._pinta(0.0)
					leidos = _se_lee(m)
					var ancho: float = b.size.x
					var borde := 0.0
					for x: float in [-1.1, 1.1]:   # de la ventana de los rodillos, lo que quede fuera de la pantalla
						var q: float = juego.camara.lente.unproject_position(m._cuerpo.to_global(AzarPiezas.EJE + Vector3(x, 0.0, AzarPiezas.RODILLO))).x
						borde = maxf(borde, maxf(-q, q - ancho))
					_comprueba("%s: los tres rodillos caben en la pantalla (%.0f fuera)" % [caso[0], borde], borde <= 0.0)
					await _foto("03_%s" % caso[0])
			if e.vida < vida:
				vida = e.vida
				golpes += 1
				if golpes == mini(3, AzarBote.OLEADAS[caso[1]]):
					await _espera(3)
					await _foto("04_llueve_%s" % caso[0])
				if tardo == 0:
					tardo = k
		var iguales: int = [3, 2, 1][[leidos.count(leidos[0]) == 3, leidos.count(leidos[0]) == 2 or leidos.count(leidos[1]) == 2, true].find(true)] if leidos.size() == 3 else 0
		_comprueba("%s: en los rodillos se leen %d iguales (%s) y se paran uno a uno (%s)" % [caso[0], iguales, leidos, parados.map(func(x: float) -> float: return snappedf(x, 0.01))], iguales == caso[1] + 1 and parados.size() == 3 and parados[1] - parados[0] > 0.2 and parados[2] - parados[1] > 0.2)
		_comprueba("%s: quita %.0f en %d golpes (toca %.0f)" % [caso[0], e.vida_maxima - e.vida, golpes, caso[2]], is_equal_approx(e.vida_maxima - e.vida, caso[2]) and golpes == AzarBote.OLEADAS[caso[1]])
		if caso[3] > 0.0:
			_comprueba("%s: y lo mismo a otro a %.1f m (%.0f)" % [caso[0], caso[3], otro.vida_maxima - otro.vida], is_equal_approx(otro.vida_maxima - otro.vida, caso[2]))
		_comprueba("%s: a el le quita %.0f" % [caso[0], 100.0 - j.vida], is_equal_approx(100.0 - j.vida, AzarBote.COSCORRON if caso[1] == 0 else 0.0))
		await _espera(30)
		_comprueba("no queda nada", _restos().is_empty() and _libre())
	# fuera del radio no llueve
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	_pon(otro, Vector3(5.6, 0.0, -6.0))
	t.recarga = 0.0
	AzarSuerte.fija("bote", [2])
	await _pulsa(4)
	await _espera(100)
	_comprueba("recarga de catorce segundos (%.1f)" % t.recarga, t.recarga > 11.0 and t.recarga < 13.0)
	await _espera(200)
	_comprueba("a mas de cinco metros no llega (%.0f)" % otro.vida, is_equal_approx(otro.vida, otro.vida_maxima) and e.vida < 40.0)
	# un domo ajeno la para toda
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	var domo := _domo_de(e)
	await _espera(40)
	t.recarga = 0.0
	AzarSuerte.fija("bote", [2])
	await _pulsa(4)
	await _espera(290)
	_comprueba("un domo para las seis oleadas (%d paradas)" % domo.paradas, is_equal_approx(e.vida, e.vida_maxima) and domo.paradas == 6)
	domo.queue_free()
	# sin rival tambien cae y paga
	await _espera(40)
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, 300.0))
	_pon(otro, Vector3(0.0, 0.0, 310.0))
	t.recarga = 0.0
	AzarSuerte.fija("bote", [1])
	await _pulsa(4)
	await _espera(60)
	_comprueba("sin rival llueve delante de el", _m() != null and _m().centro.distance_to(Vector3(0.0, 0.0, -5.0)) < 0.6)
	await _espera(240)
	# el rival desaparece mientras giran; y se cambia de fruta a medias
	_pon(e, Vector3(0.0, 0.0, -6.0))
	t.recarga = 0.0
	AzarSuerte.fija("bote", [2])
	await _pulsa(4)
	await _espera(60)
	_quita(e)
	_comprueba("se puede cambiar de fruta mientras giran", j.come("panal") and j.camara.aleja == 0.0)
	await _espera(300)
	_comprueba("y no queda nada", _restos().is_empty() and _libre())
