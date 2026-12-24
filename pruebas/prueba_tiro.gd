extends "res://pruebas/base_prueba.gd"
## Un disparo de fusil visto de lado: aviso, fogonazo, bala y cerrojo

func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	var j: Jugador = juego.jugador
	j.global_position = Vector3(3.2, 0, 0)
	j.rumbo = -PI * 0.5
	j.reset_physics_interpolation()
	juego.camara.set_process(false)
	juego.entrada.get_parent().visible = false
	var cam := Camera3D.new()
	cam.fov = 34.0
	juego.add_child(cam)
	cam.global_position = Vector3(-1.4, 1.75, 8.6)
	cam.look_at(Vector3(0.0, 1.0, 0))
	cam.current = true
	var m: Marine = juego._marine("fusil", Vector3(-3.4, 0, 0))
	m.pelea = false
	m.rumbo = PI * 0.5
	await _espera(60)
	cam.current = true
	m.seleccion.elegido = j
	m.repertorio.lanza(m.repertorio.fisico[0], m)
	var t: TecnicaFusil = m.repertorio.fisico[0]
	for k in 200:
		await _espera(1)
		if k in [30, 45]:
			await _foto("linea%d" % k)
		if t._tirado:
			await _foto("fuego0")
			await _espera(1)
			await _foto("fuego1")
			await _espera(1)
			await _foto("fuego2")
			await _espera(2)
			await _foto("fuego4")
			await _espera(28)
			await _foto("cerrojo")
			break
