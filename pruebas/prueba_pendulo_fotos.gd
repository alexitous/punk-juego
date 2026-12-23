extends "res://pruebas/prueba_pendulo.gd"
## Capturas de las cinco habilidades desde buenos angulos, para revisarlas de cerca. No comprueba casi nada.


func _mira(guinada: float, cabeceo: float, distancia: float) -> void:
	_camara(guinada, cabeceo, distancia)
	juego.camara.coloca()


func _vacia() -> void:
	for e: Enemigo in juego.enemigos:
		if e.tempo > 0.0 or e.global_position.x < 250.0:
			e.despierto = false
			e.global_position = Vector3(300.0, 0.0, 300.0 + randf() * 40.0)
			e.reset_physics_interpolation()
	for t in juego.jugador.repertorio.actuales():
		t.recarga = 0.0
	await _espera(2)


func _corre() -> void:
	var j: Jugador = juego.jugador
	var B: Botonera = juego.botonera
	await _come("pendulo")
	await _limpia()
	await _espera(15)
	# aguja: en vuelo, clavada, saliendo hacia atras y repitiendo
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.4, 0, -5.2), false)
	await _espera(8)
	await _pulsa(0, 2)
	await _espera(6)
	_mira(-0.95, 0.12, 3.2)
	await _foto("aguja_1_vuelo")
	_mira(0.0, 0.2, 3.6)
	await _espera(10)
	await _pulsa(0, 2)
	await _espera(14)
	_mira(-0.75, 0.10, 2.4)
	await _foto("aguja_2_clavadas")
	await _espera(46)
	await _foto("aguja_3_sale")
	await _espera(10)
	await _foto("aguja_4_repite")
	_mira(0.0, 0.2, 3.6)
	await _espera(70)
	await _vacia()
	# aguja en el suelo
	await _pulsa(0, 2)
	await _espera(60)
	var a: PenduloAgujas = null
	for n in juego.get_children():
		if n is PenduloAgujas:
			a = n
	if a != null and not a.vivas.is_empty():
		var p0 := j.global_position
		j.global_position = Vector3(a.vivas[0].punta.x - 0.8, 0.0, a.vivas[0].punta.z + 1.6)
		j.reset_physics_interpolation()
		_mira(-0.3, 0.30, 2.8)
		await _espera(3)
		await _foto("aguja_5_suelo")
		j.global_position = p0
		j.reset_physics_interpolation()
	await _espera(80)
	# remanso
	_mira(0.0, 0.25, 3.6)
	e.global_position = j.global_position + Vector3(0.4, 0, -8.5)
	e.reset_physics_interpolation()
	e.despierto = true
	var l := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(-1.4, 0, -10.0), true)
	await _pulsa(1, 20)
	await _espera(30)
	var b := Proyectil.new()
	b.de = l
	b.position = j.global_position + Vector3(1.6, 1.5, -10.6)
	b.velocidad = Vector3(-1.0, 1.6, 11.0)
	juego.add_child(b)
	await _espera(26)
	_mira(-0.45, 0.24, 4.6)
	await _foto("remanso_1")
	await _vacia()
	await _espera(300)
	# rebobina: carrera en curva
	_mira(0.0, 0.34, 4.6)
	e.global_position = j.global_position + Vector3(0.6, 0, -5.0)
	e.reset_physics_interpolation()
	e.despierto = false
	var joy := Vector2(210.0, B.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(70, -90), 3)
	await _espera(60)
	await _mueve(0, joy + Vector2(70, -90), joy + Vector2(-60, -100), 3)
	await _espera(105)
	_toca(0, joy, false)
	await _pulsa(2, 2)
	await _espera(17)
	_mira(juego.camara.guinada + 0.25, 0.40, 6.0)
	await _foto("rebobina_1")
	await _espera(60)
	await _vacia()
	# la marca del suelo
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -60), 3)
	await _espera(80)
	_toca(0, joy, false)
	await _espera(30)
	_mira(juego.camara.guinada + PI - 0.55, 0.34, 3.6)
	await _espera(20)
	await _foto("rebobina_2_marca")
	# pausa con golpes guardados
	_mira(0.0, 0.18, 3.4)
	await _vacia()
	e.vida = 80.0
	e.global_position = j.global_position + Vector3(1.3, 0, -5.0)
	e.reset_physics_interpolation()
	e.despierto = true
	await _espera(25)
	await _pulsa(3, 2)
	await _espera(18)
	await _pulsa(0, 2)
	await _espera(17)
	await _pulsa(0, 2)
	await _espera(24)
	_mira(0.22, 0.14, 3.2)
	await _foto("pausa_1_guarda")
	await _espera(84)
	for k in 40:
		await _espera(1)
		if e.tempo > 0.0:
			break
	await _espera(3)
	await _foto("pausa_2_golpe")
	await _espera(60)
	await _vacia()
	# campanada
	_mira(0.0, 0.40, 3.6)
	e.vida = 80.0
	e.despierto = false
	l.vida = 80.0
	e.global_position = j.global_position + Vector3(2.2, 0, -2.8)
	l.global_position = j.global_position + Vector3(-2.8, 0, -3.8)
	e.reset_physics_interpolation()
	l.reset_physics_interpolation()
	_toca(1, B.centro(4), true)
	await _espera(118)
	await _foto("campanada_1_dos")
	await _espera(40)
	_toca(1, B.centro(4), false)
	await _espera(8)
	await _foto("campanada_2_suena")
	await _espera(44)
	await _foto("campanada_3_ultima")
	_comprueba("hasta el final", true)
