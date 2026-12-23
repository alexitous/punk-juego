extends "res://pruebas/base_prueba.gd"
## Vendaval: empuja y desgasta a los del cono, devuelve proyectiles, dura 3 s, una barrera lo para y no deja lanzar otra cosa.


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	await _come("nimbo")
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
		e.reset_physics_interpolation()
	var t: TecnicaVendaval = j.repertorio.fruta[1]
	var a := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-0.9, 0, -3.0))
	var c := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(2.0, 0, -5.0))
	var fuera := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(4.5, 0, -1.2), false)
	juego.camara.guinada = 0.0
	await _espera(30)
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(1, b.centro(1), true)
	await _espera(8)
	await _foto("1_empieza")
	_comprueba("empieza al pulsar", t.activa and t.viento != null)
	await _espera(22)
	await _foto("2_sopla")
	await _espera(25)
	await _foto("3_sopla")
	# mientras tanto no sale otra
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("no se lanza otra a la vez", j.repertorio.en_marcha() == t and not j.repertorio.fruta[0].activa)
	# andar de lado sin dejar de mirar al frente
	var x0 := j.global_position.x
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(110, 0), 5)
	var tope := 0.0
	for k in 45:
		await _espera(1)
		tope = maxf(tope, j.rapidez)
	await _foto("4_andando")
	_comprueba("anda a paso medio (%.2f m/s, %.2f m) mirando al frente (%.2f)" % [tope, j.global_position.x - x0, absf(angle_difference(j.rumbo, juego.camara.guinada + PI))], tope > 1.5 and tope < 2.4 and absf(angle_difference(j.rumbo, juego.camara.guinada + PI)) < 0.2)
	_toca(0, joy + Vector2(110, 0), false)
	var da := a.global_position.distance_to(j.global_position)
	_comprueba("empuja a los de dentro (a %.1f m y %.1f m)" % [da, c.global_position.distance_to(j.global_position)], da > 5.5 and c.global_position.distance_to(j.global_position) > 5.5)
	var k := 0
	while t.activa and k < 200:
		await _espera(1)
		k += 1
	_comprueba("se acaba solo a los 3 s (%.2f) y recarga 6 s (%.2f)" % [t._t, t.recarga], absf(t._t - 3.0) < 0.05 and absf(t.recarga - 6.0) < 0.1)
	_comprueba("quita 2 cada 0,4 s (%.0f y %.0f)" % [80 - a.vida, 80 - c.vida], 80 - a.vida >= 8 and 80 - c.vida >= 8 and 80 - a.vida <= 16)
	_comprueba("fuera del cono no toca a nadie", fuera.vida == 80.0 and fuera.global_position.distance_to(Vector3(4.5, 0, -1.2)) < 0.3)
	await _espera(10)
	await _foto("5_se_acaba")
	_toca(1, b.centro(1), false)
	await _espera(60)
	_comprueba("no queda viento ni postura", juego.find_children("*", "MeshInstance3D", false, false).filter(func(n: Node) -> bool: return n is VientoNimbo).is_empty() and is_nan(j.apunta) and j._postura_meta == 0.0 and juego.camara.aleja == 0.0)
	# soltar nada mas pulsar
	t.recarga = 0.0
	_toca(1, b.centro(1), true)
	await _espera(1)
	_toca(1, b.centro(1), false)
	await _espera(2)
	_comprueba("soltar en seguida recarga poco (%.2f)" % t.recarga, not t.activa and t.recarga < 0.7)
	# proyectiles
	for e: Enemigo in [a, c, fuera]:
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
	juego.camara.guinada = 0.0
	var tira := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + Vector3(0.8, 0, -9.5))
	tira._pausa = 0.0
	await _espera(38)
	t.recarga = 0.0
	_toca(1, b.centro(1), true)
	var v0 := j.vida
	k = 0
	while t.devueltos == 0 and k < 170:
		await _espera(1)
		k += 1
	await _espera(3)
	await _foto("6_devuelve")
	await _espera(60)
	_comprueba("devuelve el proyectil y hiere a quien lo lanzo (%.0f)" % tira.vida, t.devueltos > 0 and tira.vida <= 71.0 and j.vida >= v0)
	_toca(1, b.centro(1), false)
	await _espera(10)
	# barrera
	tira.tempo = 0.0
	tira.global_position = Vector3(0, 0, 80)
	a.tempo = 1.0
	a.despierto = false
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0, 0, -5)
	juego.camara.guinada = 0.0
	var m := Domo.new()
	m.duenno = a
	juego.add_child(m)
	await _espera(20)
	t.recarga = 0.0
	var p0 := a.global_position
	_toca(1, b.centro(1), true)
	await _espera(70)
	await _foto("7_barrera")
	_toca(1, b.centro(1), false)
	_comprueba("una barrera lo para", a.vida == 80.0 and a.global_position.distance_to(p0) < 0.05 and m.paradas > 0)
	m.deshace()
	await _espera(90)
	# si se pierde el foco (una llamada), se suelta
	t.recarga = 0.0
	_toca(1, b.centro(1), true)
	await _espera(10)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(2)
	_comprueba("al perder el foco se suelta", not t.activa and t.viento == null and is_nan(j.apunta))
	_toca(1, b.centro(1), false)
	await _espera(70)
