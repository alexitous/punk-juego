extends "res://pruebas/base_prueba.gd"
## Muro lanzado: un toque y sale en el mismo instante, vuela 14 m, da un solo golpe por enemigo, lo arrastra y se rompe.

var _antes := {}
var _cruces := 0
var _bolas := 0


func _ariete() -> Ariete:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		if n is Ariete and n.bloquea():
			return n
	return null


## Cuenta cada cruce del muro, visto desde el propio muro, que se mueve. Cuentas propias, sin usar las suyas
func _vigila(m: Ariete) -> void:
	for n in juego.get_children():
		if not (n is Enemigo or n is Proyectil):
			continue
		var q: Vector3 = m.sitio.affine_inverse() * n.global_position
		if absf(q.x) < Ariete.LADO * 0.5 and q.y < Ariete.LADO and _antes.has(n) and _antes[n] * q.z < 0.0:
			if n is Enemigo:
				_cruces += 1
			else:
				_bolas += 1
		_antes[n] = q.z


func _bola(de: Luchador, desde: Vector3, v: Vector3) -> void:
	var p := Proyectil.new()
	p.de = de
	juego.add_child(p)
	p.global_position = desde
	p.reset_physics_interpolation()
	p.velocidad = v


func _pon(e: Enemigo, donde: Vector3) -> void:
	e.despierto = false
	e.global_position = donde
	e.empuje = Vector3.ZERO
	e.vida = e.vida_maxima
	e._hace = Enemigo.Hace.ESPERA
	e.reset_physics_interpolation()


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var peg: Enemigo = juego.enemigos[0]
	var lan: Enemigo = juego.enemigos[1]
	var tec: Tecnica = j.repertorio.actuales()[2]
	var boton := b.centro(2)
	juego.camara.guinada = 0.0
	j.rumbo = PI
	_pon(peg, Vector3(-0.7, 0, -5.4))
	_pon(lan, Vector3(-0.4, 0, -8.4))
	await _espera(40)
	_comprueba("el tercer hueco es el muro lanzado y esta libre", tec.id == "ariete" and tec.lista)
	juego.seleccion.elige(peg)
	await _espera(2)
	# un toque: aparece ya en marcha
	var pasos := 0
	_toca(1, boton, true)
	while _ariete() == null and pasos < 30:
		await get_tree().process_frame
		pasos += 1
	var m := _ariete()
	_comprueba("sale en %d cuadro(s) desde el toque" % pasos, m != null and pasos <= 2)
	if m == null:
		return
	while m.recorrido <= 0.0 and pasos < 30:
		await get_tree().process_frame
		pasos += 1
	_comprueba("y a los %d cuadros ya esta avanzando, sin carga" % pasos, pasos <= 3)
	_toca(1, boton, false)
	_comprueba("el jugador queda libre y empieza la recarga de %.1f s" % tec.recarga, not tec.activa and j.repertorio.en_marcha() == null and tec.recarga > 4.8)
	# vuelo
	var hacia := m.sitio.basis.z
	var sale := m.sitio.origin - hacia * m.recorrido
	var d := peg.global_position - sale
	_comprueba("va derecho al elegido (%.2f)" % hacia.dot(Vector3(d.x, 0, d.z).normalized()), hacia.dot(Vector3(d.x, 0, d.z).normalized()) > 0.99)
	var vidas := {peg: peg.vida, lan: lan.vida}
	var golpes := {peg: 0, lan: 0}
	var quitada := {peg: 0.0, lan: 0.0}
	var desde := {peg: peg.global_position, lan: lan.global_position}
	var antes := m.sitio.origin
	var ultimo := antes
	var cuando := Engine.get_physics_frames()
	var arranca := cuando
	var rapidez := []
	var p0 := m.paradas
	var hechas := 0
	_bola(lan, m.sitio * Vector3(1.4, 1.3, 8.0), -hacia * 11.0)
	_bola(lan, m.sitio * Vector3(-1.5, 1.3, 11.0), -hacia * 60.0)
	while _ariete() == m and cuando - arranca < 200:
		await get_tree().process_frame
		_vigila(m)
		var ahora := Engine.get_physics_frames()
		if ahora > cuando and m.bloquea():
			rapidez.append(m.sitio.origin.distance_to(antes) * 60.0 / (ahora - cuando))
		cuando = ahora
		antes = m.sitio.origin
		ultimo = antes
		for e: Enemigo in vidas:
			if e.vida < vidas[e] - 0.01:
				golpes[e] += 1
				quitada[e] += vidas[e] - e.vida
			vidas[e] = e.vida
		if hechas == 0 and m.recorrido > 1.2:
			hechas = 1
			await _foto("01_sale")
		elif hechas == 1 and golpes[peg] > 0:
			hechas = 2
			await _foto("02_golpea")
		elif hechas == 2 and golpes[lan] > 0 and m.recorrido > 9.0:
			hechas = 3
			await _foto("03_arrastra")
	_comprueba("recorre %.2f m en %.2f s" % [sale.distance_to(ultimo), (cuando - arranca + 1) / 60.0], absf(sale.distance_to(ultimo) - 14.0) < 0.05 and (cuando - arranca + 1) / 60.0 < 0.7)
	_comprueba("a %.1f m/s desde el primer paso" % rapidez[0], rapidez[0] > 23.0 and rapidez.max() < 25.0)
	_comprueba("un solo golpe de 28 a cada uno: %s, %s" % [golpes.values(), quitada.values()], golpes[peg] == 1 and golpes[lan] == 1 and absf(quitada[peg] - 28.0) < 0.1 and absf(quitada[lan] - 28.0) < 0.1)
	_comprueba("volando para las dos bolas: %d" % (m.paradas - p0), m.paradas - p0 >= 2 and _bolas == 0)
	_comprueba("nadie lo cruza: %d" % _cruces, _cruces == 0)
	await _espera(7)
	_comprueba("se rompe donde se paro (%.3f m)" % m.global_position.distance_to(ultimo), m.global_position.distance_to(ultimo) < 0.001)
	await _foto("04_se_rompe")
	await _espera(50)
	for e: Enemigo in desde:
		var r: Vector3 = e.global_position - desde[e]
		_comprueba("arrastra al enemigo %.1f m hacia delante (%.1f de lado)" % [r.dot(hacia), absf(r.dot(hacia.cross(Vector3.UP)))], r.dot(hacia) > 4.0)
	_comprueba("al final desaparece y la camara vuelve", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty() and juego.camara.aleja == 0.0)
	# recarga
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	_comprueba("en recarga (%.1f s) no sale otro" % tec.recarga, _ariete() == null)
	# a un lado y con el joystick hacia otro: se vuelve hacia el elegido
	tec.recarga = 0.0
	_antes.clear()
	_pon(peg, j.global_position + Vector3(-5.0, 0, -1.5))
	_pon(lan, j.global_position + Vector3(0, 0, -30.0))
	juego.seleccion.elige(peg)
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(60, -60), 5)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	m = _ariete()
	d = peg.global_position - j.global_position
	_comprueba("andando hacia otro lado tambien va al elegido", m != null and m.sitio.basis.z.dot(Vector3(d.x, 0, d.z).normalized()) > 0.98)
	await _espera(3)
	await _foto("05_de_lado")
	_toca(0, joy, false)
	await _espera(60)
	# sin nadie delante: hacia donde mira. Y con el muro en el aire se levanta el domo
	tec.recarga = 0.0
	juego.seleccion.elige(null)
	_pon(peg, j.global_position + Vector3(0, 0, 40.0))
	_pon(lan, j.global_position + Vector3(3, 0, 40.0))
	await _espera(4)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	m = _ariete()
	_comprueba("sin nadie sale hacia donde mira", m != null and m.sitio.basis.z.dot(Vector3(sin(j.rumbo), 0, cos(j.rumbo))) > 0.98)
	_toca(1, b.centro(0), true)
	await _espera(4)
	_comprueba("con el muro volando ya puede levantar el domo", j.repertorio.en_marcha() != null and j.repertorio.en_marcha().id == "domo" and _ariete() == m)
	await _espera(8)
	await _foto("06_domo_y_muro")
	await _espera(80)
	_comprueba("y la camara sigue lejos con el domo puesto", juego.camara.aleja > 2.0)
	_toca(1, b.centro(0), false)
	await _espera(40)
	# pegado al cuerpo: lo saca por delante y lo golpea
	tec.recarga = 0.0
	_antes.clear()
	_cruces = 0
	_pon(peg, j.global_position + Vector3(sin(j.rumbo), 0, cos(j.rumbo)) * 0.75)
	juego.seleccion.elige(peg)
	await _espera(2)
	var v := peg.vida
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	m = _ariete()
	for k in 40:
		await get_tree().process_frame
		if _ariete() == m and m != null:
			_vigila(m)
	_comprueba("a quien esta pegado al cuerpo tambien se lo lleva (%.0f de vida, %.1f m)" % [v - peg.vida, peg.global_position.distance_to(j.global_position)], absf(v - peg.vida - 28.0) < 0.1 and peg.global_position.distance_to(j.global_position) > 5.0 and _cruces == 0)
	await _espera(60)
	_comprueba("no queda ninguna barrera", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty() and juego.camara.aleja == 0.0)
