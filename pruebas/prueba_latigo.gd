extends "res://pruebas/zarza_comun.gd"
## Latigo: tres golpes encadenados con una liana que no se separa de la mano. Barre 120 grados, el tercero cae recto y empuja.


func _liana() -> ZarzaLiana:
	for n in _restos():
		if n is ZarzaLiana:
			return n
	return null


func _corre() -> void:
	await _prepara()
	var t: Tecnica = j.repertorio.fruta[0]
	_comprueba("el hueco esta abierto", t.lista and t.id == "latigo" and t.nombre == "Látigo")
	var de_frente := _planton(3.3)
	var lado := _planton(3.8, 48.0)
	var otro := _planton(3.8, -50.0, Enemigo.Tipo.LANZADOR)
	var lejos := _planton(5.1, 25.0)
	var detras := _planton(3.6, 140.0)
	await _espera(6)
	# un toque: un golpe
	await _pulsa(0)
	_comprueba("al pulsar sale la liana y ocupa el turno", t.activa and _liana() != null)
	var separa := 0.0
	for k in 24:
		await _espera(1)
		if _liana():
			separa = maxf(separa, _liana().suelta())
		if k in [2, 6, 10, 13, 16, 19]:
			await _foto("1_barrido_%02d" % (k + 4))
	await _espera(20)
	_comprueba("el primer barrido quita 10 a los tres de delante (%.0f, %.0f, %.0f)" % [de_frente.vida, lado.vida, otro.vida], is_equal_approx(de_frente.vida, 70.0) and is_equal_approx(lado.vida, 70.0) and is_equal_approx(otro.vida, 70.0))
	_comprueba("ni al que esta a 5,1 m ni al de detras", lejos.vida == lejos.vida_maxima and detras.vida == detras.vida_maxima)
	await _espera(60)
	_comprueba("sin mas toques se recoge y no queda nada", _liana() == null and not t.activa and j.transforma.arma("lowerarm_r") == null)
	# tres toques seguidos
	for e: Enemigo in [de_frente, lado, otro]:
		e.vida = e.vida_maxima
	de_frente.global_position = _sitio(3.4)
	lado.global_position = _sitio(3.6, 44.0)
	otro.global_position = _sitio(3.6, -46.0)
	await _espera(40)
	var antes := _lejos(de_frente, j.global_position)
	var rival := 0
	for k in 105:
		if k in [0, 14, 40]:
			_toca(1, b.centro(0), true)
		if k in [3, 17, 43]:
			_toca(1, b.centro(0), false)
		await _espera(1)
		if _liana():
			separa = maxf(separa, _liana().suelta())
		if k == 20:   # otra habilidad a la vez
			_toca(2, b.centro(1), true)
			await _espera(1)
			_toca(2, b.centro(1), false)
			rival = 0 if j.repertorio.en_marcha() == t else 1
		if k in [34, 38, 42, 46, 60, 67, 71, 74, 77, 81, 88]:
			await _foto("2_cadena_%03d" % k)
	_comprueba("la liana no se separa de la mano (%.3f m)" % separa, separa < 0.01)
	_comprueba("no se lanza otra a la vez", rival == 0)
	_comprueba("los barridos le quitan 20 a los de los lados (%.0f, %.0f)" % [lado.vida, otro.vida], is_equal_approx(lado.vida, 60.0) and is_equal_approx(otro.vida, 60.0))
	_comprueba("el de delante pierde 38 (%.0f)" % de_frente.vida, is_equal_approx(de_frente.vida, 42.0))
	await _espera(30)
	_comprueba("y el tercero lo empuja %.1f m" % (_lejos(de_frente, j.global_position) - antes), _lejos(de_frente, j.global_position) - antes > 1.5)
	_comprueba("queda recargando", t.recarga > 0.0 or not t.activa)
	await _espera(60)
	_comprueba("no queda nada en la escena ni en el brazo", _restos().is_empty() and j.transforma.arma("lowerarm_r") == null and is_nan(j.apunta))
	# una barrera la para
	for e: Enemigo in [de_frente, lado, otro, lejos, detras]:
		_aparta(e)
	var tras := _planton(3.6)
	var d := _domo_de(tras)
	await _espera(20)
	for k in 100:
		if k in [0, 14, 40]:
			_toca(1, b.centro(0), true)
		if k in [3, 17, 43]:
			_toca(1, b.centro(0), false)
		await _espera(1)
		if k == 21:
			await _foto("3_barrera")
	_comprueba("la barrera para los tres golpes (%d) y no pierde vida" % d.paradas, d.paradas == 3 and tras.vida == tras.vida_maxima)
	d.deshace()
	# soltar nada mas pulsar, andando
	await _espera(50)
	tras.global_position = _sitio(3.0)
	await _espera(3)
	_toca(1, b.centro(0), true)
	_toca(1, b.centro(0), false)
	await _espera(45)
	_comprueba("soltar al instante no lo rompe (%.0f)" % tras.vida, is_equal_approx(tras.vida, 70.0) and not t.activa)
	# tres toques muy seguidos valen por los tres golpes
	await _espera(60)
	tras.vida = tras.vida_maxima
	tras.global_position = _sitio(2.6)
	for k in 3:
		_toca(1, b.centro(0), true)
		await _espera(3)
		_toca(1, b.centro(0), false)
		await _espera(2)
	await _espera(100)
	_comprueba("tres toques muy seguidos dan los tres golpes (%.0f)" % tras.vida, is_equal_approx(tras.vida, 42.0))
	await _espera(80)
	# cambiar de fruta con la liana fuera
	await _pulsa(0)
	await _espera(30)
	j.come("panal")
	await _espera(70)
	_comprueba("al cambiar de fruta la liana se recoge sola", _restos().is_empty() and j.transforma.arma("lowerarm_r") == null)
