extends "res://pruebas/verbena_comun.gd"
## Tarta: punteria, parabola, dano, sombrero, charco en el que resbala cualquiera, barrera, duracion y limpieza.


func _nata() -> VerbenaNata:
	for n in juego.get_children():
		if n is VerbenaNata and not n.is_queued_for_deletion():
			return n
	return null


func _corre() -> void:
	await _prepara()
	var t: TecnicaTarta = j.repertorio.fruta[4]
	_comprueba("el hueco esta abierto", t.lista and t.id == "tarta")
	var e := _blanco(0.8, 6.0)
	var cerca := _blanco(2.2, 6.3)
	var fuera := _blanco(-3.2, 6.0)
	await _espera(5)
	await _mira(-0.12, 0.22, 4.0)
	_baja(4)
	await _espera(26)
	await _foto("1_en_la_mano")
	_comprueba("mientras se mantiene, apunta y no la tira", j.repertorio.en_marcha() == t and _nata() == null and e.vida == 80.0)
	_baja(0, 2)
	await _espera(2)
	_sube(0, 2)
	_comprueba("apuntando no sale otra habilidad", j.repertorio.en_marcha() == t)
	_sube(4)
	await _espera(26)
	await _foto("2_por_el_aire")
	_comprueba("va por el aire", _nata() == null and e.vida == 80.0)
	var k := 0
	while _nata() == null and k < 60:
		await _espera(1)
		k += 1
	await _espera(3)
	await _foto("3_plaf")
	_comprueba("8 de dano al que le cae (%.0f) y al de al lado (%.0f)" % [80.0 - e.vida, 80.0 - cerca.vida], e.vida == 72.0 and cerca.vida == 72.0)
	_comprueba("al de 4 m, nada", fuera.vida == 80.0)
	_comprueba("con el piso de arriba de sombrero, y resbalando", VerbenaCuerpo.de(e)._gorro != null and _postura_de(e) == VerbenaCuerpo.RESBALA)
	await _espera(9)
	await _foto("4_resbala")
	_comprueba("cayendo todavia no se ha hecho nada mas (%.0f)" % e.vida, e.vida == 72.0)
	await _espera(22)
	_comprueba("al dar con el culo en el suelo, otros 2 (%.0f)" % e.vida, e.vida == 70.0 and cerca.vida == 70.0)
	await _foto("5_sentado")
	_comprueba("recarga de diez segundos (%.1f)" % t.recarga, t.espera == 10.0 and t.recarga > 7.0)
	await _espera(50)
	_comprueba("al rato se levanta", _postura_de(e) == VerbenaCuerpo.NADA)
	# uno que llega andando
	var n := _nata()
	var a := _enemigo(Enemigo.Tipo.PEGADOR, n.global_position + Vector3(0.0, 0.0, -4.0), true)
	var r := n.resbalones
	k = 0
	while is_instance_valid(n) and n.resbalones == r and k < 120:
		await _espera(1)
		k += 1
	_comprueba("quien entra andando resbala", is_instance_valid(n) and n.resbalones == r + 1 and _postura_de(a) == VerbenaCuerpo.RESBALA)
	var p := a.global_position
	await _espera(12)
	await _foto("6_entra_y_resbala")
	await _espera(25)
	_comprueba("y se va deslizando (%.2f m)" % p.distance_to(a.global_position), p.distance_to(a.global_position) > 0.9)
	await _espera(200)
	_comprueba("el charco se acaba y no queda nada", _restos().is_empty() and _limpio())
	for q in [e, cerca, fuera, a]:
		_retira(q)
	# el tambien se resbala
	_coloca()
	n = VerbenaNata.abre(j, Vector3(0.0, 0.0, -3.4))
	await _espera(25)
	await _joystick(Vector2(0, -100))
	k = 0
	while n.resbalones == 0 and k < 120:
		await _espera(1)
		k += 1
	_comprueba("quien la tiro tambien resbala", n.resbalones == 1 and not j.puede_actuar())
	await _espera(16)
	await _foto("7_el_tambien")
	await _joystick(Vector2.ZERO)
	await _espera(40)
	_comprueba("y se levanta antes que los demas", j.puede_actuar())
	await _espera(200)
	_comprueba("no queda nada", _restos().is_empty() and _limpio())
	# barrera: la tarta se estampa contra ella y no hay charco
	_coloca()
	t.recarga = 0.0
	var g := _blanco(0.0, 6.0)
	var m := _tapia(g, -3.0)
	await _espera(3)
	_baja(4)
	await _espera(25)
	_sube(4)
	await _espera(30)
	await _foto("8_barrera")
	await _espera(30)
	_comprueba("una barrera la estampa (%d) y no hay charco" % m.paradas, g.vida == 80.0 and m.paradas == 1 and _nata() == null)
	m.queue_free()
	_retira(g)
	await _espera(120)
	# soltar nada mas pulsar, y perder la fruta apuntando
	t.recarga = 0.0
	_baja(4)
	_sube(4)
	await _espera(330)
	_comprueba("soltar nada mas pulsar no rompe nada", _restos().is_empty() and _limpio())
	t.recarga = 0.0
	_baja(4)
	await _espera(20)
	j.repertorio.come("panal")
	await _espera(60)
	_sube(4)
	await _espera(5)
	_comprueba("si pierde la fruta con ella en la mano, queda limpio", _restos().is_empty() and _limpio())
