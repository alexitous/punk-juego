extends "res://pruebas/base_prueba.gd"
## Rafaga: la mano se vuelve canon y vuelve, apunta sola, dispara al ritmo previsto, se anda apuntando, se recalienta y una barrera la para.

const BOTON := 1

var _aparte := Camera3D.new()


## Foto con otra camara, sin controles: gira `az` alrededor de `centro` (0 delante del personaje, PI detras)
func _cerca(nombre: String, centro: Vector3, az: float, alto: float, lejos: float, lente := 32.0) -> void:
	var j: Jugador = juego.jugador
	var a := j.rumbo + az
	_aparte.fov = lente
	_aparte.global_position = centro + Vector3(sin(a) * lejos, alto, cos(a) * lejos)
	_aparte.look_at(centro)
	_aparte.current = true
	juego.entrada.get_parent().visible = false
	await _foto(nombre)
	juego.entrada.get_parent().visible = true
	juego.camara.lente.current = true


func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n is Remaches or n is Explosion.Nube)


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var malo: Enemigo = juego.enemigos[0]
	var otro: Enemigo = juego.enemigos[1]
	juego.add_child(_aparte)
	await _come("forja")
	var r: TecnicaRafaga = j.repertorio.fruta[BOTON]
	# un enemigo quieto a 8 m, un poco a la izquierda, y el otro fuera de alcance
	for e: Enemigo in [malo, otro]:
		e.set_physics_process(false)
	malo.global_position = Vector3(-2.0, 0.0, -7.7)
	otro.global_position = Vector3(4.0, 0.0, -40.0)
	await _espera(40)
	var esq := j.transforma.get_skeleton()
	var mano := esq.find_bone(TecnicaRafaga.MANO)
	# la talla del hueso solo se puede leer mientras se modifica el esqueleto
	var talla := [1.0]
	j.transforma.modification_processed.connect(func() -> void: talla[0] = esq.get_bone_pose_scale(mano).x)
	_comprueba("el hueco de Rafaga sale desbloqueado", r.lista and r.puede())
	await _foto("00_inicio")

	# tocar y soltar enseguida
	_toca(1, b.centro(BOTON), true)
	await _espera(2)
	_toca(1, b.centro(BOTON), false)
	await _espera(40)
	_comprueba("tocar y soltar no deja nada puesto", j.transforma.arma(TecnicaRafaga.MANO) == null and _restos().is_empty() and is_nan(j.apunta) and malo.vida == malo.vida_maxima)
	_comprueba("la mano vuelve a su tamano (%.2f)" % talla[0], is_equal_approx(talla[0], 1.0))

	# mantener
	_toca(1, b.centro(BOTON), true)
	await _espera(6)
	await _foto("01_brota")
	while r.remaches == null or r.remaches.salidas == 0:
		await get_tree().process_frame
	_comprueba("la mano se transforma antes del primer disparo", j.transforma.lista(TecnicaRafaga.MANO) and talla[0] < 0.05)
	var m := r.remaches
	var boca := r.canon.boca.global_position
	_comprueba("dispara desde la boca (a %.2f m) y la boca esta a %.2f m de la muneca" % [m._antes[0].distance_to(boca), boca.distance_to(r.canon.global_position)], m._antes[0].distance_to(boca) < 0.12 and boca.distance_to(r.canon.global_position) > 0.6)
	var recto := (malo.pecho() - boca).normalized().dot(r.canon.boca.global_basis.y.normalized())
	_comprueba("los tubos miran al blanco (%.1f grados)" % rad_to_deg(acos(minf(1.0, recto))), recto > 0.997)
	var n0 := m.salidas
	var v0 := malo.vida
	var d0 := m.dados
	await _foto("02_detras")
	await _espera(24)
	while not r.canon.destello.visible:
		await get_tree().process_frame
	await _cerca("03_lado", j.global_position + Vector3(0.0, 1.15, 0.0) + j.global_basis.z * 0.9, -PI * 0.5, 0.25, 5.4)
	while r._fuego < 1.0:
		await get_tree().process_frame
	_comprueba("en un segundo: %d remaches" % (m.salidas - n0), absi(m.salidas - n0 - 9) <= 1)
	await _espera(18)
	_comprueba("dan en el blanco: %d de %d" % [m.dados - d0, m.salidas - n0], m.dados - d0 >= (m.salidas - n0) * 0.6)
	_comprueba("cada uno quita 2,5 (%.1f en total)" % (v0 - malo.vida), is_equal_approx(v0 - malo.vida, (m.dados - d0) * TecnicaRafaga.DANO))
	# otra habilidad a la vez
	_toca(2, b.centro(2), true)
	await _espera(3)
	_toca(2, b.centro(2), false)
	_comprueba("disparando no se puede lanzar otra", j.repertorio.en_marcha() == r and not j.repertorio.fruta[2].activa)
	# andar de lado y hacia atras
	malo.vida = malo.vida_maxima
	var joy := Vector2(210.0, b.size.y - 260.0)
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(95, 0), 5)
	await _espera(34)
	var al_blanco := malo.global_position - j.global_position
	var desvio := absf(wrapf(atan2(al_blanco.x, al_blanco.z) - j.rumbo, -PI, PI))
	_comprueba("anda de lado apuntando (%.2f m, %.2f m/s, desvio %.2f)" % [j.global_position.x - p0.x, j.rapidez, desvio], j.global_position.x - p0.x > 0.8 and j.rapidez < Jugador.TROTA * TecnicaRafaga.PASO + 0.01 and desvio < 0.12)
	await _foto("04_de_lado")
	p0 = j.global_position
	await _mueve(0, joy + Vector2(95, 0), joy + Vector2(0, 95), 5)
	await _espera(26)
	al_blanco = malo.global_position - j.global_position
	desvio = absf(wrapf(atan2(al_blanco.x, al_blanco.z) - j.rumbo, -PI, PI))
	_comprueba("anda hacia atras apuntando (%.2f m, desvio %.2f)" % [j.global_position.z - p0.z, desvio], j.global_position.z - p0.z > 0.5 and desvio < 0.12)
	_toca(0, joy + Vector2(0, 95), false)
	# soltar
	var gastado := r._fuego / TecnicaRafaga.AGUANTA
	_toca(1, b.centro(BOTON), false)
	await _espera(2)
	var n1 := m.salidas
	_comprueba("al soltar para, con recarga corta (%.2f s tras gastar %.0f %%)" % [r.espera, gastado * 100.0], not r.activa and r.espera > 0.3 and r.espera < 2.0)
	await _espera(20)
	_comprueba("y no sale ninguno mas", not is_instance_valid(m) or m.salidas == n1)
	await _espera(30)
	_comprueba("la mano vuelve", j.transforma.arma(TecnicaRafaga.MANO) == null and is_equal_approx(talla[0], 1.0))
	while r.recarga > 0.0:
		await get_tree().process_frame

	# hasta recalentarse
	malo.vida = malo.vida_maxima
	malo.vida_maxima = 500.0
	malo.vida = 500.0
	_toca(1, b.centro(BOTON), true)
	await _espera(3)
	m = r.remaches
	var canon := r.canon
	var pasos := 0
	while r.activa and pasos < 400:
		await get_tree().process_frame
		pasos += 1
		if pasos == 225:
			await _cerca("05_rojo", canon.boca.global_position - j.global_basis.z * 0.25, -PI * 0.72, 0.45, 2.3, 30.0)
	_comprueba("se recalienta a los %.1f s de pulsar, con %d remaches" % [(pasos + 3) / 60.0, m.salidas], absf((pasos + 3) / 60.0 - 4.2) < 0.15 and m.salidas == 40)
	_comprueba("y recarga 3 s", is_equal_approx(r.espera, 3.0))
	await _espera(12)
	await _cerca("06_humo", j.global_position + Vector3(0.0, 1.1, 0.0), -PI * 0.65, 0.3, 4.2)
	await _foto("07_recalentado")
	await _espera(80)
	_comprueba("la mano vuelve tras echar humo", j.transforma.arma(TecnicaRafaga.MANO) == null)
	_toca(1, b.centro(BOTON), false)
	_toca(1, b.centro(BOTON), true)
	await _espera(3)
	_comprueba("recargando no dispara", not r.activa)
	_toca(1, b.centro(BOTON), false)
	while r.recarga > 0.0:
		await get_tree().process_frame

	# barrera enemiga
	var domo := Domo.new()
	domo.duenno = malo
	juego.add_child(domo)
	await _espera(20)
	v0 = malo.vida
	_toca(1, b.centro(BOTON), true)
	await _espera(60)
	m = r.remaches
	await _foto("08_barrera")
	_comprueba("una barrera para los remaches (%d parados)" % m.parados, m.parados >= 4 and domo.paradas == m.parados and malo.vida == v0)
	domo.deshace()
	# justo delante: que se vea a quien dispara
	malo.global_position = j.global_position - Vector3(sin(juego.camara.guinada), 0.0, cos(juego.camara.guinada)) * 9.0
	malo.vida = malo.vida_maxima
	await _espera(40)
	while r.canon and not r.canon.destello.visible:
		await get_tree().process_frame
	await _foto("08b_delante")
	# sin nadie delante: al frente de la camara
	malo.global_position = Vector3(0.0, 0.0, 30.0)
	juego.camara.guinada = 0.7
	await _espera(50)
	_comprueba("sin blanco dispara al frente de la camara (%.2f)" % absf(wrapf(j.rumbo - 0.7 - PI, -PI, PI)), absf(wrapf(j.rumbo - 0.7 - PI, -PI, PI)) < 0.05)
	await _foto("09_sin_blanco")
	# perder el foco
	b._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(2)
	_comprueba("al perder el foco deja de disparar", not r.activa)
	_toca(1, b.centro(BOTON), false)
	await _espera(100)
	_comprueba("no queda ni canon, ni remaches, ni humo", j.transforma.arma(TecnicaRafaga.MANO) == null and _restos().is_empty() and esq.get_children().filter(func(n: Node) -> bool: return n is Canones).is_empty())
	_comprueba("el personaje queda libre", is_nan(j.apunta) and j._postura_meta == 0.0 and j.repertorio.en_marcha() == null and juego.camara.lado == 0.0)
