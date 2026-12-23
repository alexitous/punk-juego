extends "res://pruebas/pliego_comun.gd"
## Grulla: planea encima de ella hasta diez metros y la dirige; al soltar baja, y la grulla sigue hasta chocar: 10 de dano.


func _corre() -> void:
	await _empieza()
	var t: TecnicaGrulla = j.repertorio.fruta[3]
	_comprueba("Grulla abierta", t.lista and t.puede())
	var e := _blanco(0.5, 13.0)
	await _espera(5)
	_baja(3)
	await _espera(6)
	await _foto("1_se_pliega")
	await _espera(10)
	await _foto("2_sube")
	await _espera(20)
	await _foto("3_planea")
	_comprueba("va montado, a %.2f m del suelo" % j.global_position.y, j.global_position.y > 1.3 and j.global_position.y < 1.9 and t._fase == TecnicaGrulla.Fase.PLANEA)
	_comprueba("no sale otra", not j.repertorio.lanza(j.repertorio.fruta[0], j))
	var g := t.grulla
	_sube(3)
	await _espera(8)
	await _foto("4_salta")
	_comprueba("al soltar baja y la grulla sigue sola", is_instance_valid(g) and not g.montada)
	var dio := -1
	for k in 90:
		await _espera(1)
		if dio < 0 and e.vida < 80.0:
			dio = k
			await _foto("5_choca")
	_comprueba("le da 10 (%.0f) y se hace una bola" % e.vida, e.vida == 70.0)
	_comprueba("el queda en el suelo y libre (%.2f)" % j.global_position.y, _limpio() and j.global_position.y < 0.05)
	_comprueba("recarga de ocho", t.espera == 8.0)
	await _espera(60)
	_comprueba("no queda nada", _restos().is_empty())
	_retira(e)
	# diez metros como mucho, torciendo con el joystick
	_coloca()
	await _listo(t)
	_baja(3)
	await _espera(25)
	await _joystick(Vector2(90, 0))
	var de := j.global_position
	var alto := 0.0
	for k in 100:
		await _espera(1)
		alto = maxf(alto, j.global_position.y)
		if k == 30:
			await _foto("6_tuerce")
	await _joystick(Vector2.ZERO)
	_comprueba("a los diez metros se baja sola (%.1f) y sin pasar de %.1f m de alto" % [t._hecho, alto], not t.activa and t._hecho >= 10.0 and t._hecho < 10.3 and alto < 1.9)
	_comprueba("ha torcido a la derecha (%.1f m)" % (j.global_position.x - de.x), j.global_position.x - de.x > 3.0)
	_sube(3)
	await _espera(120)
	# un toque corto
	_coloca()
	e = _blanco(0.0, 8.0)
	await _listo(t)
	await _tap(3, 1)
	await _espera(120)
	_comprueba("con un toque corto tambien llega (%.0f)" % e.vida, e.vida == 70.0 and _limpio())
	# embestir con el encima
	e.vida = 80.0
	e.global_position = Vector3(0.0, 0.0, -4.0)
	e.empuje = Vector3.ZERO
	_coloca()
	await _listo(t)
	_baja(3)
	await _espera(90)
	_sube(3)
	await _espera(30)
	_comprueba("si choca llevandolo encima, da y lo tira (%.0f)" % e.vida, e.vida == 70.0 and _limpio() and j.global_position.y < 0.05)
	# barrera
	e.vida = 80.0
	e.global_position = Vector3(0.0, 0.0, -8.0)
	e.empuje = Vector3.ZERO
	_coloca()
	await _listo(t)
	var m := _tapia(e, -6.0)
	await _tap(3, 1)
	await _espera(100)
	_comprueba("una barrera la para (%d)" % m.paradas, m.paradas >= 1 and e.vida == 80.0)
	m.queue_free()
	_coloca()
	await _listo(t)
	var casa := _pared(-6.0)
	await _espera(5)
	await _tap(3, 1)
	await _espera(100)
	_comprueba("y la pared de una casa, tambien (%.0f)" % e.vida, e.vida == 80.0)
	_coloca()
	await _listo(t)
	_baja(3)
	await _espera(110)
	_sube(3)
	_comprueba("montado no la atraviesa (%.1f m)" % -j.global_position.z, j.global_position.z > -5.8)
	await _espera(60)
	casa.queue_free()
	await _espera(3)
	# aturdido en pleno vuelo
	_coloca()
	await _listo(t)
	_baja(3)
	await _espera(40)
	j.aturde(0.5)
	await _espera(90)
	_comprueba("si lo aturden montado, cae y queda libre", _limpio() and j.global_position.y < 0.05)
	_sube(3)
	# pierde la fruta montado
	await _listo(t)
	_baja(3)
	await _espera(40)
	j.repertorio.come("panal")
	await _espera(60)
	_comprueba("si pierde la fruta en el aire, cae", not j.oculto and is_nan(j.apunta) and j._aire_meta == 0.0 and juego.camara.aleja == 0.0 and j.global_position.y < 0.05)
	_sube(3)
	await _espera(120)
	_comprueba("no queda nada al final", _restos().is_empty())
