extends "res://pruebas/base_prueba.gd"
## Torre: sube al jugador, arriba no llegan los golpes de cerca y lo demas hace la mitad; al soltar, el baja y la torre embiste 10 m: 24.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _nada() -> bool:
	return _cuantas("GambitoTorre") == 0 and _cuantas("GambitoPieza") == 0 and _cuantas("GambitoCasillas") == 0 and _cuantas("GambitoTrozos") == 0 and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty()


func _libre(j: Jugador) -> bool:
	return j.repertorio.en_marcha() == null and is_nan(j.apunta) and j.encaja == 1.0 and j.camara.aleja == 0.0 and j._postura_meta == 0.0 and j.global_position.y < 0.05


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
	var t: TecnicaTorre = j.repertorio.actuales()[3]
	var boton: Vector2 = juego.botonera.centro(3)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.30
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -1.3), true)
	var lejos := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(0.2, 0, -7.0), false)
	var fuera := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(3.0, 0, -6.0), false)
	await _espera(5)
	_toca(1, boton, true)
	await _espera(9)
	await _foto("1_crece")
	await _espera(18)
	_comprueba("lo sube a %.2f m" % j.global_position.y, j.global_position.y > 2.8 and j.repertorio.en_marcha() == t)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("arriba no se lanza otra", j.repertorio.en_marcha() == t)
	await _espera(30)
	await _foto("2_arriba")
	j.vida = 100.0
	var v0 := j.vida
	await _espera(100)
	_comprueba("el que pega de cerca no llega (%.0f)" % j.vida, j.vida >= v0 and Vector2(a.global_position.x - j.global_position.x, a.global_position.z - j.global_position.z).length() > 1.2)
	_comprueba("de cerca y desde abajo da en la torre; de lejos pasa", Barrera.detiene(get_tree(), p0 + Vector3(0, 1.25, -1.6), j.pecho(), 0.0, a) != null and Barrera.detiene(get_tree(), p0 + Vector3(0, 1.25, -7.0), j.pecho(), 0.0, a) == null)
	j._sin_dano = 0.0
	v0 = j.vida
	j.recibe(20.0, Vector3.BACK)
	_comprueba("lo que llega hace la mitad (%.0f de 20)" % (v0 - j.vida), is_equal_approx(v0 - j.vida, 10.0))
	# suelta: baja y la torre embiste
	a.despierto = false
	a.global_position = p0 + Vector3(0.3, 0, -4.0)
	a.vida = 80.0
	juego.seleccion.elegido = lejos
	await _espera(12)
	_toca(1, boton, false)
	await _espera(8)
	await _foto("3_toma")
	await _espera(15)
	await _foto("4_embiste")
	for k in 90:
		await _espera(1)
		if k == 9:
			await _foto("5_se_lleva")
		if not t.activa:
			break
	_comprueba("el baja y queda libre (%.2f m de alto)" % j.global_position.y, _libre(j))
	await _espera(8)
	await _foto("6_acaba")
	_comprueba("la torre hace 24 a los del camino, una vez (%.0f y %.0f), y nada al de al lado (%.0f)" % [a.vida, lejos.vida, fuera.vida], is_equal_approx(a.vida, 56.0) and is_equal_approx(lejos.vida, 56.0) and is_equal_approx(fuera.vida, 80.0))
	_comprueba("en recarga (%.1f)" % t.recarga, t.recarga > 8.0)
	await _espera(100)
	_comprueba("no queda nada", _nada())
	# soltar nada mas pulsar: crece, baja y embiste igual
	t.recarga = 0.0
	juego.seleccion.elegido = null
	a.global_position = Vector3(0, 0, 60)
	fuera.global_position = Vector3(0, 0, 60)
	lejos.global_position = j.global_position + Vector3(0, 0, -6.0)
	lejos.vida = 80.0
	await _espera(5)
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	await _espera(130)
	_comprueba("soltar enseguida tambien vale (%.0f)" % lejos.vida, is_equal_approx(lejos.vida, 56.0) and _libre(j))
	await _espera(60)
	# una barrera la rompe
	t.recarga = 0.0
	lejos.vida = 80.0
	lejos.global_position = j.global_position + Vector3(0, 0, -6.0)
	var d := Domo.new()
	d.duenno = lejos
	juego.add_child(d)
	await _espera(15)
	_toca(1, boton, true)
	await _espera(26)
	_toca(1, boton, false)
	await _espera(70)
	_comprueba("una barrera la rompe (%.0f, paradas %d)" % [lejos.vida, d.paradas], is_equal_approx(lejos.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(90)
	# una pared tambien
	t.recarga = 0.0
	lejos.global_position = j.global_position + Vector3(0, 0, -7.5)
	var pared := j.global_position.z - 5.0
	var w := _pared(j, 5.0)
	await _espera(5)
	_toca(1, boton, true)
	await _espera(26)
	_toca(1, boton, false)
	var hondo := INF
	for k in 70:
		await _espera(1)
		for q in juego.find_children("*", "GambitoTorre", true, false):
			hondo = minf(hondo, q.global_position.z - pared)
	_comprueba("y una pared: no pasa de ahi (%.2f m antes) ni hiere al otro lado (%.0f)" % [hondo, lejos.vida], hondo > 0.8 and hondo < 1.4 and is_equal_approx(lejos.vida, 80.0) and _libre(j))
	w.queue_free()
	await _espera(60)
	# diez segundos con el dedo puesto: se acaba sola
	t.recarga = 0.0
	lejos.global_position = Vector3(0, 0, 60)
	var dura := 0
	_toca(1, boton, true)
	for k in 600:
		await _espera(1)
		if t._bajando and dura == 0:
			dura = k
	_comprueba("aguanta %.1f s arriba como mucho y baja" % (dura / 60.0), dura > 290 and dura < 330 and _libre(j))
	_toca(1, boton, false)
	await _espera(10)
	# le paran el tiempo arriba: se queda quieto y luego sigue
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(40)
	var alto := j.global_position
	j.tempo = 0.0
	await _espera(30)
	var quieto := j.global_position
	j.tempo = 0.25
	await _espera(30)
	j.tempo = 1.0
	_comprueba("con el tiempo parado se queda donde estaba (%.2f m)" % quieto.y, quieto.is_finite() and quieto.distance_to(alto) < 0.01 and j.global_position.distance_to(alto) < 0.05)
	_toca(1, boton, false)
	await _espera(120)
	_comprueba("y luego baja y acaba", _libre(j))
	# lo encierran arriba
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(40)
	j.preso = true
	await _espera(10)
	j.preso = false
	_toca(1, boton, false)
	await _espera(120)
	_comprueba("si lo encierran arriba, cae y no queda nada puesto", _libre(j) and _nada())
