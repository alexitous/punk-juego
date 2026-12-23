extends "res://pruebas/base_hilvan.gd"
## Tijera: a los 0,6 s, 30 de dano a quien este entre las hojas; 45 si esta cosido, y le corta el hilo. Se puede esquivar; una barrera la para.


func _tijera() -> HilvanTijera:
	for n in juego.get_children():
		if n is HilvanTijera and not n.is_queued_for_deletion():
			return n
	return null


func _corre() -> void:
	await _prepara()
	var t: Tecnica = _tec(4)
	_comprueba("el quinto boton es la Tijera", t.lista and t.id == "tijera")
	var e := _rival(Vector3(0.4, 0, -5.5))
	var o := _rival(Vector3(4.2, 0, -5.5))
	await _coloca(0.10, 0.22)
	await _boton(4)
	await _espera(6)
	await _foto("01_baja")
	await _espera(9)
	await _foto("02_abierta")
	_comprueba("avisa antes de cortar (%.0f)" % e.vida, is_equal_approx(e.vida, 80.0) and j.repertorio.en_marcha() == t)
	var pasos := 18
	for k in 60:
		if e.vida < 80.0:
			break
		pasos += 1
		if pasos == 34:
			await _foto("03_se_cierra")
		await _espera(1)
	_comprueba("corta a los %.2f s" % (pasos / 60.0), absf(pasos / 60.0 - 0.6) < 0.06)
	await _foto("04_corta")
	_comprueba("30 de dano (%.0f) y al que esta a 4 m, nada (%.0f)" % [e.vida, o.vida], is_equal_approx(e.vida, 50.0) and is_equal_approx(o.vida, 80.0))
	await _espera(9)
	await _foto("05_cerrada")
	await _espera(38)
	await _foto("06_se_cose")
	_comprueba("queda libre, con 10 s de recarga (%.1f)" % t.recarga, j.repertorio.en_marcha() == null and t.recarga > 8.0 and is_nan(j.apunta))
	await _suelto("tras cortar")

	# cosido al suelo: la mitad mas, y sin hilo
	await _coloca(0.10, 0.22)
	_pon(e, Vector3(0.4, 0, -5.5))
	_pon(o, Vector3(0, 0, 70))
	await _boton(1)
	await _hasta(func() -> bool: return HilvanCostura.de(e) != null and j.repertorio.en_marcha() == null, 60)
	e.vida = 80.0
	await _boton(4)
	await _espera(16)
	await _foto("07_cosido_y_abierta")
	await _hasta(func() -> bool: return e.vida < 80.0, 60)
	await _espera(1)
	await _foto("08_corta_el_hilo")
	_comprueba("a quien esta cosido le hace 45 (%.0f) y le corta el hilo" % e.vida, is_equal_approx(e.vida, 35.0) and HilvanCostura.de(e) == null)
	await _suelto("con hilo")

	# dos cosidos entre si: caben los dos
	await _coloca(0.10, 0.22)
	_pon(e, Vector3(-0.6, 0, -5.0))
	_pon(o, Vector3(2.6, 0, -6.0))
	await _boton(1)
	await _hasta(func() -> bool: return HilvanCostura.de(o) != null and HilvanCostura.de(e) != null and HilvanCostura.de(e)._juntos, 90)
	e.vida = 80.0
	o.vida = 80.0
	await _boton(4)
	await _hasta(func() -> bool: return _tijera() != null and _tijera().cerrado, 60)
	await _espera(2)
	await _foto("09_a_los_dos")
	_comprueba("juntos y cosidos, 45 a los dos (%.0f y %.0f)" % [e.vida, o.vida], is_equal_approx(e.vida, 35.0) and is_equal_approx(o.vida, 35.0))
	await _suelto("a los dos")

	# se esquiva saliendo de entre las hojas en el ultimo momento
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	_pon(o, Vector3(0, 0, 70))
	await _boton(4)
	await _espera(21)
	e.global_position += Vector3(0.6, 0, -1.9)
	await _espera(40)
	_comprueba("quien se aparta a tiempo se libra (%.0f)" % e.vida, is_equal_approx(e.vida, 80.0))
	await _suelto("esquivada")

	# sin nadie, cae delante; y una barrera la para
	await _coloca()
	_pon(e, Vector3(0, 0, 60))
	await _boton(4)
	await _espera(8)
	_comprueba("sin nadie cae delante (%.1f m)" % _tijera().global_position.length(), absf(_tijera().global_position.length() - 4.5) < 0.2)
	await _suelto("sin nadie")
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	var d := Domo.new()
	d.duenno = e
	juego.add_child(d)
	await _espera(20)
	await _boton(4)
	await _espera(60)
	_comprueba("una barrera la para (%.0f, paradas %d)" % [e.vida, d.paradas], is_equal_approx(e.vida, 80.0) and d.paradas == 1)
	d.deshace()
	await _espera(60)

	# el rival desaparece, y cambio de fruta nada mas soltarla
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	await _boton(4)
	await _espera(8)
	_quita(e)
	await _espera(50)
	_comprueba("si el rival desaparece, se cierra sola", j.repertorio.en_marcha() == null)
	_comprueba("y se puede cambiar de fruta con la tijera fuera", j.come("panal"))
	await _suelto("tras cambiar de fruta")
