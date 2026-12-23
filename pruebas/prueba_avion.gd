extends "res://pruebas/pliego_comun.gd"
## Avion: cada toque, un avion de 4 que busca un poco; el tercero riza el rizo y tarda mas; una barrera lo para y al final no queda ninguno en el aire.


## Segundos desde el toque hasta que el enemigo pierde vida; -1 si no llega
func _tarda(e: Enemigo, tope := 150) -> float:
	var v := e.vida
	for k in tope:
		await _espera(1)
		if e.vida < v:
			return k / 60.0
	return -1.0


func _corre() -> void:
	await _empieza()
	var t: TecnicaAvion = j.repertorio.fruta[0]
	_comprueba("Avion abierto en el boton grande", t.lista and t.puede())
	var e := _blanco(0.4, 7.0)
	await _espera(5)
	# tres toques: dos rectos y un rizo
	var llega := []
	for i in 3:
		var sale := Engine.get_physics_frames()
		await _tap(0, 2)
		if i == 0:
			await _espera(4)
			await _foto("1_se_pliega")
			await _espera(12)
			await _foto("2_vuela")
		if i == 2:
			await _espera(24)
			await _foto("3_rizo_a")
			await _espera(12)
			await _foto("3_rizo_b")
			await _espera(12)
			await _foto("3_rizo_c")
		var con := await _tarda(e)
		llega.append(snappedf((Engine.get_physics_frames() - sale) / 60.0, 0.01) if con >= 0.0 else -1.0)
		if i == 0:
			await _foto("4_da")
		_comprueba("avion %d: quita 4 (van %.0f)" % [i + 1, 80.0 - e.vida], is_equal_approx(80.0 - e.vida, 4.0 * (i + 1)))
		await _espera(40)
	_comprueba("los tres llegan y el del rizo tarda mas (%s)" % [llega], llega.min() > 0.0 and llega[2] > llega[0] + 0.3 and llega[2] > llega[1] + 0.3)
	# toques seguidos sin dejar de andar
	e.vida = 80.0
	await _joystick(Vector2(-80, 0))
	var x := j.global_position.x
	var lanzados: int = juego.botonera.lanzadas
	for k in 6:
		await _tap(0, 2)
		await _espera(18)
	await _foto("5_seguidos")
	await _espera(60)
	await _joystick(Vector2.ZERO)
	_comprueba("andando lanza seis y hacen %.0f" % (80.0 - e.vida), 80.0 - e.vida >= 16.0 and 80.0 - e.vida <= 24.0 and juego.botonera.lanzadas > lanzados)
	_comprueba("y no ha dejado de andar (%.1f m)" % absf(j.global_position.x - x), absf(j.global_position.x - x) > 3.0)
	await _espera(150)   # los que no dan recorren sus veinte metros
	_comprueba("queda libre y sin nada en el aire", _limpio() and _hay(PliegoAviones) == null)
	# al limite de su alcance
	_retira(e)
	_coloca()
	e = _blanco(0.0, 14.0)
	await _espera(5)
	for k in 3:
		await _tap(0, 2)
		await _espera(20)
	await _espera(130)
	_comprueba("a catorce metros llegan los tres (%.0f)" % (80.0 - e.vida), e.vida == 68.0)
	# apuntado un poco fuera: tuerce y llega
	_retira(e)
	_coloca()
	e = _blanco(0.0, 8.0)
	await _espera(5)
	var a := PliegoAviones.new()
	a.quien = j
	juego.add_child(a)
	a.lanza(Vector3(0, 1.4, -0.7), Vector3(2.4, 1.2, -8.0), false)
	var con := await _tarda(e)
	_comprueba("mal apuntado, a 2,4 m del rival, tuerce y le da (%.2f s)" % con, con > 0.0)
	a.lanza(Vector3(0, 1.4, -0.7), Vector3(9.0, 1.2, -3.0), false)
	e.vida = 80.0
	con = await _tarda(e, 120)
	_comprueba("hacia otro lado no da la vuelta", con < 0.0 and e.vida == 80.0)
	# una barrera lo para
	var m := _tapia(e, -4.0)
	t.recarga = 0.0
	await _tap(0, 2)
	await _espera(60)
	_comprueba("una barrera lo arruga (%d)" % m.paradas, m.paradas == 1 and e.vida == 80.0)
	m.queue_free()
	var casa := _pared(-4.0)
	await _espera(5)
	t.recarga = 0.0
	await _tap(0, 2)
	await _espera(60)
	_comprueba("y la pared de una casa, tambien (%.0f)" % e.vida, e.vida == 80.0)
	casa.queue_free()
	# no se lanza otra a la vez: mientras sale el avion
	await _espera(60)
	_baja(0)
	await _espera(2)
	_comprueba("con el avion en la mano no sale otra", j.repertorio.en_marcha() == t and not j.repertorio.lanza(j.repertorio.fruta[1], j))
	_sube(0)
	await _espera(5)
	# cambiar de fruta con la vista puesta en el rival
	await _tap(0, 1)
	await _espera(8)
	j.come("panal")
	await _espera(3)
	_comprueba("al cambiar de fruta mira a donde quiera", is_nan(j.apunta))
	await _come("pliego")
	await _espera(200)
	_comprueba("al final no queda nada", _limpio() and _restos().is_empty())
