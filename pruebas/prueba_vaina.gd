extends "res://pruebas/zarza_comun.gd"
## Vaina: la semilla cae a 4 m, brota una planta que dispara sola, vive 12 s y no hay mas de dos.


func _plantas() -> Array:
	return _restos().filter(func(n: Node) -> bool: return n is ZarzaTorreta and n.viva())


func _corre() -> void:
	await _prepara()
	var t: Tecnica = j.repertorio.fruta[1]
	_comprueba("el hueco esta abierto", t.lista and t.id == "vaina")
	var e := _planton(9.0, 24.0)
	e.vida_maxima = 400.0
	e.vida = 400.0
	var lejano := _planton(16.5, -20.0, Enemigo.Tipo.LANZADOR)
	await _mira(0.0, 0.34, 4.6)
	# un toque, y soltar en el acto
	_toca(1, b.centro(1), true)
	_toca(1, b.centro(1), false)
	await _espera(8)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras la lanza no sale otra", j.repertorio.en_marcha() == t)
	await _espera(10)
	await _foto("1_semilla")
	var p: ZarzaTorreta = _plantas()[0]
	_comprueba("cae a 4 m (%.2f)" % _lejos(p, j.global_position), absf(_lejos(p, j.global_position) - 4.0) < 0.15)
	await _espera(18)
	await _foto("2_brota")
	while not p.adulta():
		await _espera(1)
	_comprueba("ya no ocupa el turno y esta recargando (%.1f s)" % t.recarga, not t.activa and t.recarga > 2.0)
	await _espera(6)
	_comprueba("mide %.2f m" % p.altura(), p.altura() > 0.98 and p.altura() < 1.25)
	# dispara
	var n0 := p.disparos
	var v0 := e.vida
	var quieta := p._cabeza.position
	var retrocede := 0.0
	var rapida := 0.0
	var fotos := 0
	for k in 270:
		await _espera(1)
		if p._golpe > 0.5:
			retrocede = maxf(retrocede, quieta.distance_to(p._cabeza.position))
		else:
			quieta = p._cabeza.position
		for n in _restos():
			if n is ZarzaEspina:
				rapida = maxf(rapida, n.velocidad.length())
		if fotos == 0:
			fotos = 1
			juego.camara.objetivo = p
			juego.camara.guinada = -0.5
			juego.camara.cabeceo = 0.10
			juego.camara.distancia = 2.2
		if fotos == 1 and k > 50 and p._enfria < 0.03:
			fotos = 2
			await _foto("3_dispara_a")
			await _espera(2)
			await _foto("3_dispara_b")
			await _espera(3)
			await _foto("3_dispara_c")
			juego.camara.objetivo = j
	await _espera(40)
	var tiros := p.disparos - n0
	_comprueba("una espina cada 0,9 s (%d en 4,5 s) a %.0f m/s" % [tiros, rapida], tiros >= 5 and tiros <= 7 and is_equal_approx(rapida, 16.0))
	_comprueba("5 de dano cada una (%.0f)" % (v0 - e.vida), v0 - e.vida >= 20.0 and is_equal_approx(fmod(v0 - e.vida, 5.0), 0.0))
	_comprueba("la cabeza retrocede %.2f m al disparar" % retrocede, retrocede > 0.12)
	_comprueba("al que esta a mas de 11 m no le dispara", lejano.vida == lejano.vida_maxima)
	# una barrera para las espinas
	var d := _domo_de(e)
	await _espera(70)
	v0 = e.vida
	await _espera(120)
	_comprueba("la barrera las para (%d)" % d.paradas, e.vida == v0 and d.paradas >= 2)
	d.deshace()
	# segunda y tercera
	await _mira(0.55, 0.30, 4.6)
	_comprueba("ya ha recargado", t.puede())
	await _pulsa(1)
	await _espera(90)
	_comprueba("caben dos", _plantas().size() == 2 and p.viva())
	await _foto("4_dos")
	juego.camara.guinada = -0.35
	await _espera(170)
	await _pulsa(1)
	await _espera(26)
	await _foto("5_se_marchita")
	_comprueba("con la tercera, la mas vieja se marchita", _plantas().size() == 2 and (not is_instance_valid(p) or not p.viva()))
	await _espera(60)
	_comprueba("y se borra", not is_instance_valid(p))
	# viven doce segundos, tambien al cambiar de fruta
	j.come("panal")
	var ultima: ZarzaTorreta = _plantas()[-1]
	while is_instance_valid(ultima) and not ultima.adulta():
		await _espera(1)
	var s := 0
	while is_instance_valid(ultima) and ultima.viva() and s < 900:
		await _espera(1)
		s += 1
	_comprueba("vive %.1f s" % (s / 60.0), absf(s / 60.0 - 12.0) < 0.4)
	await _espera(90)
	_comprueba("no queda nada en la escena", _restos().is_empty())
