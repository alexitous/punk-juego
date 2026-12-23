extends "res://pruebas/azar_comun.gd"
## Naipes: tres en abanico por toque, tres de dano cada uno; uno de cada cuatro toques es la escalera, que va y vuelve.


func _vivas() -> Array:
	var n := _uno(AzarNaipes) as AzarNaipes
	return n.vivas if n != null else []


func _corre() -> void:
	await _prepara()
	var t := _t(1) as TecnicaNaipes
	_comprueba("los naipes estan abiertos", t.lista and t.id == "naipes")
	# de cerca tocan los tres
	var e := _planton(Vector3(0.0, 0.0, -2.2))
	var otro := _planton(Vector3(200.0, 0.0, 0.0))
	await _espera(10)
	await _pulsa(1)
	await _espera(3)
	_comprueba("salen tres", _vivas().size() == 3)
	await _foto("01_abanico_cerca")
	await _espera(30)
	_comprueba("a dos metros dan los tres: quita %.0f" % (e.vida_maxima - e.vida), is_equal_approx(e.vida_maxima - e.vida, 9.0))
	# de lejos, solo el del medio; los de los lados, a quien este a los lados
	_pon(e, Vector3(0.0, 0.0, -6.5))
	_pon(otro, Vector3(1.5, 0.0, -6.5))
	await _espera(10)
	await _pulsa(1)
	await _espera(9)
	await _foto("02_abanico_lejos")
	await _espera(40)
	_comprueba("a seis metros, uno a cada uno (%.0f y %.0f)" % [e.vida_maxima - e.vida, otro.vida_maxima - otro.vida], is_equal_approx(e.vida_maxima - e.vida, 3.0) and is_equal_approx(otro.vida_maxima - otro.vida, 3.0))
	# nadie delante: llegan a nueve metros y caen
	_pon(e, Vector3(0.0, 0.0, -14.0))
	_pon(otro, Vector3(200.0, 0.0, 0.0))
	await _pulsa(1)
	var lejos := 0.0
	for k in 70:
		await _espera(1)
		for u: AzarNaipes.Una in _vivas():
			lejos = maxf(lejos, -u.p.z)
	_comprueba("sin nadie llegan a %.1f m y desaparecen" % lejos, lejos > 8.5 and lejos < 11.5 and _restos().is_empty() and is_equal_approx(e.vida, e.vida_maxima))
	# la cuarta: la escalera
	_pon(e, Vector3(0.0, 0.0, -4.0))
	await _espera(5)
	await _pulsa(1)
	await _espera(4)
	var v := _vivas()
	_comprueba("la cuarta es una escalera de cinco del mismo palo (%s)" % [v.map(func(u: AzarNaipes.Una) -> String: return AzarPiezas.FIGURAS[u.figura - 1])], v.size() == 5 and v.all(func(u: AzarNaipes.Una) -> bool: return u.palo == v[0].palo and u.escalera))
	await _foto("03_escalera_sale")
	var ida := 0.0
	var volvio := false
	for k in 110:
		await _espera(1)
		for u: AzarNaipes.Una in _vivas():
			if u.hace == AzarNaipes.VUELVE and not volvio:
				volvio = true
				ida = e.vida_maxima - e.vida
		if k == 22:
			await _foto("04_escalera_se_abre")
		if k == 44:
			await _foto("05_escalera_vuelve")
	var total := e.vida_maxima - e.vida
	_comprueba("va (%.0f) y vuelve: en total quita %.0f" % [ida, total], volvio and ida >= 3.0 and total >= ida + 12.0 and total <= 30.0)
	_comprueba("y no queda ninguna", _restos().is_empty() and _libre())
	# tocando deprisa: cadencia y cuenta
	_pon(e, Vector3(0.0, 0.0, -2.0))
	e.vida_maxima = 500.0
	e.vida = 500.0
	var antes := t._van
	for k in 14:
		await _pulsa(1, 4)
		await _espera(7)
	await _espera(100)
	var tiradas := t._van - antes
	_comprueba("en 2,8 s de toques seguidos salen %d tiradas y quitan %.0f" % [tiradas, 500.0 - e.vida], tiradas >= 6 and tiradas <= 8 and 500.0 - e.vida > 50.0)
	# una barrera los para
	e.vida_maxima = 80.0
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	var domo := _domo_de(e)
	await _espera(40)
	for k in 4:
		await _pulsa(1)
		await _espera(30)
	await _espera(60)
	_comprueba("un domo los para (%d paradas)" % domo.paradas, domo.paradas >= 4 and is_equal_approx(e.vida, e.vida_maxima))
	domo.queue_free()
	# el rival desaparece con la escalera en el aire, y se cambia de fruta con ella volviendo
	await _espera(40)
	await _al_centro()
	while (t._van + 1) % 4 != 0:
		await _pulsa(1)
		await _espera(40)
	_pon(e, Vector3(0.0, 0.0, -5.0))
	await _espera(60)
	await _pulsa(1)
	await _espera(16)
	_quita(e)
	await _espera(10)
	_comprueba("se puede cambiar de fruta con naipes en el aire", j.come("panal"))
	await _espera(120)
	_comprueba("y no queda nada", _restos().is_empty() and is_nan(j.apunta))
