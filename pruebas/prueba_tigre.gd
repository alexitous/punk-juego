extends "res://pruebas/pliego_comun.gd"
## Tigre de papel: se levanta, ruge y espanta a los de cinco metros sin herirlos; embiste ocho metros y quita 18; se le escapa el aire, vuelve dando vueltas y deja una hoja arrugada.


func _corre() -> void:
	await _empieza()
	var t: TecnicaTigre = j.repertorio.fruta[4]
	_comprueba("Tigre abierto", t.lista and t.puede())
	var e := _blanco(0.4, 5.6, true)
	var lejos := _blanco(-7.5, 5.0)
	e.despierto = true
	await _espera(5)
	e._empieza("golpe")   # estaba haciendo algo
	var hacia := e._hace
	_baja(4)
	await _espera(6)
	await _foto("01_hoja")
	_comprueba("mientras lo llama no sale otra", not j.repertorio.lanza(j.repertorio.fruta[0], j))
	await _espera(10)
	await _foto("02_se_pliega")
	_sube(4)
	await _espera(12)
	await _foto("03_se_levanta")
	var g := t.tigre
	var antes := _lejos(e)
	while g.fase == PliegoTigre.Fase.PLIEGA:
		await _espera(1)
	await _espera(2)
	_comprueba("el rugido no hiere y corta lo que hacia", e.vida == 80.0 and hacia == Enemigo.Hace.ATACA and e._hace == Enemigo.Hace.AGUANTA)
	await _espera(5)
	await _foto("04_ruge")
	await _espera(10)
	await _foto("05_ruge_b")
	while g.fase == PliegoTigre.Fase.RUGE:
		await _espera(1)
	_comprueba("lo manda hacia atras %.1f m" % (_lejos(e) - antes), _lejos(e) - antes > 2.0)
	_comprueba("al que esta a mas de cinco metros, nada", lejos.vida == 80.0 and lejos.empuje.length() < 0.1)
	var de := g.global_position
	var dado := false
	var k := 0
	while g.fase != PliegoTigre.Fase.DESINFLA and k < 120:
		await _espera(1)
		k += 1
		if k == 20:
			await _foto("06_embiste")
		if e.vida < 80.0 and not dado:
			dado = true
			await _foto("07_da")
	_comprueba("embiste %.1f m" % PliegoPapel.en_plano(g.global_position, de), absf(PliegoPapel.en_plano(g.global_position, de) - 8.0) < 0.2)
	_comprueba("quita 18 (%.0f)" % e.vida, e.vida == 62.0)
	await _espera(20)
	await _foto("08_se_hincha")
	await _espera(16)
	await _foto("09_se_le_escapa")
	await _espera(26)
	await _foto("10_da_vueltas")
	await _espera(36)
	await _foto("11_cae")
	await _espera(24)
	await _foto("12_hoja_arrugada")
	_comprueba("queda una hoja en el suelo, donde se levanto (%.1f m), y el, libre" % g._hoja.global_position.distance_to(de), is_instance_valid(g) and g._hoja.visible and g._hoja.global_position.distance_to(de) < 0.8 and _limpio())
	_comprueba("recarga de doce", t.espera == 12.0)
	await _espera(170)
	_comprueba("y luego nada", _restos().is_empty())
	# soltar nada mas pulsar, sin nadie delante
	_retira(e)
	_retira(lejos)
	await _listo(t)
	_coloca()
	await _tap(4, 1)
	await _espera(208)
	_comprueba("sin nadie tambien sale y el queda libre", _limpio() and _hay(PliegoTigre) != null)
	await _espera(170)
	# una barrera lo para
	_coloca()
	await _listo(t)
	e = _blanco(0.0, 8.5)
	var m := _tapia(e, -6.5)
	await _tap(4, 2)
	await _espera(150)
	_comprueba("una barrera lo para en seco (%d)" % m.paradas, m.paradas >= 1 and e.vida == 80.0)
	m.queue_free()
	await _espera(230)
	# de cerca: el rugido lo manda por delante y la embestida lo alcanza
	_retira(e)
	for q: Vector2 in [Vector2(0.0, 0.9), Vector2(0.0, 1.6), Vector2(0.0, 2.3), Vector2(1.2, 1.3), Vector2(-1.2, 1.3), Vector2(0.5, 3.0)]:
		_coloca()
		await _listo(t)
		e = _blanco(q.x, q.y)
		await _espera(5)
		await _tap(4, 2)
		await _espera(125)
		_comprueba("con el rival a %.1f m tambien da (%.0f)" % [q.length(), e.vida], e.vida == 62.0)
		_retira(e)
		await _espera(225)
	# contra una casa: el rival da en la pared, el tigre le llega y se para
	_coloca()
	await _listo(t)
	e = _blanco(0.0, 4.0)
	var casa := _pared(-6.6)
	await _espera(5)
	await _tap(4, 2)
	await _espera(118)
	var ti := _hay(PliegoTigre) as PliegoTigre
	_comprueba("contra una casa da (%.0f) y no la atraviesa: el, a %.1f m y el tigre, a %.1f" % [e.vida, -e.global_position.z, -ti.global_position.z], e.vida == 62.0 and e.global_position.z > -6.4 and ti.global_position.z > -6.4)
	await _espera(230)
	casa.queue_free()
	_retira(e)
	# pierde la fruta mientras lo llama
	await _listo(t)
	await _tap(4, 2)
	await _espera(20)
	j.repertorio.come("panal")
	await _espera(5)
	_comprueba("si pierde la fruta llamandolo, baja los brazos", is_nan(j.apunta) and j._postura_meta == 0.0 and juego.camara.aleja == 0.0)
	await _espera(330)
	_comprueba("no queda nada al final", _restos().is_empty())
