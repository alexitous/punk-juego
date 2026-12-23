extends "res://pruebas/zarza_comun.gd"
## Jardin: 7 segundos de corro. Dentro cura 7 por segundo; el borde pincha 6 y dentro los enemigos van al 45 %.


## Vida que gana en ese tiempo sin contar la que recupera solo en el entrenamiento
func _gana(cuadros: int) -> float:
	j._sin_dano = 0.0
	j.vida = 30.0
	for k in cuadros:
		j._sin_dano = 0.0
		await _espera(1)
	return j.vida - 30.0


func _corre() -> void:
	await _prepara()
	var t: Tecnica = j.repertorio.fruta[3]
	_comprueba("el hueco esta abierto", t.lista and t.id == "jardin" and t.nombre == "Jardín")
	var sin_corro: float = await _gana(60)
	_comprueba("sin jardin no gana vida (%.1f)" % sin_corro, sin_corro < 0.1)
	# un pegador que viene, otro que se queda fuera y un tercero protegido
	var e := _planton(9.5, 12.0)
	var fuera := _planton(5.4, -30.0, Enemigo.Tipo.LANZADOR)
	await _mira(0.0, 0.42, 4.6)
	var centro := j.global_position
	_toca(1, b.centro(3), true)
	_toca(1, b.centro(3), false)
	await _espera(4)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras lo abre no sale otra", j.repertorio.en_marcha() == t)
	await _espera(12)
	await _foto("1_se_abre")
	await _espera(10)
	await _foto("2_se_abre")
	await _espera(26)
	await _foto("3_abierto")
	var c: ZarzaCorro = _restos()[0]
	_comprueba("ya puede hacer otra cosa y recarga (%.1f s)" % t.recarga, not t.activa and t.recarga > 12.0)
	var g: float = await _gana(120)
	_comprueba("dentro gana 7 por segundo (%.1f en 2 s)" % g, absf(g - 14.0) < 0.6)
	# el enemigo entra
	e.global_position = _sitio(5.6, 12.0)
	e.reset_physics_interpolation()
	e.despierto = true
	var antes := 0.0
	var libre := 0.0
	var x := e.global_position
	while _lejos(e, centro) > ZarzaCorro.RADIO + 0.02 and c.vivo():
		x = e.global_position
		await _espera(1)
		if _lejos(e, centro) < 4.3:
			libre = maxf(libre, x.distance_to(e.global_position) * 60.0)
	await _espera(2)
	_comprueba("al cruzar el borde pierde 6 (%.0f)" % (e.vida_maxima - e.vida), is_equal_approx(e.vida, e.vida_maxima - 6.0))
	await _foto("4_se_pincha")
	await _espera(45)
	x = e.global_position
	await _espera(20)
	antes = x.distance_to(e.global_position) * 3.0
	_comprueba("dentro va al 45 %% (%.2f m/s de %.2f)" % [antes, libre], absf(antes / libre - 0.45) < 0.04)
	_comprueba("el borde lo pincha una sola vez y al de fuera no le hace nada", is_equal_approx(e.vida, e.vida_maxima - 6.0) and fuera.vida == fuera.vida_maxima)
	_aparta(e)
	while c.vivo():
		await _espera(1)
	_comprueba("dura 7 s", absf(c._t - 7.0) < 0.05)
	await _espera(18)
	await _foto("5_se_seca")
	g = await _gana(30)
	_comprueba("despues ya no cura (%.1f)" % g, g < 0.1)
	await _espera(60)
	_comprueba("no queda nada en la escena", _restos().is_empty() and j._postura_meta == 0.0 and juego.camara.aleja == 0.0)
	# con otro protegido por una barrera, y saliendo del corro
	t.recarga = 0.0
	var m := _domo_de(fuera)
	await _espera(20)
	await _pulsa(3)
	await _espera(60)
	fuera.global_position = _sitio(2.7, -30.0)
	fuera.reset_physics_interpolation()
	await _espera(20)
	_comprueba("la barrera para el pinchazo (%d)" % m.paradas, fuera.vida == fuera.vida_maxima and m.paradas == 1)
	m.deshace()
	j.global_position = _sitio(5.0, 180.0)
	j.reset_physics_interpolation()
	g = await _gana(60)
	_comprueba("fuera del corro no cura (%.1f)" % g, g < 0.1)
	# cambiar de fruta con el jardin abierto
	j.come("panal")
	await _espera(420)
	_comprueba("al cambiar de fruta se va solo", _restos().is_empty() and fuera.freno() == 1.0)
