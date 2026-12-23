extends "res://pruebas/base_hilvan.gd"
## Acerico: se apunta, cae, y a los 0,4 s salen 16 alfileres a ras de suelo: 5 cada uno, tres por rival como mucho. Barreras y paredes los paran.


func _alfiletero() -> HilvanAlfiletero:
	for n in juego.get_children():
		if n is HilvanAlfiletero and not n.is_queued_for_deletion():
			return n
	return null


func _lanza(cuadros := 26) -> void:
	_toca(1, b.centro(3), true)
	await _espera(cuadros)
	_toca(1, b.centro(3), false)
	await _hasta(func() -> bool: return _alfiletero() != null, 40)


func _corre() -> void:
	await _prepara()
	var t: Tecnica = _tec(3)
	_comprueba("el cuarto boton es el Acerico", t.lista and t.id == "acerico")
	var e := _rival(Vector3(0.6, 0, -6.0))
	var cerca := _rival(Vector3(2.6, 0, -7.0))
	var lejos := _rival(Vector3(-3.6, 0, -9.0))
	var fuera := _rival(Vector3(8.5, 0, -7.0))
	await _coloca(0.12, 0.34)
	_toca(1, b.centro(3), true)
	await _espera(24)
	await _foto("01_apunta")
	_comprueba("mientras apunta no cae nada ni gasta la recarga", _alfiletero() == null and t.recarga == 0.0 and j.repertorio.en_marcha() == t)
	_toca(1, b.centro(3), false)
	await _hasta(func() -> bool: return _alfiletero() != null, 40)
	var a := _alfiletero()
	await _espera(16)
	await _foto("02_cae")
	await _hasta(func() -> bool: return a.fase == HilvanAlfiletero.Fase.ESPERA, 60)
	await _espera(3)
	await _foto("03_se_aplasta")
	_comprueba("caer encima no hace dano, solo aparta (%.0f)" % e.vida, is_equal_approx(e.vida, 80.0))
	var pasos := 3
	for k in 60:
		if a.fase == HilvanAlfiletero.Fase.DISPARADO:
			break
		pasos += 1
		await _espera(1)
	_comprueba("los suelta a los %.2f s" % (pasos / 60.0), absf(pasos / 60.0 - 0.4) < 0.06)
	_comprueba("son dieciseis", a.alfileres.size() == 16)
	await _espera(4)
	await _foto("04_dispara")
	await _espera(8)
	await _foto("05_vuelan")
	await _espera(16)
	await _foto("06_clavados")
	_comprueba("al de debajo le dan tres: 15 (%.0f)" % e.vida, is_equal_approx(e.vida, 65.0))
	_comprueba("al de al lado, uno o dos (%.0f)" % cerca.vida, cerca.vida <= 75.0 and cerca.vida >= 65.0)
	_comprueba("al de 5 m, como mucho dos (%.0f) y al de 8 m, nada (%.0f)" % [lejos.vida, fuera.vida], lejos.vida >= 70.0 and is_equal_approx(fuera.vida, 80.0))
	_comprueba("recarga de 9 s (%.1f)" % t.recarga, t.recarga > 6.0 and t.recarga < 9.0 and j.repertorio.en_marcha() == null)
	await _suelto("tras el primero")

	# un toque suelto tambien lo lanza, y sin nadie cae delante
	for q in [e, cerca, lejos, fuera]:
		_pon(q, Vector3(0, 0, 70))
	await _coloca()
	await _lanza(1)
	_comprueba("un toque suelto tambien lo lanza, delante (%.1f m)" % _alfiletero().global_position.length(), _alfiletero() != null and _alfiletero().global_position.z < -2.0)
	await _suelto("con un toque")

	# una barrera los para; una pared tambien
	await _coloca()
	_pon(e, Vector3(0, 0, -7.0))
	var d := Domo.new()
	d.duenno = e
	juego.add_child(d)
	await _espera(20)
	HilvanAlfiletero.lanza(j, Vector3(0, 0, -3.4))
	await _espera(90)
	_comprueba("una barrera para los alfileres (%.0f, paradas %d)" % [e.vida, d.paradas], is_equal_approx(e.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	var m := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = Vector3(8, 3, 0.4)
	f.shape = c
	m.add_child(f)
	m.position = Vector3(0, 1.5, -5.4)
	juego.add_child(m)
	await _espera(2)
	HilvanAlfiletero.lanza(j, Vector3(0, 0, -3.4))
	await _espera(90)
	_comprueba("y una pared (%.0f)" % e.vida, is_equal_approx(e.vida, 80.0))
	m.queue_free()
	await _suelto("con barreras")

	# cambiar de fruta con los alfileres en el aire
	await _coloca()
	_pon(e, Vector3(0, 0, -6.0))
	await _lanza()
	await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 60)
	_comprueba("cambia de fruta con el alfiletero cayendo", j.come("panal"))
	await _espera(80)
	_comprueba("y los alfileres salen igual (%.0f)" % e.vida, e.vida <= 70.0)
	await _suelto("tras cambiar de fruta")
