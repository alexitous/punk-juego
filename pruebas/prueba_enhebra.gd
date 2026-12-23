extends "res://pruebas/base_hilvan.gd"
## Enhebrado: cose al suelo a uno solo, o a dos entre si; no se alejan mas de 2,5 m; a los 3 s se sueltan. Barreras, paredes y despedidas.


func _costura() -> HilvanCostura:
	for n in get_tree().get_nodes_in_group(HilvanCostura.GRUPO):
		if (n as HilvanCostura).fase != HilvanCostura.Fase.DESCOSE:
			return n
	return null


func _lista_costura() -> HilvanCostura:
	await _hasta(func() -> bool: return _costura() != null and _costura().fase == HilvanCostura.Fase.SUJETA, 90)
	return _costura()


func _tapia(donde: Vector3, talla: Vector3) -> StaticBody3D:
	var m := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = talla
	f.shape = c
	m.add_child(f)
	m.position = donde
	juego.add_child(m)
	return m


func _corre() -> void:
	await _prepara()
	var t: Tecnica = _tec(1)
	_comprueba("el segundo boton es el Enhebrado", t.lista and t.id == "enhebra")
	# uno solo: al suelo
	var e := _rival(Vector3(0.8, 0, -6.0))
	await _coloca(0.25, 0.26)
	await _boton(1)
	await _espera(3)
	await _foto("01_en_la_mano")
	await _espera(7)
	await _foto("02_vuela")
	var c := await _lista_costura()
	_comprueba("con un toque lo cose al suelo y le hace 8 (%.0f)" % e.vida, c != null and c.b == null and is_equal_approx(e.vida, 72.0) and HilvanCostura.de(e) == c)
	await _espera(2)
	await _foto("03_atraviesa")
	await _espera(18)
	await _foto("04_cosido_flojo")
	_comprueba("y el queda libre, con 8 s de recarga (%.1f)" % t.recarga, j.repertorio.en_marcha() == null and t.recarga > 7.0 and is_nan(j.apunta))
	# intenta irse en todas direcciones
	var peor := 0.0
	var tirones := 0
	var fotos := 0
	var clavo := c.clavo
	for k in 110:
		var d := HilvanPiezas.llano(e.global_position - clavo, Vector3.LEFT)
		if c._ultimo > 0.22:
			e.empuje = d.rotated(Vector3.UP, 0.5) * 6.0
		await _espera(1)
		peor = maxf(peor, _lejos(e, clavo))
		if c._ultimo < 0.02:
			tirones += 1
			if fotos < 2:
				fotos += 1
				await _foto("05_tira_%d" % fotos)
				await _foto_de("05_tira_lado_%d" % fotos, clavo + Vector3.UP * 0.8, Vector3(-6.5, 2.6, 2.4))
	_comprueba("no se aleja mas de 2,5 m (%.2f) y el hilo le da %d tirones" % [peor, tirones], peor < 2.62 and peor > 2.2 and tirones >= 2)
	await _hasta(func() -> bool: return HilvanCostura.de(e) == null, 200)
	await _espera(12)
	await _foto("06_se_descose")
	e.empuje = HilvanPiezas.llano(e.global_position - clavo) * 12.0
	await _espera(60)
	_comprueba("a los 3 s se suelta y puede irse (%.1f m)" % _lejos(e, clavo), HilvanCostura.de(e) == null and _lejos(e, clavo) > 3.0)
	await _suelto("al suelo")

	# dos rivales a 4,5 m: el uno al otro
	var o := _rival(Vector3(3.2, 0, -8.2))
	await _coloca(-0.1, 0.30)
	_pon(e, Vector3(-0.8, 0, -6.0))
	await _boton(1)
	c = await _lista_costura()
	# empieza por el que tenga elegido el juego, que no es el mismo con pantalla que sin ella: vale cualquiera de los dos
	var los_dos := c != null and ((c.a == e and c.b == o) or (c.a == o and c.b == e))
	_comprueba("con otro a menos de 6 m los cose entre si: 8 a cada uno (%.1f y %.1f; empieza por el %s)" % [e.vida, o.vida, "de cerca" if c != null and c.a == e else "de lejos"], los_dos and is_equal_approx(e.vida, 72.0) and is_equal_approx(o.vida, 72.0) and HilvanCostura.de(o) == c and HilvanCostura.de(e) == c)
	var lejos0 := _lejos(e, o.global_position)
	await _espera(10)
	await _foto("07_los_junta")
	await _espera(18)
	_comprueba("y los junta (de %.1f a %.1f m)" % [lejos0, _lejos(e, o.global_position)], lejos0 > 4.0 and _lejos(e, o.global_position) < 1.9)
	await _foto("08_juntos")
	peor = 0.0
	fotos = 0
	for k in 100:
		var d := HilvanPiezas.llano(o.global_position - e.global_position)
		if c._ultimo > 0.22:
			o.empuje = d * 6.0
			e.empuje = -d * 6.0
		await _espera(1)
		peor = maxf(peor, _lejos(e, o.global_position))
		if c._ultimo < 0.02 and fotos < 1:
			fotos += 1
			await _foto("09_tira_de_los_dos")
	_comprueba("tampoco se separan mas de 2,5 m (%.2f)" % peor, peor < 2.62 and peor > 2.2)
	await _hasta(func() -> bool: return HilvanCostura.de(e) == null, 200)
	await _suelto("entre si")

	# el otro, demasiado lejos: al suelo
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	_pon(o, Vector3(7.0, 0, -5.0))
	await _boton(1)
	c = await _lista_costura()
	_comprueba("si el otro esta a 7 m, al suelo", c != null and c.b == null and is_equal_approx(o.vida, 80.0))
	# muere cosido
	e.recibe(500.0, Vector3.BACK, 0.0)
	await _espera(3)
	_comprueba("si cae, se descose", HilvanCostura.de(e) == null)
	await _suelto("si cae")
	await _hasta(func() -> bool: return e.en_pie() and e._hace == Enemigo.Hace.ESPERA, 600)

	# sin nadie delante
	await _coloca()
	_pon(e, Vector3(0, 0, 70))
	_pon(o, Vector3(0, 0, 80))
	await _boton(1)
	await _espera(26)
	await _foto("10_falla")
	await _espera(16)
	_comprueba("si falla, 4 s de recarga (%.1f)" % t.recarga, t.recarga > 3.3 and t.recarga <= 4.0 and j.repertorio.en_marcha() == null)
	await _suelto("al fallar")

	# barrera y pared
	await _coloca()
	_pon(e, Vector3(0, 0, -7.0))
	var d := Domo.new()
	d.duenno = e
	juego.add_child(d)
	await _espera(20)
	await _boton(1)
	await _espera(40)
	_comprueba("una barrera la para (%.0f, paradas %d)" % [e.vida, d.paradas], is_equal_approx(e.vida, 80.0) and d.paradas == 1 and HilvanCostura.de(e) == null)
	d.deshace()
	await _espera(60)
	var m := _tapia(Vector3(0, 1.5, -4.0), Vector3(6, 3, 0.4))
	await _coloca()
	await _boton(1)
	await _espera(40)
	_comprueba("una pared tambien (%.0f)" % e.vida, is_equal_approx(e.vida, 80.0) and HilvanCostura.de(e) == null)
	m.queue_free()
	# una pared entre los dos: no los cose a traves
	m = _tapia(Vector3(2.0, 1.5, -6.0), Vector3(0.4, 3, 6))
	await _coloca()
	_pon(e, Vector3(0, 0, -6.0))
	_pon(o, Vector3(4.0, 0, -6.0))
	await _boton(1)
	c = await _lista_costura()
	_comprueba("con una pared entre los dos, solo al suelo", c != null and c.b == null and is_equal_approx(o.vida, 80.0))
	await _hasta(func() -> bool: return HilvanCostura.de(e) == null, 260)
	m.queue_free()
	await _espera(40)

	# se lo llevan de golpe: el hilo se parte. Y si desaparece, nada se rompe
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	_pon(o, Vector3(0, 0, 80))
	await _boton(1)
	c = await _lista_costura()
	e.global_position += Vector3(9, 0, 0)
	await _espera(3)
	_comprueba("si algo se lo lleva lejos de golpe, el hilo se parte y no lo trae de vuelta", HilvanCostura.de(e) == null and e.global_position.x > 8.0)
	await _espera(60)
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	_pon(o, Vector3(2.5, 0, -6.0))
	await _boton(1)
	c = await _lista_costura()
	await _espera(30)
	_quita(o)
	await _espera(4)
	_comprueba("si uno desaparece, el otro queda suelto", HilvanCostura.de(e) == null)
	await _suelto("si desaparece")

	# otra vez al mismo, y cambio de fruta con el hilo puesto
	await _coloca()
	_pon(e, Vector3(0, 0, -5.0))
	await _boton(1)
	await _lista_costura()
	t.recarga = 0.0
	await _boton(1)
	await _espera(30)
	var vivas := get_tree().get_nodes_in_group(HilvanCostura.GRUPO).filter(func(q: HilvanCostura) -> bool: return q.fase != HilvanCostura.Fase.DESCOSE)
	_comprueba("coserlo dos veces deja una sola costura (%d)" % vivas.size(), vivas.size() == 1)
	_comprueba("se puede cambiar de fruta mientras sigue cosido", j.come("panal") and HilvanCostura.de(e) != null)
	await _espera(200)
	await _suelto("tras cambiar de fruta")
