extends "res://pruebas/orbita_comun.gd"
## Colapso: un agujero negro tira durante 2,6 s de lo que hay a 9 m, dando la vuelta; traga disparos, se cierra y estalla: 40 en 4 m.


func _agujero() -> ColapsoOrbita:
	for n in juego.get_children():
		if n is ColapsoOrbita:
			return n
	return null


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _prepara()
	var t: Tecnica = j.repertorio.actuales()[4]
	_comprueba("el colapso esta abierto", t.lista and t.id == "colapso")
	var e := _saco(Vector3(0.3, 0, -7))
	var dos := _saco(Vector3(4.6, 0, -8.5))
	var tres := _saco(Vector3(-13.5, 0, -7))
	_camara(0.0, 0.26)
	j.seleccion.elige(e)
	await _espera(20)
	await _pulsa(4)
	await _espera(10)
	await _foto("1_nace")
	var a := _agujero()
	_comprueba("sale sobre el rival elegido", a != null and PiezasOrbita.llano(a.global_position - e.global_position).length() < 0.5)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("al lanzarlo no se lanza otra", j.repertorio.en_marcha() == t and _hay(AnilloOrbita) == 0)
	await _espera(30)
	_comprueba("luego si se puede usar lo demas", _libre())
	var r0 := PiezasOrbita.llano(dos.global_position - a.global_position).length()
	var g0 := atan2(dos.global_position.x - a.global_position.x, dos.global_position.z - a.global_position.z)
	# un disparo que pasa cerca se dobla y acaba dentro
	var p := Proyectil.new()
	p.de = tres
	p.position = a.global_position + Vector3(-6.0, 1.4, 3.2)
	p.velocidad = Vector3(11.0, 1.2, 0.0)
	juego.add_child(p)
	await _espera(6)
	await _foto("2_tira")
	await _espera(40)
	await _foto("3_tira")
	_comprueba("se traga los disparos (%d)" % a.tragados, a.tragados == 1 and not is_instance_valid(p))
	var r1 := PiezasOrbita.llano(dos.global_position - a.global_position).length()
	var g1 := atan2(dos.global_position.x - a.global_position.x, dos.global_position.z - a.global_position.z)
	_comprueba("arrastra a los que estan cerca (de %.1f a %.1f m) y dando la vuelta (%.0f grados)" % [r0, r1, absf(rad_to_deg(wrapf(g1 - g0, -PI, PI)))], r1 < r0 - 1.5 and absf(wrapf(g1 - g0, -PI, PI)) > 0.3)
	_comprueba("a mas de 9 m no llega", tres.global_position.distance_to(Vector3(-13.5, 0, -7)) < 0.05)
	_comprueba("tirar no hiere", e.vida == 80.0 and dos.vida == 80.0)
	var pasos := 0
	while is_instance_valid(a) and not a.hecho and pasos < 260:
		await _espera(1)
		pasos += 1
		if a._t > ColapsoOrbita.NACE + ColapsoOrbita.TIRA + 0.08 and pasos > 0 and not has_meta("cierra"):
			set_meta("cierra", true)
			await _foto("4_cierra")
	await _espera(3)
	await _foto("5_estalla")
	await _espera(7)
	await _foto("6_estalla")
	_comprueba("dura lo que debe (%.2f s)" % a._t, absf(a._t - (ColapsoOrbita.NACE + ColapsoOrbita.TIRA + ColapsoOrbita.CIERRA)) < 0.05)
	_comprueba("estalla: 40 a los que tenia (%.0f y %.0f), nada al lejano" % [80.0 - e.vida, 80.0 - dos.vida], is_equal_approx(80.0 - e.vida, 40.0) and is_equal_approx(80.0 - dos.vida, 40.0) and tres.vida == 80.0)
	var alto := 0.0
	for k in 25:
		await _espera(1)
		alto = maxf(alto, e.global_position.y)
	await _foto("7_final")
	_comprueba("y salen por los aires (%.2f m)" % alto, alto > 0.3)
	await _espera(70)
	_comprueba("recarga 16 s y no queda ningun nodo", t.recarga > 10.0 and _hay(ColapsoOrbita) == 0 and _hay(TrozosOrbita) == 0 and _libre())
	# sin rival sale delante; a 4,5 m del estallido ya no hiere
	t.recarga = 0.0
	j.seleccion.elige(null)
	e.vida = 80.0
	e.empuje = Vector3.ZERO
	e.global_position = Vector3(40, 0, 0)
	dos.global_position = Vector3(40, 0, 6)
	juego.camara.guinada = 0.0
	await _espera(20)
	await _pulsa(4)
	await _espera(4)
	a = _agujero()
	_comprueba("sin rival sale delante, a %.1f m" % PiezasOrbita.llano(a.global_position - j.global_position).length(), absf(PiezasOrbita.llano(a.global_position - j.global_position).length() - TecnicaColapso.SIN_BLANCO) < 0.3)
	# un domo ajeno deja fuera el tiron y el estallido
	e.global_position = a.global_position + Vector3(0, 0, -3.4)
	var d := _muro(0.0, e)
	var sitio := e.global_position
	await _espera(100)
	_comprueba("dentro de un domo no lo arrastra", e.global_position.distance_to(sitio) < 0.05)
	await _espera(100)
	_comprueba("ni le llega el estallido (%d paradas)" % d.paradas, e.vida == 80.0 and d.paradas == 1)
	d.deshace()
	await _espera(60)
	# el que tira desaparece, el nodo se borra, se cambia de fruta: nada queda puesto
	t.recarga = 0.0
	e.global_position = j.global_position + Vector3(0, 0, -6)
	await _espera(10)
	await _pulsa(4)
	await _espera(60)
	juego.enemigos.erase(e)
	e.queue_free()
	await _come("geoda")
	await _espera(60)
	_comprueba("si el rival desaparece y se cambia de fruta, sigue y acaba solo", _agujero() != null and _libre())
	await _espera(160)
	_comprueba("y no queda nada", _hay(ColapsoOrbita) == 0 and _hay(TrozosOrbita) == 0)
