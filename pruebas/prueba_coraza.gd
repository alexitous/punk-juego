extends "res://pruebas/base_prueba.gd"
## Coraza: aguanta seis segundos, se enciende con los golpes, deja usar lo demas y revienta devolviendo lo parado. Los estados vuelven siempre.


func _pulsa_corto(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


func _placas(j: Jugador) -> int:
	var n := 0
	for h: String in GeodaCoraza.PARTES:
		n += int(j.transforma.arma(h) != null)
	return n


func _sano(j: Jugador) -> bool:
	return is_equal_approx(j.encaja, 1.0) and is_equal_approx(j.aplomo, 1.0)


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("geoda")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaCoraza = j.repertorio.actuales()[2]
	juego.camara.guinada = j.rumbo + 0.5
	juego.camara.cabeceo = 0.10
	juego.camara.distancia = 2.7
	await _espera(10)
	await _pulsa_corto(2)
	await _espera(7)
	await _foto("1_crece")
	_comprueba("protege desde el primer momento", is_equal_approx(j.encaja, 0.3) and j.aplomo == 0.0)
	await _espera(40)
	await _foto("2_puesta")
	_comprueba("siete placas y no se queda activa", _placas(j) == 7 and j.repertorio.en_marcha() == null)
	juego.camara.guinada = j.rumbo + PI - 0.5
	await _espera(2)
	await _foto("3_espalda")
	# anda al 80 %
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -98), 4)
	await _espera(50)
	_comprueba("anda al 80 %% (%.2f m/s)" % j.rapidez, j.rapidez > Jugador.TROTA * 0.70 and j.rapidez < Jugador.TROTA * 0.86)
	await _foto("4_andando")
	_toca(0, joy + Vector2(0, -98), false)
	await _espera(20)
	# golpes: pierde poco, no se mueve y los cristales se encienden
	var p0 := j.global_position
	var v0 := j.vida
	j.recibe(10.0, Vector3.BACK, 8.0)
	await _espera(10)
	_comprueba("de 10 pierde 3 y no lo mueven (%.1f)" % (v0 - j.vida), is_equal_approx(v0 - j.vida, 3.0) and j.global_position.distance_to(p0) < 0.02)
	_comprueba("apunta lo parado (%.1f)" % t.coraza.parado, is_equal_approx(t.coraza.parado, 7.0))
	for k in 5:
		j.recibe(10.0, Vector3.BACK, 8.0)
		await _espera(8)
	juego.camara.guinada = j.rumbo + 0.5
	await _espera(2)
	await _foto("5_encendida")
	# con ella puesta se puede usar otra
	await _pulsa_corto(0)
	await _espera(4)
	_comprueba("con la coraza puesta puede dar punos", j.repertorio.en_marcha() == j.repertorio.actuales()[0] and t.puesta())
	await _espera(40)
	# otro toque: revienta
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(2.4, 0, 0.6), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + Vector3(-2.0, 0, -2.0), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0.0, 0, -5.2), false)
	juego.camara.distancia = 4.6
	juego.camara.cabeceo = 0.32
	await _espera(20)
	_comprueba("sigue puesta", t.puesta())
	var toca := t.coraza.dano()
	var da := a.global_position.distance_to(j.global_position)
	await _pulsa_corto(2, 1)
	await _espera(3)
	await _foto("6_revienta")
	await _espera(8)
	await _foto("7_trozos")
	_comprueba("devuelve 12 mas el 60 %% de 42 (%.1f; quedan %.1f y %.1f)" % [toca, a.vida, b.vida], is_equal_approx(toca, 12.0 + 42.0 * 0.6) and is_equal_approx(a.vida, 80.0 - toca) and is_equal_approx(b.vida, 80.0 - toca))
	_comprueba("al que esta a 5 m no le llega", is_equal_approx(c.vida, 80.0))
	await _espera(20)
	_comprueba("los empuja (%.2f m)" % (a.global_position.distance_to(j.global_position) - da), a.global_position.distance_to(j.global_position) > da + 1.0)
	_comprueba("los estados vuelven", _sano(j) and j.repertorio.en_marcha() == null)
	_comprueba("recarga desde que revienta (%.1f)" % t.recarga, t.recarga > 11.0 and t.recarga <= 12.0)
	await _pulsa_corto(2)
	await _espera(5)
	_comprueba("en recarga no sale", not t.puesta())
	await _espera(70)
	_comprueba("no queda nada puesto", _placas(j) == 0 and juego.find_children("*", "GeodaCoraza", true, false).is_empty() and juego.find_children("*", "GeodaTrozos", true, false).is_empty() and juego.find_children("*", "GeodaRaja", true, false).is_empty())
	# se acaba sola a los seis segundos y con el tope de 45
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(2.0, 0, 0)
	b.global_position = Vector3(0, 0, 50)
	await _pulsa_corto(2)
	var dura := 0
	for k in 420:
		await _espera(1)
		if k % 40 == 0 and k < 330:
			j.recibe(14.0, Vector3.BACK, 1.0)
		if not t.puesta():
			dura = k + 3
			break
	_comprueba("revienta sola a los %.2f s" % (dura / 60.0), dura > 350 and dura < 370)
	_comprueba("con el tope de 45 (le quedan %.0f)" % a.vida, is_equal_approx(a.vida, 35.0))
	_comprueba("y los estados vuelven", _sano(j))
	# una barrera protege del estallido
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(3.2, 0, 0)
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(20)
	await _pulsa_corto(2)
	await _espera(40)
	await _pulsa_corto(2)
	await _espera(5)
	_comprueba("una barrera protege del estallido (%.0f)" % a.vida, is_equal_approx(a.vida, 80.0) and not t.puesta())
	d.deshace()
	# cambiar de fruta con ella puesta
	await _espera(60)
	t.recarga = 0.0
	await _pulsa_corto(2)
	await _espera(40)
	_comprueba("cambia de fruta con la coraza puesta", t.puesta() and j.come("panal"))
	await _espera(40)
	_comprueba("y los estados vuelven igual", _sano(j) and _placas(j) == 0)
