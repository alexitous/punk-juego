extends "res://pruebas/orbita_comun.gd"
## Anillo: para disparos y golpes, no deja entrar a nadie, pierde rocas con cada uno y se rompe a los 60 de dano. Al soltar hiere 14 alrededor.


func _anillo() -> AnilloOrbita:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		if n is AnilloOrbita and not n.is_queued_for_deletion():
			return n
	return null


func _bala(de: Luchador, desde: Vector3) -> void:
	var p := Proyectil.new()
	p.de = de
	p.position = desde
	p.velocidad = (juego.jugador.pecho() - desde).normalized() * 13.0 + Vector3.UP * 0.6
	juego.add_child(p)


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _prepara()
	var t: Tecnica = j.repertorio.actuales()[1]
	var b: Botonera = juego.botonera
	_comprueba("el anillo esta abierto", t.lista and t.id == "anillo")
	# un toque rapido no rompe nada
	await _pulsa(1, 1)
	await _espera(4)
	_comprueba("un toque rapido tambien lo suelta", _libre() and t.recarga > 7.0)
	await _espera(90)
	_comprueba("y no queda nada", _hay(AnilloOrbita) == 0 and _hay(TrozosOrbita) == 0)
	t.recarga = 0.0
	# puesto, con uno que viene a pegar y otro que tira
	var peg := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0.5, 0, -5))
	var tira := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(-3.0, 0, -8))
	_toca(1, b.centro(1), true)
	await _espera(6)
	await _foto("1_nace")
	await _espera(24)
	await _foto("2_gira")
	var a := _anillo()
	_comprueba("aparece el anillo con sus rocas", a != null and a.vivas() == AnilloOrbita.ROCAS and j.repertorio.en_marcha() == t)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("con el puesto no se lanza otra", j.repertorio.en_marcha() == t and _lunas().todas.all(func(u: LunasOrbita.Una) -> bool: return u.hace == LunasOrbita.GIRANDO))
	var cerca := 99.0
	var v0 := j.vida
	var foto := false
	for k in 240:
		await _espera(1)
		cerca = minf(cerca, PiezasOrbita.llano(peg.global_position - j.global_position).length())
		if not foto and a.paradas > 0:
			foto = true
			await _espera(2)
			await _foto("3_para")
		if a.gastado >= 30.0:
			break
	_comprueba("no entra nadie (el mas cercano a %.2f m)" % cerca, cerca >= AnilloOrbita.RADIO + peg.radio - 0.02)
	_comprueba("para los ataques (%d) sin perder vida (%.0f)" % [a.paradas, j.vida], a.paradas >= 2 and j.vida >= v0)
	_comprueba("y pierde rocas: quedan %d de %d con %.0f gastado" % [a.vivas(), AnilloOrbita.ROCAS, a.gastado], a.vivas() == ceili(AnilloOrbita.ROCAS * (1.0 - a.gastado / AnilloOrbita.AGUANTA)))
	# se anda con el
	var joy := Vector2(210.0, b.size.y - 200.0)
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -98), 4)
	await _espera(40)
	_toca(0, joy + Vector2(0, -98), false)
	_comprueba("se anda con el puesto (%.1f m)" % p0.distance_to(j.global_position), p0.distance_to(j.global_position) > 1.0 and _anillo() != null)
	# soltar: sale despedido
	tira.global_position = Vector3(60, 0, 0)
	tira.despierto = false
	peg.despierto = false
	peg.global_position = j.global_position + Vector3(0.6, 0, -3.4)
	peg.vida = 80.0
	var lejos := _saco(j.global_position + Vector3(-1.0, 0, -6.6))
	for n in get_tree().get_nodes_in_group(Proyectil.GRUPO):
		n.queue_free()
	await _espera(20)
	_toca(1, b.centro(1), false)
	await _espera(5)
	await _foto("4_sale")
	await _espera(6)
	await _foto("5_llega")
	await _espera(20)
	_comprueba("al soltar hiere 14 cerca (%.0f) y nada a 6,6 m (%.0f)" % [80.0 - peg.vida, 80.0 - lejos.vida], is_equal_approx(80.0 - peg.vida, 14.0) and lejos.vida == 80.0)
	_comprueba("recarga 8 s y queda libre", t.recarga > 7.0 and _libre())
	await _espera(80)
	_comprueba("no queda ningun nodo", _hay(AnilloOrbita) == 0 and _hay(TrozosOrbita) == 0 and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	# aguanta 60: seis disparos corrientes, y al romperse se acaba solo sin herir
	t.recarga = 0.0
	peg.vida = 80.0
	peg.global_position = j.global_position + Vector3(0, 0, -3.2)
	_toca(1, b.centro(1), true)
	await _espera(20)
	a = _anillo()
	for k in 5:
		_bala(tira, j.global_position + Vector3(4.5 * sin(k * 1.2), 1.3, -4.5 * cos(k * 1.2)))
		await _espera(24)
	_comprueba("tras cinco disparos sigue (%.0f gastado, %d rocas)" % [a.gastado, a.vivas()], is_equal_approx(a.gastado, 50.0) and a.vivas() == 3)
	await _foto("6_casi_roto")
	_bala(tira, j.global_position + Vector3(2.0, 1.3, -4.5))
	await _espera(26)
	_comprueba("al sexto se rompe y se acaba solo, sin herir (%.0f)" % (80.0 - peg.vida), _anillo() == null and _libre() and peg.vida == 80.0 and t.recarga > 7.0)
	await _foto("7_roto")
	_toca(1, b.centro(1), false)
	await _espera(5)
	_comprueba("soltar despues no hace nada", _hay(AnilloOrbita) == 0 and _libre())
	# una barrera ajena protege del golpe de salida
	t.recarga = 0.0
	peg.global_position = j.global_position + Vector3(0, 0, -4.6)
	var d := _muro(0.0, peg)
	await _espera(10)
	await _pulsa(1, 10)
	await _espera(40)
	_comprueba("un domo ajeno para la salida (%d)" % d.paradas, d.paradas == 1 and peg.vida == 80.0)
	d.deshace()
	# cambiar de fruta con el puesto no se puede, pero si nada mas soltarlo
	t.recarga = 0.0
	await _pulsa(1, 20)
	await _espera(2)
	await _come("geoda")
	await _espera(90)
	_comprueba("cambiar de fruta al soltarlo no deja nada", _hay(AnilloOrbita) == 0 and _libre() and _lunas() == null)
