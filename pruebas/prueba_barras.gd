extends "res://pruebas/base_prueba.gd"
## Barras de vida, nombres, fichas del borde, textos y flecha, para compararlos con otra version

func _corre() -> void:
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	juego.get_viewport().disable_3d = true
	var sitios := [Vector3(-1.6, 0, -4), Vector3(1.8, 0, -9), Vector3(9, 0, 5)]
	var l := []
	for i in 3:
		var b: Bot = juego._bot(["idolo", "verbena", "nimbo"][i], sitios[i])
		b.pelea = false
		l.append(b)
	await _espera(60)
	await _foto("1_puestas")
	seed(3)
	l[0].recibe(34.0, Vector3.BACK)
	l[1].recibe(12.0, Vector3.BACK)
	juego.jugador.recibe(20.0, Vector3.BACK)
	juego.marcador.texto(Vector3(0, 1.6, -5), "BLOQUEADO", Color(0.62, 0.28, 0.08))
	await _espera(10)
	await _foto("2_golpeados")
	await _espera(24)
	await _foto("3_se_apagan")
	juego.seleccion.elige(l[1])
	await _espera(40)
	await _foto("4_elegido")
	for k in 40:
		juego.jugador.global_position += Vector3(0, 0, -0.09)
		await _espera(1)
	await _foto("5_mas_cerca")
	juego.camara.guinada += PI
	await _espera(40)
	await _foto("6_de_espaldas")
	l[2].recibe(999.0, Vector3.BACK)
	await _espera(50)
	await _foto("7_uno_caido")
	_comprueba("fotos hechas", true)
