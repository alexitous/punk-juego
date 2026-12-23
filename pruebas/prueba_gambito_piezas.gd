extends "res://pruebas/base_prueba.gd"
## Muestrario de las piezas de Gambito, para mirarlas quietas. No comprueba nada.


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("gambito")
	for e: Enemigo in juego.enemigos:
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.12
	juego.camara.distancia = 7.0
	var x := -5.4
	var t0 := Time.get_ticks_usec()
	for cual: String in ["peon", "alfil", "caballo", "torre", "dama"]:
		var p := GambitoPieza.crea(cual, 0.0)
		p.position = Vector3(x, 0, -3.0)
		p.rotation.y = 0.0 if cual != "caballo" else PI * 0.42
		juego.add_child(p)
		var q := GambitoPieza.crea(cual, 1.0)
		q.position = Vector3(x + 0.6, 0, -7.0)
		q.rotation.y = 0.5 if cual != "caballo" else -PI * 0.3
		juego.add_child(q)
		print("PIEZA ", cual, " triangulos ", p.mesh.surface_get_array_len(0) / 3)
		x += 2.4 if cual == "peon" else 2.7
	print("TALLAR ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	var lista := []
	for i in 8:
		lista.append([Vector3(-3.5 + i, 0, -0.8), 1.0, 0.0, i % 2, 0.0, 90.0])
	lista.append([Vector3(5.0, 0, -0.8), 1.4, PI * 0.25, 2, 0.0, 90.0])
	GambitoCasillas.crea(juego, lista)
	j.global_position = Vector3(0, 0, 1.4)
	await _espera(40)
	await _foto("piezas")
	juego.camara.guinada = 0.5
	juego.camara.cabeceo = 0.35
	await _espera(20)
	await _foto("piezas_2")
