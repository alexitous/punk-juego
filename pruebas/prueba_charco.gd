extends "res://pruebas/base_tinta.gd"
## Charco: punteria, arco, radio, freno, desgaste, duracion, dos como mucho, barrera y limpieza.


func _charcos() -> Array:
	return get_tree().get_nodes_in_group(TintaCharco.GRUPO)


func _corre() -> void:
	await _empieza()
	var t: Tecnica = j.repertorio.fruta[1]
	var e := _blanco(1.6, 7.0)
	var fuera := _blanco(5.3, 7.0)
	await _espera(5)
	_baja(1)
	await _espera(26)
	await _foto("1_apunta")
	_comprueba("mientras se mantiene, apunta y no lanza", j.repertorio.en_marcha() == t and _charcos().is_empty() and e.vida == 80.0)
	_baja(0, 2)
	await _espera(2)
	_sube(0, 2)
	_comprueba("apuntando no sale otra habilidad", j.repertorio.en_marcha() == t)
	_sube(1)
	await _espera(20)
	await _foto("2_arco")
	_comprueba("la bola va por el aire y aun no hay charco", _charcos().is_empty())
	var k := 0
	while _charcos().is_empty() and k < 60:
		await _espera(1)
		k += 1
	await _espera(5)
	await _foto("3_revienta")
	_comprueba("cae medio segundo despues", k > 4 and k < 22 and _charcos().size() == 1)
	var c: TintaCharco = _charcos()[0]
	_comprueba("en el sitio del enemigo (a %.2f m)" % Tintero.en_plano(c.global_position, e.global_position), Tintero.en_plano(c.global_position, e.global_position) < 0.3)
	await _espera(30)
	await _foto("4_charco")
	_comprueba("queda manchado; el de fuera, a 3,7 m, no", Tintero.manchado(e) and not Tintero.manchado(fuera))
	var v := e.vida
	await _espera(120)
	_comprueba("pierde 3 cada medio segundo, 3,9 manchado (%.1f en 2 s)" % (v - e.vida), absf(v - e.vida - 15.6) < 0.2)
	_comprueba("el de fuera no pierde nada", fuera.vida == 80.0)
	_comprueba("queda en recarga (%.1f de %.1f)" % [t.recarga, t.espera], t.recarga > 1.0 and t.espera == 5.0)
	await _tap(1)
	_comprueba("en recarga no se lanza", j.repertorio.en_marcha() == null)
	# freno: uno despierto que cruza el charco hacia el personaje
	_retira(e)
	var a := _blanco(1.9, 9.6, true)
	a.vida = 2000.0
	a.vida_maxima = 2000.0
	j.oculto = false
	while Tintero.en_plano(a.global_position, c.global_position) > 2.6:
		await _espera(1)
	var p := a.global_position
	await _espera(30)
	var dentro := a.global_position.distance_to(p)
	_comprueba("dentro anda al 40 %% (%.2f m en medio segundo; suelto, 1,70)" % dentro, absf(dentro - 0.68) < 0.12)
	await _foto("5_frenado")
	# el personaje lo pisa sin problema
	var vj := j.vida
	j.global_position = c.global_position + Vector3(1.2, 0.0, 1.0)
	j.reset_physics_interpolation()
	a.tempo = 0.0
	a.global_position = Vector3(0, 0, 150)
	await _espera(30)
	await _foto("6_pisado")
	_comprueba("al personaje no le hace nada", j.vida >= vj and j.freno() == 1.0)
	# se seca
	while is_instance_valid(c) and not c.secandose():
		await _espera(1)
	await _espera(45)
	await _foto("7_se_seca")
	_comprueba("se seca encogiendo (%.1f m)" % (c.radio() if is_instance_valid(c) else 0.0), is_instance_valid(c) and c.radio() < 2.2 and c.radio() > 0.5)
	var edad := c._edad
	while is_instance_valid(c):
		edad = c._edad
		await _espera(1)
	_comprueba("dura siete segundos (%.2f)" % edad, absf(edad - 7.0) < 0.05)
	_comprueba("y no deja nada", _restos().is_empty() and _limpio())
	# soltar nada mas pulsar, y no mas de dos a la vez
	_coloca()
	for i in 3:
		t.recarga = 0.0
		_baja(1)
		await _espera(1)
		_sube(1)
		await _espera(1)
		juego.camara.guinada += 0.9
		await _espera(50)
	var vivos := _charcos().filter(func(q: TintaCharco) -> bool: return not q.secandose())
	_comprueba("tres seguidos: quedan dos y el primero se seca (%d de %d)" % [vivos.size(), _charcos().size()], vivos.size() == 2 and _charcos().size() == 3)
	await _espera(450)
	# barrera
	_coloca()
	t.recarga = 0.0
	var g := _blanco(0.0, 7.0)
	var d := _domo(g)
	await _espera(25)
	_baja(1)
	await _espera(20)
	_sube(1)
	await _espera(32)
	await _foto("8_barrera")
	await _espera(40)
	_comprueba("la barrera revienta la bola y no hay charco (%d)" % d.paradas, d.paradas == 1 and _charcos().is_empty() and g.vida == 80.0)
	# charco que llega por debajo de una barrera: dentro no moja
	TintaCharco.abre(j, g.global_position + Vector3(2.6, 0.0, 0.0))
	await _espera(60)
	_comprueba("dentro de una barrera no moja", g.vida == 80.0 and not Tintero.manchado(g))
	await _espera(400)
	_comprueba("todo limpio al final", _limpio() and _restos().is_empty())
