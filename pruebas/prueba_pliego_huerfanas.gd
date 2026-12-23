extends "res://pruebas/pliego_comun.gd"
## Se retira a un bot con lo suyo a medias, en varios momentos: lo que ha lanzado acaba solo y no queda nada en la escena.


func _corre() -> void:
	await _empieza()
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0.0, 0.0, -46.0), false)
	for i in 5:
		var quedan := 0
		for cuando: int in [2, 14, 30, 55, 80, 105]:
			var q: Bot = juego._bot("pliego", Vector3(0.0, 0.0, -40.0))
			q.humano = null
			q.pelea = false
			q.rumbo = PI
			await _espera(4)
			var t: Tecnica = q.repertorio.fruta[i]
			q.repertorio.lanza(t, q)
			await _espera(cuando)
			t.suelta(q)
			await _espera(3)
			juego.bots.erase(q)
			q.queue_free()
			await _espera(20)
			for k in 420:
				if _restos().is_empty():
					break
				await _espera(1)
			quedan += _restos().size()
			e.vida = 80.0
			e.global_position = Vector3(0.0, 0.0, -46.0)
			e.empuje = Vector3.ZERO
		_comprueba("%s: si su bot se va a medias, acaba sola" % FrutaPliego.tecnicas()[i].id, quedan == 0)
