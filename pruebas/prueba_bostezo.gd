extends "res://pruebas/base_siesta.gd"
## Bostezo: la O avanza 8 m, frena al 45 %, y a los 0,8 s el que la recibe bosteza y se lo pega a otro. Dos contagios como mucho.


func _corre() -> void:
	var j := await _prepara()
	var t: TecnicaBostezo = j.repertorio.actuales()[1]
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.24
	j.rumbo = PI
	var p := j.global_position
	# en zigzag: la O grande solo pilla al primero
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p + Vector3(-1.0, 0, -5.0), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, p + Vector3(2.8, 0, -6.4), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, p + Vector3(-2.6, 0, -9.0), false)
	var d := _enemigo(Enemigo.Tipo.LANZADOR, p + Vector3(2.0, 0, -14.6), false)
	juego.seleccion.elegido = a
	await _espera(20)
	await _pulsa(1)
	await _espera(18)
	await _foto("1_abre_la_boca")
	_comprueba("se estira con la O en la boca", j._aire_meta == 1.0 and _cuantas("SiestaAro") == 1 and j.repertorio.en_marcha() == t)
	_toca(2, juego.botonera.centro(3), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(3), false)
	_comprueba("bostezando no salen ovejas", _cuantas("SiestaRebano") == 0)
	var toca := {}
	var gente := [a, b, c, d]
	var aros := {}
	var sale := -1
	var fotos := {}
	var peor := 1.0
	for k in 420:
		await _espera(1)
		for n in get_tree().get_nodes_in_group(SiestaAro.GRUPO):
			aros[n.get_instance_id()] = true
			if n.suelto and not n.contagio and sale < 0:
				sale = k
		for i in 4:
			if not toca.has(i) and gente[i].vida < 80.0:
				toca[i] = k
				peor = minf(peor, gente[i].freno()) if i > 9 else peor
				await _espera(2)
				await _foto("3_toca_%d" % (i + 1))
		if sale >= 0 and k == sale + 26:
			await _foto("2_vuela")
		for i in 3:
			if toca.has(i) and k == toca[i] + 40 and not fotos.has(i):
				fotos[i] = true
				await _foto("4_bosteza_%d" % (i + 1))
			if toca.has(i) and k == toca[i] + 60 and not fotos.has(10 + i):
				fotos[10 + i] = true
				await _foto("5_contagia_%d" % (i + 1))
			if toca.has(i) and k == toca[i] + 20:
				_comprueba("al %d le entra sueno: anda al 45 %% y lleva gorro" % (i + 1), is_equal_approx(gente[i].freno(), 0.45) and _sueno(gente[i]) != null)
		if toca.size() >= 3 and k > toca.values().max() + 100:
			break
	_comprueba("va pasando de uno a otro: %s" % str(toca), toca.has(0) and toca.has(1) and toca.has(2) and toca[0] < toca[1] and toca[1] < toca[2])
	if toca.has(0) and toca.has(1):
		_comprueba("el primero bosteza a los 0,8 s y el suyo tarda en llegar (%.2f s)" % ((toca[1] - toca[0]) / 60.0), toca[1] - toca[0] > 50 and toca[1] - toca[0] < 130)
	_comprueba("dos contagios como mucho: el cuarto se libra y han salido %d aros" % aros.size(), not toca.has(3) and is_equal_approx(d.vida, 80.0) and aros.size() == 3)
	_comprueba("molesta mas que hiere: 2 de dano a cada uno", is_equal_approx(a.vida, 78.0) and is_equal_approx(b.vida, 78.0) and is_equal_approx(c.vida, 78.0))
	_comprueba("en recarga y libre (%.1f)" % t.recarga, j.repertorio.en_marcha() == null and is_nan(j.apunta) and j._aire_meta == 0.0 and t.recarga > 0.0)
	await _espera(200)
	_comprueba("a los dos segundos y medio se les pasa", gente.all(func(e: Enemigo) -> bool: return is_equal_approx(e.freno(), 1.0) and _sueno(e) == null))
	await _espera(60)
	_comprueba("no queda nada", _nada())
	# uno que anda: va mas despacio de verdad
	_aparta(gente)
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = p + Vector3(0, 0, -6.0)
	a.despierto = true
	juego.seleccion.elegido = a
	await _espera(10)
	var va := a.velocity.length()
	await _pulsa(1)
	for k in 200:
		await _espera(1)
		if a.vida < 80.0:
			break
	await _espera(42)
	_comprueba("de %.1f m/s pasa a %.1f" % [va, a.velocity.length()], va > 1.5 and a.velocity.length() < va * 0.6 and _sueno(a) != null)
	a.despierto = false
	await _espera(220)
	# a nueve metros y medio no llega
	_aparta(gente)
	juego.seleccion.elegido = null
	t.recarga = 0.0
	b.vida = 80.0
	b.global_position = p + Vector3(0, 0, -9.9)
	await _espera(10)
	await _pulsa(1)
	await _espera(170)
	_comprueba("a diez metros no llega (%.0f)" % b.vida, is_equal_approx(b.vida, 80.0))
	# una barrera la rompe
	t.recarga = 0.0
	b.global_position = p + Vector3(0, 0, -5.0)
	var domo := _domo(b)
	await _espera(20)
	await _pulsa(1)
	await _espera(170)
	_comprueba("una barrera la rompe (%.0f, paradas %d)" % [b.vida, domo.paradas], is_equal_approx(b.vida, 80.0) and domo.paradas >= 1 and _cuantas("SiestaAro") == 0)
	domo.deshace()
	await _espera(40)
	# a un personaje de verdad: se estira para bostezar y despues queda libre
	_aparta(gente)
	var bot: Bot = juego._bot("forja", p + Vector3(0, 0, -4.5))
	bot.pelea = false
	await _espera(40)
	t.recarga = 0.0
	await _pulsa(1)
	var estira := false
	for k in 260:
		await _espera(1)
		if bot._aire_meta == 1.0 and not estira:
			estira = true
			await _espera(16)
			await _foto("6_bosteza_un_bot")
	_comprueba("un bot se estira al bostezar y luego queda libre", estira and bot._aire_meta == 0.0 and is_equal_approx(bot.freno(), 1.0) and bot.puede_actuar() and _sueno(bot) == null)
	# si muere con el gorro puesto, no se queda
	t.recarga = 0.0
	bot.vida = 1.0
	bot.global_position = p + Vector3(0, 0, -3.0)
	await _espera(5)
	await _pulsa(1)
	await _espera(100)
	_comprueba("si cae, el sueno se va con el", not bot.en_pie() and _sueno(bot) == null)
	juego.bots.erase(bot)
	bot.queue_free()
	await _espera(120)
	# al jugador: un bot con esta fruta le pega el sueno; anda despacio, bosteza el y luego queda como estaba
	var otro: Bot = juego._bot("siesta", p + Vector3(0, 0, -4.0))
	otro.pelea = false
	await _espera(40)
	otro.presa = j
	otro.seleccion.elegido = j
	otro.camara.guinada = 0.0
	otro.rumbo = 0.0
	otro.repertorio.lanza(otro.repertorio.fruta[1], otro)
	var vio := {}
	for k in 330:
		await _espera(1)
		if is_equal_approx(j.freno(), 0.45):
			vio["lento"] = true
		if j._aire_meta == 1.0:
			vio["bosteza"] = int(vio.get("bosteza", 0)) + 1
			if vio["bosteza"] == 12:
				await _foto("7_bosteza_el_jugador")
		if _sueno(j) != null and int(vio.get("bosteza", 0)) == 0 and k % 20 == 0:
			await _pulsa(0, 1)      # aunque este pegando cuando le toca bostezar
	_comprueba("al jugador tambien (%s)" % str(vio), vio.has("lento") and int(vio.get("bosteza", 0)) > 8)
	_comprueba("y queda como estaba", j._aire_meta == 0.0 and j.puede_actuar() and is_equal_approx(j.freno(), 1.0) and _sueno(j) == null and is_nan(j.apunta))
	juego.bots.erase(otro)
	otro.queue_free()
	await _espera(200)
	_comprueba("y no queda nada al final", _nada())
