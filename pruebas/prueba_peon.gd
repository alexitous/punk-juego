extends "res://pruebas/base_prueba.gd"
## Peon: siete casillas en linea recta, 8 al primero que pilla; si llega al final sale una dama que revienta, 14 en 2,5 m. Una barrera lo para.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _nada() -> bool:
	return _cuantas("GambitoPeon") == 0 and _cuantas("GambitoPieza") == 0 and _cuantas("GambitoCasillas") == 0 and _cuantas("GambitoTrozos") == 0


func _pulsa(cuadros := 2) -> void:
	_toca(1, juego.botonera.centro(0), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(0), false)


## Una pared de casa, de lado a lado, a esos metros por delante
func _pared(j: Jugador, lejos: float) -> StaticBody3D:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(30.0, 6.0, 0.4)
	f.shape = b
	c.add_child(f)
	c.position = Vector3(j.global_position.x, 3.0, j.global_position.z - lejos - 0.2)
	juego.add_child(c)
	return c


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("gambito")
	await _espera(20)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaPeon = j.repertorio.actuales()[0]
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.24
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.1, 0, -5.0), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(0.0, 0, -7.0), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(2.4, 0, -4.0), false)
	await _espera(15)
	await _pulsa(1)
	_comprueba("en marcha nada mas tocar, y suelto no se rompe", j.repertorio.en_marcha() == t)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	await _espera(9)
	await _foto("1_brota")
	await _espera(10)
	await _foto("2_avanza")
	for k in 60:
		await _espera(1)
		if a.vida < 80.0:
			break
	await _espera(2)
	await _foto("3_da")
	_comprueba("al primero le hace 8 y al de detras nada (%.0f y %.0f)" % [a.vida, b.vida], is_equal_approx(a.vida, 72.0) and is_equal_approx(b.vida, 80.0))
	_comprueba("al que esta a un lado tampoco (%.0f)" % c.vida, is_equal_approx(c.vida, 80.0))
	await _espera(120)
	_comprueba("libre y no queda nada", j.repertorio.en_marcha() == null and is_nan(j.apunta) and _nada())
	# corona: nadie en el camino; uno cerca del final, otro fuera del radio
	a.global_position = p0 + Vector3(0.1, 0, -9.2)
	b.global_position = p0 + Vector3(-4.3, 0, -8.6)
	c.global_position = Vector3(0, 0, 60)
	a.vida = 80.0
	b.vida = 80.0
	j.seleccion.elegido = null
	await _espera(10)
	juego.camara.guinada = 0.0
	for e: Luchador in [a, b]:
		e.set_process(true)
	# sin nadie delante a tiro sale recto: se apartan un momento
	a.global_position.z -= 40.0
	b.global_position.z -= 40.0
	await _pulsa()
	await _espera(12)
	a.global_position.z += 40.0
	b.global_position.z += 40.0
	var p: GambitoPeon = juego.find_children("*", "GambitoPeon", true, false)[0]
	var o := p.global_position
	var cuadros := 0
	while is_instance_valid(p) and p.fase != GambitoPeon.Fase.CORONA and cuadros < 90:
		await _espera(1)
		cuadros += 1
	_comprueba("anda siete casillas de un metro (%.2f m) en %.2f s" % [o.distance_to(p.global_position), cuadros / 60.0], absf((p.global_position - p._origen).length() - 7.0) < 0.05 and cuadros < 50)
	_comprueba("antes de reventar no hiere", is_equal_approx(a.vida, 80.0))
	await _espera(13)
	await _foto("4_corona")
	await _espera(9)
	await _foto("5_revienta")
	await _espera(4)
	_comprueba("la dama hace 14 a menos de 2,5 m (%.0f) y nada mas alla (%.0f)" % [a.vida, b.vida], is_equal_approx(a.vida, 66.0) and is_equal_approx(b.vida, 80.0))
	await _espera(100)
	_comprueba("no queda nada", _nada())
	# seguidos: tres toques, tres peones
	a.global_position = Vector3(0, 0, 60)
	b.global_position = Vector3(0, 0, 60)
	var claros := []
	for k in 3:
		await _pulsa()
		await _espera(17)
		for q in juego.find_children("*", "GambitoPeon", true, false):
			if q._pieza.claro not in claros:
				claros.append(q._pieza.claro)
		if k == 2:
			await _foto("6_seguidos")
		await _espera(6)
	_comprueba("seguidos salen negros y blancos (%s)" % [claros], claros.size() == 2)
	await _espera(150)
	# barrera
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0, 0, -5.5)
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(20)
	await _pulsa()
	await _espera(60)
	_comprueba("una barrera lo para (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(90)
	_comprueba("y todo se borra", _nada() and j.repertorio.en_marcha() == null)
	# una pared
	a.global_position = j.global_position + Vector3(0, 0, -6.0)
	var w := _pared(j, 4.0)
	await _espera(5)
	await _pulsa()
	await _espera(70)
	_comprueba("no atraviesa una pared (%.0f)" % a.vida, is_equal_approx(a.vida, 80.0) and _cuantas("GambitoPeon") == 0)
	w.queue_free()
	await _espera(60)
