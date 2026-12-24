extends "res://pruebas/base_prueba.gd"
## Bots: usan las habilidades de su fruta, pelean entre ellos y con el jugador, mueren y vuelven con otra fruta en otro sitio.
## Y al jugador le afecta lo que le hacen: aturdimientos, encierros, saltos y tiempo lento.

var _dano := {}            ## "quien recibe" -> dano total
var _vidas := {}


func _apunta() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if _vidas.has(e) and e.vida < _vidas[e] - 0.01:
			_dano[e] = _dano.get(e, 0.0) + _vidas[e] - e.vida
		_vidas[e] = e.vida


func _barreras() -> int:
	return get_tree().get_nodes_in_group(Barrera.GRUPO).size()


func _quita(b: Bot) -> void:
	juego.bots.erase(b)
	b.queue_free()


func _corre() -> void:
	var j: Jugador = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	await _espera(10)
	if OS.get_environment("FRUTA") != "":   # solo esa: que el bot sepa usar las cinco
		await _uno_a_uno(j)
		return
	await _al_jugador(j)
	await _uno_a_uno(j)
	await _muere_y_vuelve(j)
	await _pelea_libre(j)


# ---------------------------------------------------------------- lo que le hacen al jugador
func _al_jugador(j: Jugador) -> void:
	var b: Botonera = juego.botonera
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 5)
	await _espera(40)
	var iba := j.rapidez
	j.aturde(1.0)
	await _espera(20)
	var frenado := j.rapidez
	_toca(1, b.centro(0), true)
	await _espera(2)
	var lanzo := j.repertorio.en_marcha() != null
	_toca(1, b.centro(0), false)
	await _espera(40)
	_comprueba("aturdido se para (%.1f -> %.1f m/s), no lanza nada y luego sigue (%.1f)" % [iba, frenado, j.rapidez], iba > 4.0 and frenado < 0.1 and not lanzo and j.rapidez > 3.0)
	_toca(0, joy, false)
	await _espera(30)
	j.eleva(6.0)
	var alto := 0.0
	for k in 70:
		await get_tree().process_frame
		alto = maxf(alto, j.global_position.y)
	_comprueba("lo levantan %.2f m y cae" % alto, alto > 0.7 and alto < 1.6 and j.global_position.y < 0.05)
	_toca(1, b.centro(0), true)
	await _espera(6)
	var tenia := j.repertorio.en_marcha() != null
	j.preso = true
	await _espera(3)
	var sigue := j.repertorio.en_marcha() != null
	j.techo = 0.7
	await _espera(10)
	var chafado := j._modelo.scale.y
	j.preso = false
	_toca(1, b.centro(0), false)
	await _espera(40)
	_comprueba("encerrado suelta lo que hacia, se encoge (x%.2f) y al salir recupera la talla" % chafado, tenia and not sigue and chafado < 0.75 and j._modelo.scale.is_equal_approx(Vector3.ONE) and j._aire_meta == 0.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 5)
	await _espera(40)
	var p0 := j.global_position
	await _espera(30)
	var normal := p0.distance_to(j.global_position)
	j.tempo = 0.22
	p0 = j.global_position
	await _espera(30)
	var lento := p0.distance_to(j.global_position)
	j.tempo = 0.0
	await _espera(2)
	p0 = j.global_position
	await _espera(30)
	var parado := p0.distance_to(j.global_position)
	j.tempo = 1.0
	_toca(0, joy, false)
	await _espera(30)
	_comprueba("en medio segundo anda %.2f m; con el tiempo lento, %.2f; parado, %.2f" % [normal, lento, parado], normal > 1.8 and lento < normal * 0.35 and lento > 0.1 and parado < 0.01)


# ---------------------------------------------------------------- las siete frutas, contra otro bot que no se defiende
func _uno_a_uno(j: Jugador) -> void:
	j.global_position = Vector3(0, 0, 60)
	j.oculto = true
	# los mismos dos para todas: en el juego los bots no se borran nunca, solo cambian de fruta
	var a: Bot = juego._bot("panal", Vector3(0, 0, -4))
	var saco: Bot = juego._bot("geoda", Vector3(3, 0, -8))
	a.humano = null
	saco.pelea = false
	saco.vida_maxima = 100000.0
	saco.vida = 100000.0
	for id: String in _frutas():
		a._limpia()
		a.global_position = Vector3(0, 0, -4)
		saco.global_position = Vector3(3, 0, -8)
		a.usadas = {}
		a.pelea = true
		a._estrena(id)
		var quedan: Array = a.repertorio.fruta.map(func(t: Tecnica) -> String: return t.id)
		_dano.clear()
		_vidas.clear()
		var foto := 0
		for k in 60 * 180:   # elige al azar: en un minuto, 1 de cada 24 veces le quedaba una sin usar. Corta en cuanto usa las cinco
			await get_tree().process_frame
			_apunta()
			# para no esperar: las recargas corren al triple y va de herido a sano
			for t in a.repertorio.fruta:
				t.recarga = maxf(0.0, t.recarga - 2.0 / 60.0)
			if k % 600 == 0:
				a.vida = 40.0 if (k / 600) % 2 == 1 else 100.0
			if k % 240 < 100:   # como si le estuvieran pegando
				a._sin_dano = 0.0
			if saco.global_position.distance_to(Vector3(0, 0, -6)) > 25.0:
				saco.global_position = Vector3(0, 0, -6)
			quedan = quedan.filter(func(t: String) -> bool: return not a.usadas.has(t))
			if foto == 0 and a._usa != null and a._t > 0.3 and a.usadas.size() >= 3:
				foto = 1
				juego.camara.objetivo = a
				await _espera(20)
				await _foto("fruta_%s" % id)
				juego.camara.objetivo = j
			if quedan.is_empty() and k > 1500:
				break
		_comprueba("%s: usa las cinco (%s) y hace %.0f de dano" % [id, a.usadas, _dano.get(saco, 0.0)], quedan.is_empty() and _dano.get(saco, 0.0) > minf(40.0, 8.0 * Frutas.PODER[id]))   # a Verbena no se le puede pedir lo que a Idolo
		a.pelea = false
		a._suelta_boton()
		await _espera(420)
		_comprueba("%s: al parar no deja barreras ni a nadie tocado" % id, _barreras() == 0 and a.repertorio.en_marcha() == null and not saco.preso and saco.tempo == 1.0 and not saco.retiene and not a.intocable and not a.oculto)
	_quita(a)
	_quita(saco)
	await _espera(20)
	j.oculto = false
	j.global_position = Vector3.ZERO
	j.reset_physics_interpolation()


