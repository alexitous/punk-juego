extends "res://pruebas/base_prueba.gd"
## Lo que tarda en codigo cada habilidad al lanzarla y mientras dura, sin contar el dibujo. En un movil es de 5 a 10 veces mas.


func _corre() -> void:
	var b: Botonera = juego.botonera
	var j: Jugador = juego.jugador
	await _espera(60)
	for id: String in Frutas.TODAS:
		await _come(id)
		await _espera(10)
		for i in j.repertorio.fruta.size():
			var t := j.repertorio.fruta[i]
			if not t.lista:
				continue
			var lanza := INF
			var peor := INF
			for v in 3:
				for k in 900:
					if t.puede() and j.repertorio.en_marcha() == null:
						break
					await _espera(1)
				for e: Enemigo in juego.enemigos:
					e.vida = 80.0
				var a := Time.get_ticks_usec()
				b._pulsa(i)
				lanza = minf(lanza, (Time.get_ticks_usec() - a) / 1000.0)
				var p := 0.0
				for k in 50:
					a = Time.get_ticks_usec()
					await get_tree().process_frame
					p = maxf(p, (Time.get_ticks_usec() - a) / 1000.0)
				peor = minf(peor, p)
				b._suelta(i)
				await _espera(40)
			print("COSTE %s/%s: lanzar %.2f ms, peor cuadro siguiente %.2f ms" % [id, t.id, lanza, peor])
			_comprueba("%s se lanza en menos de 2 ms" % t.id, lanza < 2.0)
