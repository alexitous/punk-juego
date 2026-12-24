extends "res://pruebas/base_prueba.gd"
## Las dos armas de los marines, de cerca y por los dos lados

func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	juego.jugador.global_position = Vector3(0, 0, 60)
	juego.camara.set_process(false)
	juego.entrada.get_parent().visible = false
	var cam := Camera3D.new()
	cam.fov = 20.0
	juego.add_child(cam)
	cam.current = true
	var s := Armeria.sable()
	var f := Armeria.fusil()
	for n: Node3D in [s, f]:
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		juego.add_child(n)
	var t := 0
	for m: MeshInstance3D in [s, f, f.get_node("Cerrojo")]:
		var k: int = m.mesh.surface_get_array_len(0) / 3
		t += k
		print("OK    ", m.name, " ", k, " triangulos, ", m.mesh.get_surface_count(), " superficie, caja ", m.mesh.get_aabb())
	_comprueba("las dos armas suman %d triangulos" % t, t < 3200)
	# tumbados: la punta hacia la derecha
	s.transform = Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(-0.33, 1.45, 0))
	f.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(-0.22, 1.10, 0))
	for v in [["lado", Vector3(0, 1.25, 3.2)], ["otro", Vector3(0, 1.25, -3.2)], ["sesgo", Vector3(-1.9, 2.1, 2.2)], ["frente", Vector3(2.4, 1.6, 1.6)]]:
		cam.global_position = v[1]
		cam.look_at(Vector3(0, 1.25, 0))
		await _espera(3)
		await _foto(v[0])
