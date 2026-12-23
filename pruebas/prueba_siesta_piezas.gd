extends "res://pruebas/base_prueba.gd"
## Muestrario de la fruta Siesta: cada pieza suelta, de cerca y por varios lados, y las posturas del personaje. No comprueba nada: es para mirarlo.
## pruebas/corre.sh siesta_piezas <carpeta> 1600x900


func _corre() -> void:
	var j: Jugador = juego.jugador
	juego.entrada.get_parent().visible = false
	for e: Enemigo in juego.enemigos:
		e.global_position = Vector3(0, 0, 60)
	j.global_position = Vector3(0, 0, 30)
	var cam := Camera3D.new()
	juego.add_child(cam)
	cam.fov = 40.0
	cam.current = true
	var piezas := {"almohada": SiestaPiezas.almohada(), "pluma": SiestaPiezas.pluma(), "oveja": SiestaPiezas.oveja(), "valla": SiestaPiezas.valla(), "reloj": SiestaPiezas.reloj(), "gorro": SiestaPiezas.gorro(), "zeta": SiestaPiezas.zeta(), "aro": SiestaPiezas.aro(), "manta0": SiestaPiezas.manta(0), "manta1": SiestaPiezas.manta(1), "manta2": SiestaPiezas.manta(2), "manta3": SiestaPiezas.manta(3)}
	for n: String in piezas:
		print("OK    %s: %d triangulos con el contorno" % [n, (piezas[n] as ArrayMesh).surface_get_array_len(0) / 3])
	var sueltas: Array[MeshInstance3D] = []
	for n: String in piezas:
		var p := SiestaMalla.nodo(piezas[n])
		juego.add_child(p)
		sueltas.append(p)
	# cuatro columnas y tres filas, vistas de frente, a tres cuartos y por detras
	for vista: Array in [["a", 0.0], ["b", 55.0], ["c", 150.0]]:
		for i in sueltas.size():
			var talla: float = [1.0, 2.6, 1.25, 0.75, 1.0, 2.4, 1.2, 0.9, 1.0, 1.0, 1.0, 0.85][i]
			sueltas[i].position = Vector3(-3.0 + 2.0 * (i % 4), 4.4 - 2.0 * (i / 4), 0.0)
			sueltas[i].basis = Basis(Vector3.UP, deg_to_rad(vista[1])).scaled(Vector3.ONE * talla)
			if i in [1, 6, 7]:
				sueltas[i].position.y += 0.75
		cam.global_position = Vector3(0, 4.0, 9.6)
		cam.look_at(Vector3(0, 3.1, 0))
		await _espera(2)
		await _foto("piezas_%s" % vista[0])
	for p in sueltas:
		p.visible = false
	# posturas
	juego.camara.guinada = 0.0
	j.global_position = Vector3.ZERO
	j.rumbo = PI * 0.25
	for toma: String in ["agacha", "invoca", "cruz"]:
		j.en_aire(true, toma)
		await _espera(40)
		cam.global_position = Vector3(0, 1.3, 3.6)
		cam.look_at(Vector3(0, 0.8, 0))
		await _foto("pose_%s" % toma)
	j.en_aire(false)
