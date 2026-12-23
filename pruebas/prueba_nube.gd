extends "res://pruebas/base_prueba.gd"
## Nube: persigue 7 s a su enemigo y le suelta un rayo de 7 cada 0,9 s; si cae busca a otro; sin nadie no gasta; una barrera la para.


func _nubes() -> Array:
	return juego.find_children("*", "Node3D", false, false).filter(func(n: Node) -> bool: return n is NubeNimbo)


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _come("nimbo")
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
		e.reset_physics_interpolation()
	var t: TecnicaNube = j.repertorio.fruta[3]
	juego.camara.guinada = 0.0
	await _espera(30)
	# sin nadie delante
	_toca(1, b.centro(3), true)
	await _espera(2)
	_toca(1, b.centro(3), false)
	await _espera(8)
	await _foto("0_sin_nadie")
	_comprueba("sin enemigo avisa y no gasta la recarga", t.recarga == 0.0 and not t.activa and _nubes().is_empty())
	var a := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.6, 0, -8.5))
	var c := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-3.0, 0, -9.0), false)
	await _espera(4)
	_toca(1, b.centro(3), true)
	await _espera(2)
	_toca(1, b.centro(3), false)
	await _espera(12)
	await _foto("1_nace")
	_comprueba("nace en la mano y no deja lanzar otra", _nubes().size() == 1 and t.activa and j.repertorio.en_marcha() == t)
	await _espera(14)
	await _foto("2_vuela")
	var n: NubeNimbo = t.nube
	var k := 0
	while n.hace != NubeNimbo.Hace.SIGUE and k < 120:
		await _espera(1)
		k += 1
	_comprueba("llega encima en %.2f s" % (k / 60.0 + 0.5), k < 70)
	var lejos := 0.0
	var alto := Vector2(9, 0)
	var foto := false
	for i in 200:
		await _espera(1)
		if i > 20:
			lejos = maxf(lejos, TrazosNimbo.llano(n.global_position - a.global_position).length())
			alto = Vector2(minf(alto.x, n.global_position.y), maxf(alto.y, n.global_position.y))
		if i == 14:
			await _foto("3_llueve")
		if n.rayos == 2 and not foto:
			foto = true
			await _espera(1)
			await _foto("4_rayo")
	_comprueba("lo persigue (se separa %.2f m) a %.1f-%.1f m de alto" % [lejos, alto.x, alto.y], lejos < 1.0 and alto.x > 2.6 and alto.y < 3.2)
	_comprueba("%d rayos de 7 (le quita %.0f)" % [n.rayos, 80 - a.vida], n.rayos in [3, 4] and is_equal_approx(80.0 - a.vida, n.rayos * 7.0) and c.vida == 80.0)
	# cae: busca a otro
	a.recibe(200.0, Vector3.BACK, 0.0)
	await _espera(80)
	await _foto("5_cambia")
	_comprueba("si cae, pasa al otro", n.presa == c)
	k = 0
	while is_instance_valid(n) and n.hace != NubeNimbo.Hace.ROMPE and k < 400:
		await _espera(1)
		k += 1
	_comprueba("dura 7 s (%d rayos en total) y al otro tambien le da (%.0f)" % [n.rayos, c.vida], n._t < 0.05 and n.rayos in [7, 8] and c.vida < 80.0)
	await _espera(14)
	await _foto("6_se_deshace")
	await _espera(40)
	_comprueba("y desaparece", _nubes().is_empty())
	# una a la vez
	a.despierto = false
	a.vida = 80.0
	t.recarga = 0.0
	j.global_position = Vector3.ZERO
	a.global_position = Vector3(0, 0, -6)
	c.global_position = Vector3(0, 0, 80)
	juego.camara.guinada = 0.0
	for i in 2:
		_toca(1, b.centro(3), true)
		await _espera(2)
		_toca(1, b.centro(3), false)
		if i == 0:
			_comprueba("recarga 8 s (%.1f)" % t.recarga, t.recarga > 7.8)
			await _espera(60)
			t.recarga = 0.0
	await _espera(60)
	_comprueba("una a la vez", _nubes().size() == 1)
	# barrera
	var m := Domo.new()
	m.duenno = a
	juego.add_child(m)
	await _espera(10)
	var v := a.vida
	var r := (t.nube as NubeNimbo).rayos
	for i in 130:
		await _espera(1)
		if m.paradas == 1 and v > 0.0:
			v = -v
			await _foto("7_barrera")
	_comprueba("una barrera para sus rayos (%d)" % m.paradas, a.vida == absf(v) and m.paradas == t.nube.rayos - r and m.paradas >= 2)
	m.deshace()
	t.nube.acaba()
	await _espera(60)
	_comprueba("no queda nada", _nubes().is_empty() and is_nan(j.apunta) and j._postura_meta == 0.0)
