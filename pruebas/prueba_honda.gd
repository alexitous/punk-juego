extends "res://pruebas/orbita_comun.gd"
## Honda: agarra a uno, le da una vuelta entera, lo lanza hacia donde mira la camara y le hace 16, y 8 mas si choca con otro. Siempre lo suelta.


func _honda() -> HondaOrbita:
	for n in juego.get_children():
		if n is HondaOrbita:
			return n
	return null


func _suelto(e: Luchador) -> bool:
	return not e.preso and absf(e.global_rotation.x) < 0.01 and absf(e.global_rotation.z) < 0.01


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _prepara()
	var t: Tecnica = j.repertorio.actuales()[2]
	_comprueba("la honda esta abierta", t.lista and t.id == "honda")
	await _pulsa(2)
	_comprueba("sin nadie avisa y no gasta la recarga", t.recarga == 0.0 and _libre() and _hay(HondaOrbita) == 0)
	# a uno que esta a 5 m, con la camara mirando algo de lado
	var e := _saco(Vector3(0.4, 0, -5))
	_camara(0.0, 0.26)
	await _espera(20)
	await _pulsa(2)
	await _espera(3)
	await _foto("1_agarra")
	var h := _honda()
	_comprueba("lanza la honda", h != null and j.repertorio.en_marcha() == t)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("mientras tanto no se lanza otra", j.repertorio.en_marcha() == t and _hay(AnilloOrbita) == 0)
	juego.camara.guinada = 0.5
	var alto := 0.0
	var cerca := 99.0
	var lejos := 0.0
	var pasos := 0
	var fotos := 0
	while is_instance_valid(h) and h.hace in [HondaOrbita.AGARRA, HondaOrbita.GIRA] and pasos < 200:
		await _espera(1)
		pasos += 1
		if h.hace == HondaOrbita.GIRA:
			alto = maxf(alto, e.global_position.y)
			if h.barrido > 2.5:
				cerca = minf(cerca, PiezasOrbita.llano(e.global_position - j.global_position).length())
				lejos = maxf(lejos, PiezasOrbita.llano(e.global_position - j.global_position).length())
			if fotos < 3 and h.barrido > 1.4 + 2.1 * fotos:
				fotos += 1
				await _foto("2_gira_%d" % fotos)
	var sale := e.global_position
	_comprueba("le da una vuelta entera (%.0f grados) en %.2f s" % [rad_to_deg(h.barrido), pasos / 60.0], h.barrido >= TAU * 0.97 and pasos < 110)
	_comprueba("girando a su alrededor (de %.2f a %.2f m) y en el aire (%.2f m)" % [cerca, lejos, alto], cerca > 1.9 and lejos < 3.2 and alto > 0.5)
	await _espera(5)
	await _foto("3_lanza")
	await _espera(10)
	await _foto("4_vuela")
	await _espera(60)
	var va := PiezasOrbita.llano(e.global_position - sale)
	_comprueba("16 de dano (%.0f)" % (80.0 - e.vida), is_equal_approx(80.0 - e.vida, 16.0))
	_comprueba("sale hacia donde mira la camara (%.2f) y llega a %.1f m" % [va.normalized().dot(PiezasOrbita.frente(j)), va.length()], va.normalized().dot(PiezasOrbita.frente(j)) > 0.96 and va.length() > 5.0)
	_comprueba("queda suelto y de pie", _suelto(e) and _libre() and _hay(HondaOrbita) == 0)
	_comprueba("recarga 7 s", t.recarga > 3.0 and t.recarga < 6.0)
	# contra otro: 8 mas a el y 8 al otro
	t.recarga = 0.0
	juego.camara.guinada = 0.0
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(0.3, 0, -4)
	var otro := _saco(j.global_position + Vector3(-1.9, 0, -5.5))
	var otro2 := _saco(j.global_position + Vector3(1.9, 0, -5.5))
	await _espera(10)
	juego.jugador.seleccion.elige(e)
	await _pulsa(2)
	await _espera(68)
	await _foto("5_choca")
	await _espera(70)
	_comprueba("si choca con otro, 8 mas (%.0f), y al otro 8 (%.0f y %.0f)" % [80.0 - e.vida, 80.0 - otro.vida, 80.0 - otro2.vida], is_equal_approx(80.0 - e.vida, 24.0) and is_equal_approx(160.0 - otro.vida - otro2.vida, 8.0))
	_comprueba("todos sueltos", _suelto(e) and _suelto(otro) and _suelto(otro2) and _libre())
	juego.jugador.seleccion.elige(null)
	otro.global_position = Vector3(50, 0, 0)
	otro2.global_position = Vector3(50, 0, 5)
	# con una pared al lado, la vuelta se estrecha y no lo mete dentro
	var pared := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(1.0, 4.0, 14.0)
	pared.add_child(forma)
	pared.position = j.global_position + Vector3(2.1, 2.0, 0.0)
	juego.add_child(pared)
	t.recarga = 0.0
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(-0.3, 0, -4)
	await _espera(10)
	await _pulsa(2)
	var dentro := -99.0
	for k in 130:
		await _espera(1)
		dentro = maxf(dentro, e.global_position.x - (pared.position.x - 0.5))
	_comprueba("no lo mete en la pared (llega a %.2f m de ella)" % -dentro, dentro < -0.2)
	_comprueba("y queda suelto", _suelto(e) and _libre())
	pared.queue_free()
	# un domo ajeno la para
	t.recarga = 0.0
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(0, 0, -5)
	var d := _muro(0.0, e)
	await _espera(10)
	await _pulsa(2)
	await _espera(50)
	_comprueba("un domo la para (%d)" % d.paradas, d.paradas == 1 and e.vida == 80.0 and _suelto(e) and _libre())
	d.deshace()
	await _espera(40)
	# le cortan a el a media vuelta: lo suelta
	t.recarga = 0.0
	e.global_position = j.global_position + Vector3(0, 0, -4)
	await _espera(6)
	await _pulsa(2)
	await _espera(30)
	_comprueba("lo tiene", e.preso)
	j.aturde(0.6)
	await _espera(30)
	_comprueba("si lo aturden a media vuelta, lo suelta sin dano (%.0f)" % (80.0 - e.vida), _suelto(e) and _libre() and e.vida == 80.0)
	await _espera(60)
	# desaparece a media vuelta
	t.recarga = 0.0
	e.global_position = j.global_position + Vector3(0, 0, -4)
	await _espera(6)
	await _pulsa(2)
	await _espera(30)
	juego.enemigos.erase(e)
	e.queue_free()
	await _espera(50)
	_comprueba("si desaparece, acaba igual", _hay(HondaOrbita) == 0 and _libre())
	# lo borran a el nodo con uno cogido
	t.recarga = 0.0
	otro.vida = 80.0
	otro.global_position = j.global_position + Vector3(0, 0, -4)
	await _espera(6)
	await _pulsa(2)
	await _espera(30)
	_honda().queue_free()
	await _espera(40)
	_comprueba("si borran la honda, tambien lo suelta", _suelto(otro) and _libre())
	# cambiar de fruta nada mas acabar
	t.recarga = 0.0
	otro.global_position = j.global_position + Vector3(0, 0, -4)
	await _espera(6)
	await _pulsa(2)
	for k in 200:
		await _espera(1)
		if j.repertorio.en_marcha() == null:
			break
	await _come("geoda")
	await _espera(80)
	_comprueba("cambiar de fruta no deja nada", _hay(HondaOrbita) == 0 and _libre() and _suelto(otro))
