extends "res://pruebas/base_prueba.gd"
## Caballo: se apunta y salta en ele por encima de todo; 24 en 2,2 m y aturde. Una barrera encima del rival lo rompe; una en medio, la salta.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _nada() -> bool:
	return _cuantas("GambitoCaballo") == 0 and _cuantas("GambitoPieza") == 0 and _cuantas("GambitoCasillas") == 0 and _cuantas("GambitoTrozos") == 0 and _cuantas("Apunte") == 0


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("gambito")
	await _espera(20)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaCaballo = j.repertorio.actuales()[2]
	var boton: Vector2 = juego.botonera.centro(2)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.30
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -7.0), false)
	var borde := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(1.9, 0, -7.4), false)
	var fuera := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(-3.4, 0, -7.0), false)
	await _espera(15)
	_toca(1, boton, true)
	await _espera(24)
	await _foto("1_apunta")
	_comprueba("apunta al blanco", j.repertorio.en_marcha() == t and _cuantas("Apunte") == 1)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("apuntando no se lanza otra", j.repertorio.en_marcha() == t)
	_toca(1, boton, false)
	await _espera(2)
	var g: GambitoCaballo = juego.find_children("*", "GambitoCaballo", true, false)[0]
	var u := g._c - g._o
	var v := g._d - g._c
	_comprueba("salta en ele: %.2f m de frente y %.2f de lado, a %.0f grados" % [u.length(), v.length(), rad_to_deg(u.angle_to(v))], absf(u.length() / v.length() - 2.0) < 0.02 and absf(rad_to_deg(u.angle_to(v)) - 90.0) < 0.5)
	await _espera(9)
	await _foto("2_brota")
	await _espera(12)
	await _foto("3_sube")
	_comprueba("antes de caer no hiere", is_equal_approx(a.vida, 80.0))
	await _espera(13)
	await _foto("4_cae")
	var cayo := 0
	var alto := 0.0
	for k in 40:
		await _espera(1)
		if g.fase == GambitoCaballo.Fase.QUIETO:
			cayo = 38 + k
			break
	await _espera(2)
	await _foto("5_golpe")
	_comprueba("cae a los %.2f s de soltar" % (cayo / 60.0), cayo > 38 and cayo < 52)
	_comprueba("24 en el centro y en el borde, nada fuera (%.0f %.0f %.0f)" % [a.vida, borde.vida, fuera.vida], is_equal_approx(a.vida, 56.0) and is_equal_approx(borde.vida, 56.0) and is_equal_approx(fuera.vida, 80.0))
	_comprueba("aturde", a._hace == Enemigo.Hace.AGUANTA)
	await _espera(40)
	_comprueba("el aturdimiento dura mas que el de un golpe", a._hace == Enemigo.Hace.AGUANTA)
	await _foto("6_se_hunde")
	_comprueba("libre y en recarga (%.1f)" % t.recarga, j.repertorio.en_marcha() == null and is_nan(j.apunta) and t.recarga > 6.0)
	await _espera(80)
	_comprueba("no queda nada, ni la camara apartada", _nada() and j.camara.aleja == 0.0 and j.camara.lado == 0.0)
	# un muro en medio: lo salta
	t.recarga = 0.0
	a.vida = 80.0
	borde.global_position = Vector3(0, 0, 60)
	fuera.global_position = Vector3(0, 0, 60)
	a.global_position = j.global_position + Vector3(0.0, 0, -8.0)
	borde.global_position = j.global_position + Vector3(0, 0, -5.4)
	borde.rotation.y = 0.0
	var m := Muro.new()
	m.duenno = borde
	juego.add_child(m)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(30)
	# apunta al de detras
	juego.seleccion.elegido = a
	await _espera(20)
	_toca(1, boton, false)
	await _espera(60)
	_comprueba("salta por encima de un muro (%.0f)" % a.vida, is_equal_approx(a.vida, 56.0))
	m.deshace()
	juego.seleccion.elegido = null
	await _espera(110)
	# un domo encima del rival: se rompe en el aire
	t.recarga = 0.0
	a.vida = 80.0
	borde.global_position = Vector3(0, 0, 60)
	a.global_position = j.global_position + Vector3(0.0, 0, -6.0)
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(60)
	_comprueba("un domo lo rompe (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(90)
	# toque corto y pegado: cae igual encima
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0.6, 0, -1.6)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	await _espera(60)
	_comprueba("con un toque corto y pegado, tambien da (%.0f)" % a.vida, is_equal_approx(a.vida, 56.0))
	await _espera(90)
	# si queda entre la camara y el personaje, se ve a traves
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0.0, 0, -2.6)
	await _espera(10)
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	await _espera(20)
	juego.camara.guinada = PI
	await _espera(36)
	var gs := juego.find_children("*", "GambitoCaballo", true, false)
	_comprueba("si tapa al personaje, se clarea (%.2f)" % (gs[0]._pieza._clarea if gs else -1.0), gs.size() == 1 and gs[0]._pieza._clarea > 0.6)
	await _foto("7_se_clarea")
	juego.camara.guinada = 0.0
	await _espera(90)
	# sin nadie, y perdiendo el foco
	t.recarga = 0.0
	a.global_position = Vector3(0, 0, 60)
	_toca(1, boton, true)
	await _espera(80)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(130)
	_comprueba("al perder el foco sale y no queda nada a medias", j.repertorio.en_marcha() == null and is_nan(j.apunta) and _nada())
