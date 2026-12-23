extends "res://pruebas/base_prueba.gd"
## Chispazo: 9 al primero, 6 y 4 a los que salta; el cuarto seguido, doble y aturde; se repite andando; una barrera lo para.

var j: Jugador
var b: Botonera


func _toque(i := 0) -> void:
	_toca(1, b.centro(i), true)
	await _espera(2)
	_toca(1, b.centro(i), false)


func _nuevos() -> Array[Enemigo]:
	for e: Enemigo in juego.enemigos:      # los dos de siempre, congelados y lejos
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 80)
		e.reset_physics_interpolation()
	var l: Array[Enemigo] = []
	for p: Vector3 in [Vector3(-0.6, 0, -5.5), Vector3(2.4, 0, -7.5), Vector3(5.2, 0, -5.2), Vector3(-1.0, 0, -13.5)]:
		l.append(_enemigo(Enemigo.Tipo.PEGADOR, p, false))
	return l


func _corre() -> void:
	j = juego.jugador
	b = juego.botonera
	await _come("nimbo")
	var l := _nuevos()
	juego.camara.guinada = 0.0
	await _espera(40)
	var t: TecnicaChispazo = j.repertorio.fruta[0]
	# un toque
	_toca(1, b.centro(0), true)
	await _espera(2)
	_toca(1, b.centro(0), false)
	await _espera(1)
	await _foto("1_anuncio")
	await _espera(3)
	await _foto("2_rayo")
	await _foto("3_salta")
	await _espera(12)
	print("VIDAS ", l.map(func(e: Enemigo) -> float: return e.vida))
	_comprueba("9 al primero, 6 al segundo y 4 al tercero", l.map(func(e: Enemigo) -> float: return 80.0 - e.vida) == [9.0, 6.0, 4.0, 0.0])
	await _espera(100)
	_comprueba("al acabar no queda nada puesto", is_nan(j.apunta) and j._postura_meta == 0.0 and j.repertorio.en_marcha() == null)
	# seguidos: aporrear el boton dos segundos
	for e in l:
		e.vida = 80.0
	var tiros := 0
	var antes := t.seguidos
	var cuarto := 0.0
	var atontado := 0
	for k in 112:
		if k % 6 == 0:
			_toca(1, b.centro(0), true)
		elif k % 6 == 2:
			_toca(1, b.centro(0), false)
		var v := l[0].vida
		await _espera(1)
		if v - l[0].vida > 0.1:
			tiros += 1
			if tiros == 4:
				cuarto = v - l[0].vida
				await _foto("4_fuerte")
				await _foto("5_fuerte")
	_toca(1, b.centro(0), false)
	_comprueba("en 1,9 s caben %d disparos (cada 0,42 s)" % tiros, tiros in [4, 5])
	_comprueba("el cuarto hace el doble (%.0f)" % cuarto, is_equal_approx(cuarto, 18.0))
	await _espera(100)
	# el fuerte aturde: con el enemigo despierto y pegado
	t.seguidos = 3
	t._t = 0.6
	l[0].vida = 80.0
	l[0].despierto = true
	l[0].global_position = Vector3(0, 0, -5)
	await _toque()
	await _espera(8)
	var z := l[0].global_position
	for k in 70:
		await _espera(1)
		if k == 14:
			z = l[0].global_position
		if k == 20:
			await _foto("6_aturdido")
		if k > 14 and l[0]._hace == Enemigo.Hace.AGUANTA:
			atontado += 1
	_comprueba("el fuerte aturde (%.2f s mas)" % (atontado / 60.0), atontado > 30)
	l[0].despierto = false
	await _espera(60)
	# andando
	for e in l:
		e.vida = 80.0
	for e in l:
		e.global_position = Vector3(0, 0, 80)
	l[0].global_position = Vector3(j.global_position.x, 0, j.global_position.z - 6)
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(95, 0), 5)
	await _espera(40)
	var x0 := j.global_position.x
	await _toque()
	await _espera(5)
	await _foto("7_andando")
	await _espera(14)
	var d := l[0].global_position - j.global_position
	_comprueba("dispara andando de lado (%.2f m en 0,4 s) y mira al blanco (%.2f)" % [j.global_position.x - x0, absf(angle_difference(j.rumbo, atan2(d.x, d.z)))], j.global_position.x - x0 > 0.8 and l[0].vida < 80.0 and absf(angle_difference(j.rumbo, atan2(d.x, d.z))) < 0.35)
	_toca(0, joy + Vector2(95, 0), false)
	await _espera(60)
	# barrera
	var v0 := l.map(func(e: Enemigo) -> float: return e.vida)
	l[0].global_position = Vector3(j.global_position.x - 0.8, 0, j.global_position.z - 6.5)
	l[1].global_position = l[0].global_position + Vector3(3.2, 0, -1)
	juego.camara.guinada = 0.0
	var m := Domo.new()
	m.duenno = l[0]
	juego.add_child(m)
	await _espera(30)
	await _toque()
	await _espera(5)
	await _foto("8_barrera")
	await _espera(20)
	_comprueba("una barrera lo para", l.map(func(e: Enemigo) -> float: return e.vida) == v0 and m.paradas == 1)
	m.deshace()
	# sin blanco
	for e in l:
		e.global_position = Vector3(0, 0, 80)
	await _espera(60)
	await _toque()
	await _espera(5)
	await _foto("9_recto")
	_comprueba("sin blanco sale recto %.1f m" % t.ultimo_fin.distance_to(TrazosNimbo.mano(j)), absf(t.ultimo_fin.distance_to(TrazosNimbo.mano(j)) - 7.0) < 0.4)
	await _espera(190)
	_comprueba("no queda ningun nodo", juego.find_children("*", "MultiMeshInstance3D", true, false).filter(func(n: Node) -> bool: return n is RayosNimbo).is_empty() and is_nan(j.apunta))
	# nada se queda puesto si se encadena con otra cosa con el brazo aun levantado
	await _toque()
	await _espera(12)
	await _toque(2)
	await _espera(50)
	_comprueba("chispazo y centella seguidas: brazo abajo y a la vista", j._postura_meta == 0.0 and is_nan(j.apunta) and j._modelo.visible and j._aire_meta == 0.0)
	await _toque()
	await _espera(12)
	j.repertorio.cambia(Repertorio.Modo.FISICO)
	await _toque()
	await _espera(60)
	_comprueba("chispazo y golpe: brazo abajo", j._postura_meta == 0.0 and is_nan(j.apunta))
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	await _toque()
	await _espera(14)
	t = null
	_comprueba("se puede cambiar de fruta con el brazo levantado", j._postura_meta == 1.0 and j.come("panal"))
	await _espera(5)
	_comprueba("y el brazo baja", j._postura_meta == 0.0 and is_nan(j.apunta))
