extends "res://pruebas/base_prueba.gd"
## El cofre de una isla: se abre solo al acercarse, da un punto de talento y nada mas que uno, la partida lo recuerda y con ese punto se aprende algo que sigue
## aprendido al volver a cargar.

var j: Jugador
var dicho := []


func _carrera() -> void:
	var p := Progreso.new(j)
	p.guarda = true
	p.de_datos(Partida.lee())
	p.premia.connect(func(que: Array) -> void: dicho.append(que))
	j.progreso = p
	j.pon_talentos(p.talentos)
	juego.talentos_boton.pon(j, juego.talentos_pantalla)
	juego.talentos_pantalla.quien = j


func _de_cerca(nombre: String, c: Cofre) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cam := Camera3D.new()
	cam.fov = 40.0
	juego.add_child(cam)
	cam.look_at_from_position(c.global_position + Vector3(0.9, 1.45, 1.9), c.global_position + Vector3.UP * 0.42)
	cam.make_current()
	j._modelo.visible = false
	await _foto(nombre)
	j._modelo.visible = true
	juego.camara.lente.make_current()
	cam.queue_free()


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_cofre_%d.json" % OS.get_process_id()
	Partida.borra()
	juego.pon_villa()
	_carrera()
	j.global_position = Vector3(0.0, 0.0, 6.0)
	j.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.30
	juego.camara.coloca()
	var c := Cofre.pon(juego, "migas", Vector3(0.0, 0.0, 2.6), 0.0, j)
	await _espera(20)
	_comprueba("de lejos esta cerrado y no da nada", not c.abierto and j.progreso.talentos.puntos() == 0)
	await _foto("1_cerrado")
	var topa := j.global_position
	j.set_physics_process(true)
	var palanca: Vector2 = juego.entrada._reposo()
	_toca(0, palanca, true)
	await _mueve(0, palanca, palanca + Vector2(0.0, -95.0), 3)
	await _espera(25)
	await _foto("2_se_abre")
	await _espera(60)
	_toca(0, palanca, false)
	await _espera(3)
	_comprueba("al acercarse se abre y da un punto: %s" % [dicho], c.abierto and j.progreso.talentos.puntos() == 1 and j.progreso.talentos.libres() == 1 and dicho.size() == 1)
	_comprueba("no se atraviesa (se queda a %.2f m)" % Vector2(j.global_position.x, j.global_position.z).distance_to(Vector2(0.0, 2.6)), topa.distance_to(j.global_position) > 1.0 and j.global_position.z > 2.6 + Cofre.FONDO * 0.5 + 0.2)
	await _foto("3_abierto")
	await _de_cerca("3b_de_cerca", c)
	await _espera(150)
	await _de_cerca("4_vacio", c)
	_comprueba("no da mas aunque se quede al lado, ni pidiendolo", j.progreso.talentos.puntos() == 1 and not j.progreso.abre_cofre("migas") and j.progreso.talentos.puntos() == 1)
	var id := ""
	for q: String in RamaTemple.TALENTOS:
		if j.progreso.talentos.pega(q) == "":
			id = q
			break
	_comprueba("a nivel 1, ese punto vale para aprender %s" % id, id != "" and j.progreso.talentos.aprende(id) and j.progreso.talentos.libres() == 0)
	_comprueba("la copia que calcula que pasaria tambien lo cuenta", j.progreso.talentos.copia().puntos() == 1)
	j.progreso.escribe()
	_carrera()
	_comprueba("al volver a cargar sigue abierto y %s aprendido: %s" % [id, Partida.lee()], j.progreso.cofres == ["migas"] and j.progreso.talentos.tiene(id) and j.progreso.talentos.puntos() == 1)
	c.queue_free()
	var otra := Cofre.pon(juego, "migas", Vector3(3.0, 0.0, 2.6), 0.0, j)
	await _espera(3)
	_comprueba("y al volver a la isla se encuentra abierto y vacio", otra.abierto and not otra._monton.visible and otra._bisagra.rotation.x < -1.5 and dicho.size() == 1)
	otra.queue_free()
	# partidas raras
	for raro: Array in [[["migas", "migas", "socaire"], 2], [["atlantida", 7, null, "migas"], 1], ["migas", 0], [null, 0], [{"migas": 1}, 0]]:
		var p := Progreso.new(j)
		p.de_datos({"nivel": 3, "cofres": raro[0]})
		_comprueba("cofres guardados %s: cuentan %d" % [raro[0], p.cofres.size()], p.cofres.size() == raro[1] and p.talentos.puntos() == 2 + int(raro[1]))
	Partida.borra()
