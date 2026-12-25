extends "res://pruebas/base_prueba.gd"
## Tenaza: un toque, dos barreras cuadradas a los lados del enemigo elegido que se cierran y lo aplastan una sola vez.


func _tenaza() -> Tenaza:
	var l: Array[Node] = juego.find_children("*", "Tenaza", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion() and n.presa != null)
	return l[0] if l else null


func _barreras() -> int:
	return get_tree().get_nodes_in_group(Barrera.GRUPO).size()


func _pulsa(boton: Vector2) -> void:
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)


## Metros de cada losa a la presa, con signo: a la izquierda y a la derecha de la pantalla
func _lados(t: Tenaza) -> Array:
	return t._losas.map(func(l: Losa) -> float: return (l.sitio.origin - t.presa.global_position).dot(juego.camara.lente.global_basis.x))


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
	var tec: TecnicaTenaza = j.repertorio.actuales()[4]
	var boton := b.centro(4)
	await _espera(20)
	_comprueba("el quinto hueco es la tenaza y esta libre", tec.id == "tenaza" and tec.lista)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.26
	j.rumbo = PI
	# sin nadie a la vista
	_pon(peg, Vector3(0, 0, 40))
	_pon(lan, Vector3(3, 0, 40))
	await _espera(20)
	await _pulsa(boton)
	_comprueba("sin objetivo no sale ni gasta recarga", _tenaza() == null and not tec.activa and tec.recarga == 0.0 and _barreras() == 0)
	# el elegido, con otro pegado a el y un tercero fuera
	var ter := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(5.2, 0, -6.4), false)
	_pon(lan, Vector3(0.6, 0, -6.5))
	_pon(peg, Vector3(1.5, 0, -6.9))
	juego.seleccion.elige(lan)
	await _espera(30)
	_toca(1, boton, true)
	await _espera(1)
	var cuadro := Engine.get_physics_frames()
	await _espera(1)
	_toca(1, boton, false)
	var t := _tenaza()
	_comprueba("un toque saca dos barreras", t != null and t._losas.size() == 2 and _barreras() == 2)
	if t == null:
		return
	_comprueba("sobre el enemigo elegido", t.presa == lan and lan.preso)
	_comprueba("son cuadradas: %.1f x %.1f m" % [t._losas[0].lado, t._losas[0].lado], is_equal_approx(t._losas[0].lado, Tenaza.LADO))
	var l0 := _lados(t)
	_comprueba("una a cada lado, a la misma distancia (%.2f y %.2f m)" % l0, l0[0] < -2.0 and l0[1] > 2.0 and absf(l0[0] + l0[1]) < 0.05)
	var vidas := {lan: lan.vida, peg: peg.vida, ter: ter.vida}
	var golpes := {lan: 0, peg: 0, ter: 0}
	var fotos := {4: "1_nacen", 17: "2_se_acercan", 27: "3_encima", 33: "4_casi"}
	var juntas := 9.0
	var lejos := absf(l0[0])
	var vuelven := false
	var tarda := 0
	var talla := 9.0
	var quieto := lan.global_position
	var movido := 0.0
	for k in 70:
		await get_tree().process_frame
		if not is_instance_valid(t) or t._suelto:
			break
		var ahora := absf(_lados(t)[0])
		if k > 14 and ahora > lejos + 0.001:
			vuelven = true
		lejos = ahora
		juntas = minf(juntas, ahora)
		movido = maxf(movido, lan.global_position.distance_to(quieto))
		talla = minf(talla, lan._modelo.scale.x)
		for e: Enemigo in vidas:
			if e.vida < vidas[e] - 0.01:
				golpes[e] += 1
			vidas[e] = e.vida
		if tarda == 0 and golpes[lan] > 0:
			tarda = Engine.get_physics_frames() - cuadro
			await _foto("5_aplasta")
		if fotos.has(k):
			await _foto(fotos[k])
		if tarda > 0 and k == 45:
			await _foto("6_aprietan")
	_comprueba("se acercan sin volverse atras hasta juntarse (a %.2f m)" % juntas, not vuelven and juntas < 0.2)
	_comprueba("lo aplastan a los %.2f s" % (tarda / 60.0), tarda / 60.0 > 0.4 and tarda / 60.0 < 0.75)
	_comprueba("no se escapa: se mueve %.2f m" % movido, movido < 0.05)
	_comprueba("queda chafado (ancho x%.2f)" % talla, talla < 0.35)
	_comprueba("un golpe de 34 a el y al que estaba en medio, nada al de fuera: %s" % [golpes.values()], golpes[lan] == 1 and golpes[peg] == 1 and golpes[ter] == 0 and absf(lan.vida - 46.0) < 0.1)
	for k in 90:
		if not tec.activa and j.repertorio.en_marcha() == null:
			break
		await get_tree().process_frame
	_comprueba("el jugador queda libre y empieza la recarga (%.1f s)" % tec.recarga, not tec.activa and j.repertorio.en_marcha() == null and tec.recarga > 5.0)
	await _espera(6)
	await _foto("7_se_rompen")
	_comprueba("al abrirse los suelta", not lan.preso and not peg.preso)
	await _espera(60)
	_comprueba("no queda ninguna barrera y recuperan la forma", _barreras() == 0 and _tenaza() == null and lan._modelo.scale.is_equal_approx(Vector3.ONE) and peg._modelo.scale.is_equal_approx(Vector3.ONE))
	_comprueba("la camara vuelve a su sitio", juego.camara.aleja == 0.0 and juego.camara.lado == 0.0)
	# en recarga
	await _pulsa(boton)
	_comprueba("en recarga no sale otra", _tenaza() == null and _barreras() == 0)
	# la presa cae por otra cosa antes de que se cierren
	tec.recarga = 0.0
	_pon(lan, Vector3(0.0, 0, -5.0))
	_pon(peg, Vector3(-9.0, 0, -6.9))
	juego.seleccion.elige(lan)
	await _espera(10)
	await _pulsa(boton)
	await _espera(8)
	lan.recibe(200.0, Vector3.FORWARD, 0.0)
	await _espera(60)
	_comprueba("si cae antes, se abren y no lo dejan preso", not lan.preso and _barreras() == 0 and not tec.activa)
	# de lado, andando, y con una bola que llega a una de las losas
	tec.recarga = 0.0
	await _espera(200)
	_pon(lan, Vector3(-4.5, 0, -4.5))
	juego.seleccion.elige(lan)
	await _espera(20)
	await _pulsa(boton)
	t = _tenaza()
	_comprueba("tambien sale hacia un lado", t != null and t.presa == lan)
	if t:
		await _espera(14)
		await _foto("8_de_lado")
		_comprueba("el jugador se vuelve hacia la presa", absf(wrapf(j.rumbo - atan2(-4.5 - j.global_position.x, -4.5 - j.global_position.z), -PI, PI)) < 0.35)
	await _espera(90)
	# lejos
	tec.recarga = 0.0
	_pon(lan, Vector3(0, 0, j.global_position.z - 19.0))
	juego.seleccion.elige(lan)
	await _espera(10)
	await _pulsa(boton)
	_comprueba("a 19 m avisa y no gasta recarga", _tenaza() == null and tec.recarga == 0.0)
