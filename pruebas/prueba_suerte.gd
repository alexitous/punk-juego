extends "res://pruebas/azar_comun.gd"
## Tirada larga de la fruta Azar: que las probabilidades salgan como dice AzarSuerte.PESOS, que la media sea de nivel 5 y que lo que
## se ensenna sea siempre lo que ha salido. Lo de fijar resultados es solo de las pruebas: sin fijar, manda el azar.

const VECES := 24000


## Parte de las veces que sale cada resultado
func _tirada(que: String) -> Array:
	var l := []
	l.resize((AzarSuerte.PESOS[que] as Array).size())
	l.fill(0)
	for k in VECES:
		l[AzarSuerte.saca(que)] += 1
	return l.map(func(n: int) -> float: return n / float(VECES))


func _corre() -> void:
	await _prepara()
	var dano := {"dados": AzarDado.DANO, "ruleta": AzarRuleta.DANO, "bote": AzarBote.OLEADAS.map(func(n: int) -> float: return n * AzarBote.GOLPE)}
	for que: String in AzarSuerte.PESOS:
		var pesos: Array = AzarSuerte.PESOS[que]
		var total := 0.0
		for p: float in pesos:
			total += p
		var sale := _tirada(que)
		var peor := 0.0
		var media := 0.0
		for i in pesos.size():
			var debe: float = pesos[i] / total
			# cuantas desviaciones tipicas se aparta de lo que debe
			peor = maxf(peor, absf(sale[i] - debe) / sqrt(debe * (1.0 - debe) / VECES))
			media += sale[i] * dano[que][i]
		_comprueba("%s, %d veces: %s %% (a %.1f desviaciones; hasta 4 vale). Dano medio %.1f" % [que, VECES, sale.map(func(x: float) -> float: return snappedf(x * 100.0, 0.1)), peor, media], peor < 4.0)
	# los gajos dibujados son los que se sortean
	var gajos := range(3).map(func(c: int) -> int: return AzarPiezas.COLORES.count(c))
	_comprueba("la ruleta tiene %s gajos rojos, negros y de cero, lo mismo que se sortea" % [gajos], gajos == AzarSuerte.PESOS["ruleta"])
	# los rodillos ensennan siempre lo que ha salido, y con los seis dibujos
	var mal := 0
	var vistos := {}
	for k in 3000:
		var salio := k % 3
		var r := AzarBote.reparte(salio)
		var distintos := {}
		for d: int in r:
			distintos[d] = true
			vistos[d] = vistos.get(d, 0) + 1
		mal += int(distintos.size() != 3 - salio)
	_comprueba("3000 repartos de la tragaperras: %d mal; salen los seis dibujos (%s)" % [mal, vistos.values()], mal == 0 and vistos.size() == 6 and vistos.values().min() > 1200)
	# y en el juego, sin fijar nada: dados de verdad contra un saco
	AzarSuerte._fijos.clear()
	var e := _planton(Vector3(0.0, 0.0, -2.4))
	e.vida_maxima = 100000.0
	e.vida = 100000.0
	e.aplomo = 0.0
	var caras := {}
	mal = 0
	for k in 60:
		_t(0).recarga = 0.0
		var antes := e.vida
		await _pulsa(0)
		var salio := -1
		for q in 60:
			await _espera(1)
			for n in juego.get_children():   # el anterior puede seguir clavado en el suelo
				if n is AzarDado and (n as AzarDado)._hace != AzarDado.CLAVADO:
					salio = (n as AzarDado).salio
			if e.vida < antes:
				break
		caras[salio + 1] = caras.get(salio + 1, 0) + 1
		mal += int(salio < 0 or not is_equal_approx(antes - e.vida, AzarDado.DANO[salio]))
		await _espera(4)
	_comprueba("60 dados de verdad: caras %s, %d con un dano que no es el suyo" % [caras, mal], mal == 0 and caras.size() == 6)
	_quita(e)
	await _espera(60)
	await _las_lanza_otro()


## Lo que lanza un bot contra el jugador: el resultado mira a la pantalla igual que si lo lanzara el, y a el le hace lo que dice
func _las_lanza_otro() -> void:
	await _al_centro()
	var bot: Bot = juego._bot("azar", Vector3(0.6, 0.0, -6.0))
	bot.humano = null
	bot.pelea = false
	await _espera(40)
	bot.presa = j
	bot.camara.guinada = PI
	bot.seleccion.elegido = j
	bot.rumbo = 0.0
	j.regenera = 0.0
	# habilidad, lo que se fija, cuadros con el dedo puesto, lo que quita y cuando se saca la foto
	for caso: Array in [[0, "dados", [4], 2, 12.0, 36], [1, "naipes", [], 2, 0.0, 14], [2, "ruleta", [0], 20, 24.0, 140], [4, "bote", [2], 2, 48.0, 178], [3, "", [], 2, 0.0, 22]]:
		await _al_centro()
		bot.global_position = Vector3(0.6, 0.0, -6.0)
		bot.reset_physics_interpolation()
		if caso[1] != "" and not (caso[2] as Array).is_empty():
			AzarSuerte.fija(caso[1], caso[2])
		var t: Tecnica = bot.repertorio.fruta[caso[0]]
		t.recarga = 0.0
		bot.repertorio.lanza(t, bot)
		var leido := false
		var fuera := 0.0
		var vida := j.vida
		for k in 300:
			await _espera(1)
			if k == caso[3]:
				t.suelta(bot)
			if k == caso[5]:
				await _foto("bot_%s" % t.id)
			var d := _uno(AzarDado) as AzarDado
			if d != null and d._hace == AzarDado.PARADO:
				if not leido:
					await _foto("bot_dados_cara")
				leido = leido or (d.global_basis.orthonormalized() * AzarPiezas.cara(d.salio).z).dot((AzarPiezas.ojo(d) - d.global_position).normalized()) > 0.9
				var c: Camera3D = juego.camara.lente
				for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
					var p := c.unproject_position(d.global_position + c.global_basis * Vector3(q.x, q.y, 0.0))
					fuera = maxf(fuera, maxf(maxf(-p.x, p.x - b.size.x), maxf(-p.y, p.y - b.size.y)))
			var m := _uno(AzarBote) as AzarBote
			if m != null and m._parados == 3:
				leido = leido or m.global_basis.z.dot((AzarPiezas.ojo(m) - m.global_position).normalized()) > 0.9
			if _restos().is_empty() and not t.activa and k > 60:
				break
		if caso[0] == 0:
			_comprueba("dados de un bot: el dado cabe entero en la pantalla (%.0f fuera)" % fuera, fuera <= 0.0)
		if caso[0] in [0, 4]:
			_comprueba("%s de un bot: se lee desde la pantalla del jugador y le quita %.0f" % [t.id, vida - j.vida], leido and is_equal_approx(vida - j.vida, caso[4]))
		elif caso[4] > 0.0:
			_comprueba("%s de un bot le quita %.0f" % [t.id, vida - j.vida], is_equal_approx(vida - j.vida, caso[4]))
	_comprueba("cambiazo de un bot: el jugador acaba donde estaba el (%.1f m)" % j.global_position.distance_to(Vector3(0.6, 0.0, -6.0)), j.global_position.distance_to(Vector3(0.6, 0.0, -6.0)) < 0.5)
	await _espera(60)
	_comprueba("y todo queda como estaba", _libre() and _restos().is_empty() and not bot.intocable and bot.camara.objetivo == bot)
