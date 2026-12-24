extends "res://pruebas/base_prueba.gd"
## Cada fruta contra tres marines: que sus habilidades valgan contra ellos, que ellos le den a su dueno y que nadie se quede trabado, deforme o sin arma.
## FRUTA=<id>: solo esa. SEGUNDOS=<por fruta, 45>

func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	var j: Jugador = juego.jugador
	j.global_position = Vector3(0, 0, 70)
	j.oculto = true
	var segundos := int(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 45
	await _espera(10)
	var rival: Bot = juego._bot("panal", Vector3(0, 0, 0))
	rival.humano = null
	rival.vida_maxima = 100000.0
	var marines: Array[Marine] = []
	for i in 3:
		var m: Marine = juego._marine("", Vector3(-3.0 + 3.0 * i, 0, -8))
		m.humano = null
		marines.append(m)
	for id: String in _frutas():
		rival._limpia()
		rival.global_position = Vector3.ZERO
		rival._estrena(id)
		rival.vida = rival.vida_maxima
		rival.pelea = true
		var caen := 0
		for i in 3:
			marines[i]._vuelve()
			marines[i].global_position = Vector3(-3.0 + 3.0 * i, 0, -8)
			marines[i].pelea = true
			marines[i].muertes = 0
		for k in segundos * 60:
			await get_tree().process_frame
			for t in rival.repertorio.fruta:
				t.recarga = maxf(0.0, t.recarga - 1.0 / 60.0)
			for u: Bot in [rival] + marines:      # que no se vayan lejos
				if Vector2(u.global_position.x, u.global_position.z).length() > 30.0:
					u.global_position = Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
		for m in marines:
			caen += m.muertes
			m.pelea = false
			m._suelta_boton()
		var dano := rival.vida_maxima - rival.vida
		rival.pelea = false
		rival._suelta_boton()
		await _espera(900)
		var mal := []
		for m in marines:
			if not m.en_pie():
				await _espera(200)
			var suya: Node3D = m._fusil if m.arma == Marine.Arma.FUSIL else m._sable
			if m.preso or m.tempo != 1.0 or m.intocable or m.oculto or m.retiene or m.encarado or m.mira.visible or m.repertorio.en_marcha() != null or not suya.is_visible_in_tree() or not m._modelo.scale.is_equal_approx(Vector3.ONE) or m.repertorio.id_fruta != "" or absf(m.global_position.y) > 0.05:
				mal.append("%s preso %s tempo %.2f intocable %s oculto %s en marcha %s arma a la vista %s talla %s y %.2f" % [m.rotulo(), m.preso, m.tempo, m.intocable, m.oculto, m.repertorio.en_marcha().id if m.repertorio.en_marcha() else "-", suya.is_visible_in_tree(), m._modelo.scale, m.global_position.y])
		_comprueba("%s: tumba a %d marines en %d s y le quitan %.0f; luego quedan como nuevos %s" % [id, caen, segundos, dano, mal], mal.is_empty() and dano > 0.0 and (caen > 0 or Frutas.PODER[id] < 4))
