extends "res://pruebas/base_prueba.gd"
## Menhir: se apunta, cae en 0,45 s, hiere mas en el centro, se queda seis segundos de obstaculo y estalla si se vuelve a pulsar.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _lejos(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


func _nada() -> bool:
	return _cuantas("GeodaMenhir") == 0 and _cuantas("GeodaPuas") == 0 and _cuantas("GeodaRaja") == 0 and _cuantas("GeodaTrozos") == 0 and _cuantas("Apunte") == 0 and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty()


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("geoda")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaMenhir = j.repertorio.actuales()[4]
	var boton: Vector2 = juego.botonera.centro(4)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.22
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -7.0), false)
	var borde := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(2.45, 0, -7.4), false)
	var fuera := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(-4.2, 0, -7.0), false)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(26)
	await _foto("1_apunta")
	_comprueba("apunta al blanco", j.repertorio.en_marcha() == t and _cuantas("Apunte") == 1)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("apuntando no se lanza otra", j.repertorio.en_marcha() == t)
	_toca(1, boton, false)
	await _espera(15)
	_comprueba("antes de caer no hace nada", is_equal_approx(a.vida, 80.0) and t.menhir != null and not t.en_pie())
	await _foto("2_sombra")
	await _espera(6)
	await _foto("3_cae")
	var cayo := -1
	for k in 20:
		await _espera(1)
		if t.en_pie():
			cayo = 23 + k
			break
	await _espera(3)
	await _foto("4_se_clava")
	_comprueba("cae a los %.2f s" % (cayo / 60.0), cayo > 20 and cayo < 32)
	_comprueba("38 en el centro y menos hacia el borde (%.1f y %.1f)" % [80.0 - a.vida, 80.0 - borde.vida], is_equal_approx(a.vida, 42.0) and 80.0 - borde.vida >= 18.0 and 80.0 - borde.vida < 24.0)
	_comprueba("fuera del circulo nada", is_equal_approx(fuera.vida, 80.0))
	await _espera(30)
	await _foto("5_clavado")
	_comprueba("los aparta (%.2f y %.2f m)" % [_lejos(a, t.menhir), _lejos(borde, t.menhir)], _lejos(a, t.menhir) > 1.2 and _lejos(borde, t.menhir) > 3.0)
	_comprueba("libre y en recarga (%.1f)" % t.recarga, j.repertorio.en_marcha() == null and is_nan(j.apunta) and t.recarga > 8.0)
	# estorba a los enemigos, a los proyectiles y al paso del jugador
	var cerca := 9.0
	a.global_position = t.menhir.global_position + Vector3(0.1, 0, -2.5)
	a.despierto = true
	borde.global_position = Vector3(0, 0, 60)
	fuera.global_position = Vector3(0, 0, 60)
	var bola := Proyectil.new()
	bola.de = borde
	juego.add_child(bola)
	bola.global_position = t.menhir.global_position + Vector3(0, 1.3, -4.0)
	bola.reset_physics_interpolation()
	bola.velocidad = Vector3(0, 1.0, 11)
	var v0 := j.vida
	var pasa := false
	for k in 70:
		await _espera(1)
		cerca = minf(cerca, _lejos(a, t.menhir))
		if is_instance_valid(bola) and bola.global_position.z > t.menhir.global_position.z:
			pasa = true
	_comprueba("ni enemigos (%.2f m) ni proyectiles lo cruzan (paradas %d)" % [cerca, t.menhir.paradas], cerca >= 1.2 and not pasa and t.menhir.paradas >= 1 and j.vida >= v0)
	await _foto("6_estorba")
	a.despierto = false
	a.global_position = t.menhir.global_position + Vector3(0.0, 0, -1.6)
	var va := a.vida
	j.global_position = t.menhir.global_position + Vector3(0, 0, 1.9)
	j.reset_physics_interpolation()
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -98), 4)
	cerca = 9.0
	for k in 40:
		await _espera(1)
		cerca = minf(cerca, _lejos(j, t.menhir))
	_toca(0, joy + Vector2(0, -98), false)
	_comprueba("al jugador tambien le corta el paso (%.2f m)" % cerca, cerca > 1.1)
	# si queda entre la camara y el personaje, se clarea
	juego.camara.guinada = PI
	await _espera(20)
	await _foto("6b_se_clarea")
	_comprueba("tapa al personaje y se clarea (%.1f)" % t.menhir._clarea, t.menhir._clarea > 0.7)
	juego.camara.guinada = 0.0
	# pero no los ataques
	_comprueba("los ataques del jugador pasan", Barrera.detiene(get_tree(), j.pecho(), t.menhir.global_position + Vector3(0, 1.2, -1.6), 0.1, j) == null and Barrera.detiene(get_tree(), a.pecho(), j.pecho(), 0.1, a) == t.menhir)
	# otro toque: estalla
	a.vida = 80.0
	a.global_position = t.menhir.global_position + Vector3(2.2, 0, -1.6)
	fuera.global_position = t.menhir.global_position + Vector3(-4.4, 0, 0)
	fuera.vida = 80.0
	j.global_position = t.menhir.global_position + Vector3(0, 0, 5.5)
	j.reset_physics_interpolation()
	await _espera(20)
	_comprueba("sigue en pie", t.en_pie())
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(4)
	await _foto("7_estalla")
	_comprueba("estalla: 16 a menos de 3,5 m (%.0f) y nada a 4,4 (%.0f)" % [80.0 - a.vida, 80.0 - fuera.vida], is_equal_approx(a.vida, 64.0) and is_equal_approx(fuera.vida, 80.0))
	_comprueba("ya no estorba y no queda activa", not t.en_pie() and get_tree().get_nodes_in_group(Barrera.GRUPO).filter(func(q: Barrera) -> bool: return q.bloquea()).is_empty() and j.repertorio.en_marcha() == null)
	_comprueba("la recarga sigue contando (%.1f)" % t.recarga, t.recarga > 0.5 and t.recarga < 8.0)
	await _espera(130)
	_comprueba("no queda nada", _nada())
	# toque corto: va derecho al blanco. Se queda 6 s, se agrieta y se rompe solo
	t.recarga = 0.0
	for e: Enemigo in [borde, fuera]:
		e.global_position = Vector3(0, 0, 60)
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(1.6, 0, -5.4)
	await _espera(30)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(2)
	_comprueba("con un toque corto va al blanco", _lejos(t.menhir, a) < 0.3)
	await _espera(26)
	var dura := 0
	for k in 420:
		await _espera(1)
		if k == 320:
			await _foto("8_se_agrieta")
		if not is_instance_valid(t.menhir) or not t.menhir.en_pie():
			dura = k
			break
	await _espera(8)
	await _foto("9_se_rompe")
	_comprueba("dura seis segundos en pie (%.2f)" % (dura / 60.0), dura > 345 and dura < 372)
	await _espera(120)
	_comprueba("y se borra todo", _nada())
	# un domo encima lo rompe en el aire
	t.recarga = 0.0
	a.vida = 80.0
	var domo := Domo.new()
	domo.duenno = a
	juego.add_child(domo)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(20)
	_toca(1, boton, false)
	await _espera(26)
	await _foto("10_barrera")
	_comprueba("una barrera lo rompe (%.0f, paradas %d)" % [a.vida, domo.paradas], is_equal_approx(a.vida, 80.0) and domo.paradas >= 1 and not t.en_pie())
	domo.deshace()
	await _espera(120)
	# sin blanco, al frente; y si se pierde el foco apuntando, no se queda a medias
	a.global_position = Vector3(0, 0, 60)
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(80)
	var lejos := j.global_position.z - ((juego.find_children("*", "Apunte", true, false)[0]) as Apunte).punto().z
	_comprueba("sin blanco se aleja hasta 13 m (%.1f)" % lejos, lejos > 12.5 and lejos < 13.2)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(60)
	_comprueba("al perder el foco cae y no queda a medias", j.repertorio.en_marcha() == null and is_nan(j.apunta) and _cuantas("Apunte") == 0)
