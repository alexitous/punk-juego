extends "res://pruebas/prueba_pendulo.gd"
## Campanada: se carga plantado hasta tres veces y al soltar suena una tras otra; hiere, aturde y la ultima empuja.


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("pendulo")
	await _limpia()
	await _espera(15)
	var t: Tecnica = j.repertorio.actuales()[4]
	_comprueba("la campanada esta abierta", t.lista and t.id == "campanada")
	# soltar antes de la primera
	_toca(1, juego.botonera.centro(4), true)
	await _espera(1)
	_toca(1, juego.botonera.centro(4), false)
	await _espera(2)
	_comprueba("soltar en el acto la cancela con media recarga (%.1f)" % t.recarga, j.repertorio.en_marcha() == null and t.recarga > 5.8 and t.recarga <= 6.0)
	await _espera(45)
	_comprueba("y no deja nada", _hay(PenduloCampanada) == 0 and is_nan(j.apunta) and j._postura_meta == 0.0)
	# tres campanadas con el dedo puesto; a 2, a 5,5 y a 8 m
	t.recarga = 0.0
	var a := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.6, 0, -1.6), false)
	var b := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-3.2, 0, -4.4), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(5.0, 0, -6.5), false)
	_camara(0.0, 0.42, 3.6)
	await _espera(10)
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -90), 3)
	_toca(1, juego.botonera.centro(4), true)
	await _espera(20)
	var p0 := j.global_position
	await _foto("01_se_dibuja")
	await _espera(42)
	var r: PenduloCampanada = null
	for n in juego.get_children():
		if n is PenduloCampanada:
			r = n
	_comprueba("a 0,8 s, una", r != null and r.cargadas == 1)
	await _foto("02_una")
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("cargando no se lanza otra", _hay(PenduloAgujas) == 0 and j.repertorio.en_marcha() == t)
	await _espera(92)
	_comprueba("a 2,4 s, tres", r.cargadas == 3)
	await _foto("03_tres")
	await _espera(300)
	_comprueba("no pasa de tres y sigue plantado (%.2f m)" % j.global_position.distance_to(p0), r.cargadas == 3 and j.global_position.distance_to(p0) < 0.25 and a.vida == 80.0)
	_toca(0, joy + Vector2(0, -90), false)
	_toca(1, juego.botonera.centro(4), false)
	await _espera(9)
	await _foto("04_primera")
	await _espera(8)
	_comprueba("la primera: 11 a los de dentro (%.0f, %.0f) y nada al de fuera (%.0f)" % [a.vida, b.vida, c.vida], is_equal_approx(a.vida, 69.0) and is_equal_approx(b.vida, 69.0) and is_equal_approx(c.vida, 80.0))
	var da := a.global_position.distance_to(j.global_position)
	await _espera(33)
	await _foto("05_ultima")
	await _espera(20)
	_comprueba("las tres: 33 (%.0f, %.0f)" % [a.vida, b.vida], is_equal_approx(a.vida, 47.0) and is_equal_approx(b.vida, 47.0) and is_equal_approx(c.vida, 80.0))
	_comprueba("la ultima empuja (%.1f m)" % (a.global_position.distance_to(j.global_position) - da), a.global_position.distance_to(j.global_position) - da > 0.8)
	_comprueba("recarga de doce", t.recarga > 10.0 and t.recarga <= 12.0)
	await _espera(60)
	_comprueba("no queda nada", _hay(PenduloCampanada) == 0 and j.repertorio.en_marcha() == null and is_nan(j.apunta) and j._postura_meta == 0.0)
	# aturde 0,7 s: uno que venia se para
	t.recarga = 0.0
	b.global_position = Vector3(200, 0, 200)
	c.global_position = Vector3(200, 0, 210)
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0.0, 0.0, -5.0)
	a.despierto = true
	_toca(1, juego.botonera.centro(4), true)
	await _espera(52)
	_toca(1, juego.botonera.centro(4), false)
	await _espera(24)
	_comprueba("una sola: 11 (%.0f)" % a.vida, is_equal_approx(a.vida, 69.0))
	a.empuje = Vector3.ZERO
	var z := a.global_position
	await _espera(24)
	_comprueba("aturdido no anda (%.2f m)" % a.global_position.distance_to(z), a.global_position.distance_to(z) < 0.05)
	await _espera(60)
	_comprueba("y luego sigue", a.global_position.distance_to(z) > 0.3)
	a.despierto = false
	# una barrera lo protege
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0.0, 0.0, -4.5)
	var m := _muro(j.global_position.z - 2.5, a)
	_toca(1, juego.botonera.centro(4), true)
	await _espera(52)
	_toca(1, juego.botonera.centro(4), false)
	await _espera(40)
	_comprueba("una barrera la para", is_equal_approx(a.vida, 80.0) and m.paradas == 1)
	m.queue_free()
	# la aplicacion pierde el foco a media carga
	await _espera(40)
	t.recarga = 0.0
	_toca(1, juego.botonera.centro(4), true)
	await _espera(60)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(110)
	_comprueba("sin foco se suelta sola", j.repertorio.en_marcha() == null and _hay(PenduloCampanada) == 0 and is_nan(j.apunta))
	_toca(1, juego.botonera.centro(4), false)