# ---------------------------------------------------------------- muerte y vuelta
func _muere_y_vuelve(j: Jugador) -> void:
	var a: Bot = juego._bot("", Vector3(2, 0, -6))
	a.pelea = false
	await _espera(30)
	await _foto("bot_de_pie")
	var repetidas := 0
	var frutas := {}
	var lejos := []
	for k in 8:
		var fruta := a.repertorio.id_fruta
		var sitio := a.global_position
		frutas[fruta] = true
		a.recibe(500.0, Vector3(0, 0, 1), 3.0)
		await _espera(2)
		if a.en_pie():
			break
		if k == 0:
			await _espera(40)
			await _foto("bot_caido")
			await _espera(120)
			_comprueba("a los 2,7 s sigue fuera", not a.en_pie())
			await _espera(30)
		else:
			await _espera(190)
		if a.repertorio.id_fruta == fruta:
			repetidas += 1
		lejos.append(snappedf(a.global_position.distance_to(j.global_position), 0.1))
		if not a.en_pie() or a.vida != a.vida_maxima or a.global_position.distance_to(sitio) < 0.5:
			repetidas += 100
	_comprueba("ocho muertes: vuelve siempre, con la vida llena, en otro sitio y con otra fruta (%s, a %s m)" % [frutas.keys(), lejos], repetidas == 0 and frutas.size() >= 3 and lejos.max() <= 12.5 and lejos.min() >= 6.5)
	_comprueba("cuenta las muertes: %d" % a.muertes, a.muertes == 8)
	_quita(a)
	await _espera(10)


# ---------------------------------------------------------------- el juego de verdad: tres bots y el jugador quieto
func _pelea_libre(j: Jugador) -> void:
	for i in 3:
		juego._bot("", Vector3(-3.0 + 3.0 * i, 0, -8))
	_dano.clear()
	_vidas.clear()
	var iban := {}             ## a por quien va cada uno: cuenta de cuadros
	var malos := 0             ## cuadros con el jugador encerrado
	var fuera := 0.0
	var nodos := 0
	var fotos := 0
	for k in 60 * 100:
		await get_tree().process_frame
		_apunta()
		if j.preso:
			malos += 1
		for b: Bot in juego.bots:
			if b.presa != null:
				var c := "jugador" if b.presa == j else "bot"
				iban[c] = iban.get(c, 0) + 1
			fuera = maxf(fuera, b.global_position.distance_to(j.global_position))
			if is_nan(b.global_position.x) or b.global_position.y < -1.0:
				_comprueba("un bot se ha ido del mundo", false)
				return
		if k == 1200:
			nodos = juego.get_child_count()
		if k % 700 == 350 and fotos < 8:
			fotos += 1
			await _foto("pelea_%d" % fotos)
	var muertes: Array = juego.bots.map(func(b: Bot) -> int: return b.muertes)
	var recibido: Array = juego.bots.map(func(b: Bot) -> int: return roundi(_dano.get(b, 0.0)))
	_comprueba("en 100 s mueren %s veces y reciben %s de dano" % [muertes, recibido], muertes.reduce(func(a: int, b: int) -> int: return a + b) >= 3 and recibido.min() > 40)
	var parte: float = iban.get("jugador", 0) / float(iban.get("jugador", 0) + iban.get("bot", 0))
	_comprueba("se reparten: el %.0f %% del tiempo van a por el jugador, que recibe %.0f" % [parte * 100.0, _dano.get(j, 0.0)], parte > 0.10 and parte < 0.65 and _dano.get(j, 0.0) > 20.0)
	_comprueba("el jugador pasa encerrado el %.0f %% del tiempo" % (malos / 60.0), malos / 60.0 < 20.0)
	_comprueba("no se alejan mas de %.0f m" % fuera, fuera < 45.0)
	_comprueba("no se acumulan restos: %d nodos a los 20 s y %d al final" % [nodos, juego.get_child_count()], juego.get_child_count() < nodos + 60)
	print("OK     usadas: ", juego.bots.map(func(b: Bot) -> Dictionary: return b.usadas))
