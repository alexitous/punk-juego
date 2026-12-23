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
		print("OK    %s: %d triangulos con el contorno" % [n, (piezas[n] as ArrayMesh).surface_get_array_index_len(0) / 3])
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
	# la manta puesta, por delante, de lado y por detras
	juego.camara.guinada = 0.0
	j.global_position = Vector3.ZERO
	j.rumbo = 0.0
	j.en_aire(true, "agacha")
	await _espera(40)
	var m := SiestaManta.pon(j)
	for g in 3:
		await _espera(30)
		for v: Array in [["frente", 0.45], ["lado", 1.6], ["detras", 3.0]]:
			cam.global_position = Vector3(sin(v[1]) * 3.3, 1.35, cos(v[1]) * 3.3)
			cam.look_at(Vector3(0, 0.72, 0))
			await _espera(1)
			await _foto("manta_%d_%s" % [g, v[0]])
		j.golpeado.emit(1.0, Vector3.BACK)
	j.en_aire(false)
	await _espera(100)
	# gorro y almohadon al hombro
	j.rumbo = 0.0
	SiestaSueno.de_quien(j).contagia(j, 0, {})
	SiestaAlmohadon.pon(j, 6.0)
	await _espera(40)
	for v: Array in [["frente", 0.5], ["lado", 1.7], ["detras", 3.3]]:
		cam.global_position = Vector3(sin(v[1]) * 3.6, 1.6, cos(v[1]) * 3.6)
		cam.look_at(Vector3(0, 1.2, 0))
		await _espera(1)
		await _foto("gorro_%s" % v[0])
	# una oveja de cerca
	var o := SiestaMalla.nodo(SiestaPiezas.oveja())
	juego.add_child(o)
	o.position = Vector3(8, 0, 0)
	var r := SiestaMalla.nodo(SiestaPiezas.reloj())
	juego.add_child(r)
	r.position = Vector3(9.6, 0, 0)
	for v: Array in [["frente", 0.0], ["tres", 0.6], ["otro", 2.5]]:
		cam.global_position = Vector3(8.8 + sin(v[1]) * 3.4, 1.3, cos(v[1]) * 3.4)
		cam.look_at(Vector3(8.8, 0.7, 0))
		await _espera(1)
		await _foto("cerca_%s" % v[0])
