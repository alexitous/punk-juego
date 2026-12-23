extends "res://pruebas/base_siesta.gd"
## Ovejas: cinco saltan la valla y botan 9 m; 3 de dano cada una y, a la tercera, el rival se duerme 1,2 s.


func _corre() -> void:
	var j := await _prepara()
	var t: TecnicaOvejas = j.repertorio.actuales()[3]
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.24
	j.rumbo = PI
	var p := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p + Vector3(0.0, 0, -5.5), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, p + Vector3(-3.0, 0, -5.0), false)
	juego.seleccion.elegido = a
	await _espera(20)
	await _pulsa(3)
	_comprueba("planta la valla y no puede lanzar otra", _cuantas("SiestaRebano") == 1 and j.repertorio.en_marcha() == t)
	var r := t.rebano
	await _espera(14)
	await _foto("1_primera")
	await _espera(10)
	await _foto("2_salta")
	var libre := -1
	var dormido := -1
	var tres := -1
	var dio := []
	for k in 200:
		await _espera(1)
		if libre < 0 and j.repertorio.en_marcha() == null:
			libre = k + 27
		if k == 14:
			await _foto("3_en_fila")
		if k == 34:
			await _foto("4_en_fila_2")
		if is_instance_valid(r) and r.golpes.has(a) and dio.size() < r.golpes[a]:
			dio.append(k)
			if dio.size() == 3:
				tres = k
				dormido = k if _sueno(a) != null and _sueno(a).dormido() else -1
				await _espera(10)
				await _foto("5_se_duerme")
	_comprueba("queda libre enseguida (%.2f s)" % (libre / 60.0), libre > 0 and libre < 40)
	_comprueba("le dan las cinco, 3 cada una (%.0f): %s" % [80.0 - a.vida, dio], is_equal_approx(a.vida, 65.0) and dio.size() == 5)
	_comprueba("a la tercera se duerme", dormido >= 0 and dormido == tres)
	_comprueba("al que no esta en el camino no le tocan", is_equal_approx(b.vida, 80.0))
	await _espera(120)
	_comprueba("se despierta y no queda nada", _sueno(a) == null and _nada())
	# dos ovejas no duermen; y llegan a nueve metros de la valla, no mas
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = p + Vector3(0.0, 0, -12.5)
	juego.seleccion.elegido = null
	await _espera(10)
	await _pulsa(3)
	r = t.rebano
	var lejos := 0.0
	for k in 220:
		await _espera(1)
		if is_instance_valid(r):
			for i in 5:
				if r._s[i] != INF and r._s[i] > 0.0:
					lejos = maxf(lejos, r._s[i] - SiestaRebano.ANTES)
	_comprueba("llegan a 9 m de la valla (%.1f) y no tocan al de 12 (%.0f)" % [lejos, a.vida], absf(lejos - 9.0) < 0.25 and is_equal_approx(a.vida, 80.0))
	# una barrera las para a todas
	t.recarga = 0.0
	a.global_position = p + Vector3(0.0, 0, -6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(3)
	await _espera(200)
	_comprueba("una barrera las para (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas == 5)
	d.deshace()
	await _espera(60)
	# a un bot: dormido no hace nada, se agacha, y al despertar queda libre
	_aparta([a, b])
	var bot: Bot = juego._bot("forja", p + Vector3(0, 0, -5.0))
	bot.pelea = false
	await _espera(40)
	t.recarga = 0.0
	await _pulsa(3)
	var duerme := 0
	for k in 260:
		await _espera(1)
		if _sueno(bot) != null and _sueno(bot).dormido():
			duerme += 1
			if duerme == 1:
				_comprueba("un bot dormido no puede actuar", not bot.puede_actuar())
			if duerme == 34:
				await _foto("6_bot_dormido")
	_comprueba("duerme %.2f s y queda libre" % (duerme / 60.0), duerme > 66 and duerme < 80 and bot.puede_actuar() and bot._aire_meta == 0.0)
	juego.bots.erase(bot)
	bot.queue_free()
	await _espera(100)
	_comprueba("y no queda nada al final", _nada())
