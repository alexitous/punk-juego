extends "res://pruebas/base_prueba.gd"
## Marines rasos: sin fruta nunca, con sable o fusil, y sin pegarse entre ellos. El del fusil avisa, se le puede esquivar, acciona el cerrojo entre tiro
## y tiro y guarda la distancia; el del sable la acorta. Y una pelea con el jugador quieto para ver cuanto aprietan.

var _j: Jugador


func _pon(arma: String, donde: Vector3, pelea := true) -> Marine:
	var m: Marine = juego._marine(arma, donde)
	m.humano = null
	m.pelea = pelea
	return m


func _fuera(gente: Array) -> void:
	for m: Bot in gente:
		juego.bots.erase(m)
		m.queue_free()
	for b in _balas():
		b.queue_free()
	_j.global_position = Vector3.ZERO
	_j.empuje = Vector3.ZERO
	juego.entrada.vector = Vector2.ZERO
	await _espera(30)
	_j.vida = _j.vida_maxima


func _balas() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n is Bala and not n.is_queued_for_deletion())


func _corre() -> void:
	_j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	_j.vida_maxima = 10000.0
	_j.vida = 10000.0
	_j.regenera = 0.0
	await _espera(10)
	await _reparto()
	await _en_paz()
	await _tirador()
	await _esquiva()
	await _se_la_quitan()
	await _se_esfuma()
	await _tapado()
	await _de_cerca()
	await _espadachin()
	await _a_medias()
	await _caen()
	await _aprietan()


# ---------------------------------------------------------------- quien sale
func _reparto() -> void:
	juego._salen_los_bots()
	for k in 1500:
		if juego.bots.size() == juego.MARINES + juego.RIVALES:
			break
		await _espera(1)
	var suyos: Array = juego.bots.filter(func(b: Bot) -> bool: return b is Marine)
	_comprueba("salen %d marines y %d rival con fruta" % [suyos.size(), juego.bots.size() - suyos.size()], suyos.size() == 3 and juego.bots.size() == 4)
	var armas := {"sable": 0, "fusil": 0}
	var iguales := 0
	var con_fruta := 0
	for k in 300:
		var m: Marine = suyos[k % 3]
		m._vuelve()
		armas[m.rotulo().to_lower()] += 1
		con_fruta += 1 if m.repertorio.id_fruta != "" or not m.repertorio.fruta.is_empty() or m._sable.visible == m._fusil.visible else 0
		iguales += 1 if suyos.all(func(q: Marine) -> bool: return q.arma == m.arma) else 0
	_comprueba("300 vueltas: ninguno con fruta (%d), siempre un arma sola y nunca los tres con la misma (%d): %s" % [con_fruta, iguales, armas], con_fruta == 0 and iguales == 0 and armas["sable"] > 90 and armas["fusil"] > 90)
	var rival: Bot = juego.bots.filter(func(b: Bot) -> bool: return not b is Marine)[0]
	_comprueba("el rival si tiene fruta (%s) y lleva su color" % rival.repertorio.id_fruta, rival.repertorio.fruta.size() == 5 and (rival._piel.get_shader_parameter("color_zona") as Color).is_equal_approx(rival.color()))
	await _fuera(juego.bots.duplicate())


func _en_paz() -> void:
	_j.oculto = true
	var a := _pon("sable", Vector3(-1.5, 0, -6))
	var b := _pon("fusil", Vector3(1.5, 0, -7))
	var atacan := 0
	for k in 300:
		await _espera(1)
		atacan += 1 if a.presa != null or b.presa != null or a.repertorio.en_marcha() != null or b.repertorio.en_marcha() != null else 0
	_comprueba("dos marines solos no se pegan", atacan == 0 and a.vida == a.vida_maxima and b.vida == b.vida_maxima)
	_j.oculto = false
	await _fuera([a, b])


# ---------------------------------------------------------------- fusil
func _tirador() -> void:
	var m := _pon("fusil", Vector3(0, 0, -10))
	var tiros: Array[float] = []
	var danos: Array[float] = []
	var avisa := 0.0
	var avisos: Array[float] = []
	var cerrojo := 0.0
	var cerca := INF
	var lejos := 0.0
	var de_espaldas := 0
	var antes := _j.vida
	var habia := {}
	for k in 60 * 40:
		await _espera(1)
		if m.mira.visible:
			avisa += 1.0 / 60.0
		for b in _balas():
			if not habia.has(b.get_instance_id()):
				habia[b.get_instance_id()] = true
				tiros.append(k / 60.0)
				avisos.append(avisa)
				avisa = 0.0
		if _j.vida < antes:
			danos.append(antes - _j.vida)
			antes = _j.vida
		cerrojo = maxf(cerrojo, absf((m._fusil.get_node("Cerrojo") as Node3D).position.y - Armeria.CERROJO))
		var d := _j.global_position - m.global_position
		if k > 180:
			cerca = minf(cerca, d.length())
			lejos = maxf(lejos, d.length())
			de_espaldas += 1 if m.global_basis.z.dot(d.normalized()) < 0.6 else 0
	var ritmo := (tiros[-1] - tiros[0]) / (tiros.size() - 1) if tiros.size() > 1 else 0.0
	_comprueba("en 40 s dispara %d veces, una cada %.1f s, y al que esta quieto le da %d veces con %s" % [tiros.size(), ritmo, danos.size(), danos.slice(0, 3)], tiros.size() >= 6 and ritmo >= TecnicaFusil.RECARGA + 0.5 and danos.size() >= tiros.size() - 1 and danos.all(func(x: float) -> bool: return is_equal_approx(x, TecnicaFusil.DANO)))
	_comprueba("la linea avisa antes de cada tiro (%.2f s la que menos)" % avisos.min(), avisos.min() > 0.75)
	_comprueba("acciona el cerrojo (corre %.0f mm)" % (cerrojo * 1000.0), cerrojo > Armeria.RECORRIDO * 0.8)
	_comprueba("guarda la distancia (de %.1f a %.1f m) y no le da la espalda (%d cuadros)" % [cerca, lejos, de_espaldas], cerca > 3.2 and lejos < 16.0 and de_espaldas < 30)
	await _fuera([m])


## Corriendo siempre recto lo alcanza; quien cambia de rumbo cuando la linea se enciende, se libra
func _esquiva() -> void:
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	for cambia: bool in [false, true]:
		var dados := 0
		var tiros := 0
		var corre := INF
		for k in 8:
			var m := _pon("fusil", Vector3(0, 0, -9), false)
			_j.global_position = Vector3(-4.0, 0, 0)
			_j.reset_physics_interpolation()
			juego.camara.guinada = 0.0
			var lado := Vector2(100.0, 0.0)
			var antes := _j.vida
			_toca(0, joy, true)
			await _mueve(0, joy, joy + lado, 3)
			await _espera(40)
			corre = minf(corre, _j.velocity.x)
			_a_tiro(m)
			var t: TecnicaFusil = m.repertorio.fisico[0]
			for i in 150:
				juego.camara.guinada = 0.0
				if cambia and lado.x > 0.0 and t._t > TecnicaFusil.APUNTA - TecnicaFusil.FIJA + 0.15:      # lo que se tarda en verla
					lado = -lado
					await _mueve(0, joy - lado, joy + lado, 2)
				await _espera(1)
			_toca(0, joy, false)
			tiros += 1 if t._tirado else 0
			dados += 1 if _j.vida < antes else 0
			await _fuera([m])
		if cambia:
			_comprueba("si cambia de rumbo al encenderse la linea, se libra: %d de %d" % [tiros - dados, tiros], tiros == 8 and dados <= 1)
		else:
			_comprueba("corriendo recto a %.1f m/s le da %d de %d" % [corre, dados, tiros], corre > 4.0 and tiros == 8 and dados >= 6)


func _a_tiro(m: Marine) -> void:
	m.presa = _j
	m.seleccion.elegido = _j
	m.repertorio.lanza(m.repertorio.fisico[0], m)


func _se_la_quitan() -> void:
	for que: String in ["golpe", "rasguno", "aturdido", "encerrado", "muerto"]:
		var m := _pon("fusil", Vector3(0, 0, -8), false)
		await _espera(10)
		_a_tiro(m)
		await _espera(30)
		var apuntaba := m.encarado and m.mira.visible
		match que:
			"golpe": m.recibe(14.0, Vector3.FORWARD)
			"rasguno": m.recibe(3.0, Vector3.FORWARD)
			"aturdido": m.aturde(0.6)
			"encerrado": m.preso = true
			"muerto": m.recibe(500.0, Vector3.FORWARD)
		await _espera(3)
		var sigue := m.encarado or m.mira.visible or m.repertorio.en_marcha() != null
		var antes := _j.vida
		await _espera(70)
		var tiro := _j.vida < antes
		_comprueba("apuntando y %s: %s" % [que, "sigue y dispara" if tiro else "no dispara"], apuntaba and (sigue and tiro if que == "rasguno" else not sigue and not tiro))
		m.preso = false
		await _fuera([m])


## Su blanco desaparece mientras apunta (un senuelo que se deshace): tira a donde estaba y sigue con lo suyo
func _se_esfuma() -> void:
	var m := _pon("fusil", Vector3(0, 0, -8), false)
	var saco := Enemigo.new()
	saco.objetivo = _j
	juego.add_child(saco)
	saco.global_position = Vector3(5, 0, -8)
	await _espera(10)
	m.seleccion.elegido = saco
	m.repertorio.lanza(m.repertorio.fisico[0], m)
	await _espera(20)
	var apuntaba := m.encarado
	saco.free()
	var salio := false
	for k in 90:
		await _espera(1)
		salio = salio or not _balas().is_empty()
	_comprueba("si su blanco desaparece, tira a donde estaba y acaba", apuntaba and salio and not m.encarado and m.repertorio.en_marcha() == null)
	await _fuera([m])


## Ni las barreras ni las paredes dejan pasar la bala
func _tapado() -> void:
	await _come("panal")
	_j.repertorio.modo = Repertorio.Modo.FRUTA
	var domo: Tecnica = _j.repertorio.fruta.filter(func(t: Tecnica) -> bool: return t.id == "domo")[0]
	var m := _pon("fusil", Vector3(0, 0, -8), false)
	await _espera(10)
	_j.repertorio.lanza(domo, _j)
	await _espera(20)
	var antes := _j.vida
	_a_tiro(m)
	var salio := false
	for k in 100:
		await _espera(1)
		salio = salio or not _balas().is_empty()
	_comprueba("el domo para la bala", salio and _j.vida == antes and _balas().is_empty())
	domo.suelta(_j)
	await _espera(60)
	await _fuera([m])


func _de_cerca() -> void:
	var m := _pon("fusil", Vector3(0, 0, -1.2))
	var antes := _j.vida
	var k := 0
	while k < 400 and not m.usadas.has("culatazo"):
		k += 1
		await _espera(1)
	await _espera(25)
	var d := Vector2(m.global_position.x - _j.global_position.x, m.global_position.z - _j.global_position.z).length()
	_comprueba("si se le echan encima, culatazo a los %.1f s: %.0f de dano y lo aparta a %.1f m" % [k / 60.0, antes - _j.vida, d], m.usadas.has("culatazo") and antes - _j.vida >= TecnicaCulatazo.DANO and d > 1.5)
	await _fuera([m])


# ---------------------------------------------------------------- sable
func _espadachin() -> void:
	var m := _pon("sable", Vector3(0, 0, -11))
	var antes := _j.vida
	var llega := -1.0
	var salto := 0.0
	var desde := Vector3.ZERO
	for k in 60 * 40:
		await _espera(1)
		if llega < 0.0 and _j.vida < antes:
			llega = k / 60.0
		var c: Tecnica = m.repertorio.fisico[1]
		if c.activa and (c as TecnicaCarga)._s < 0.1:
			desde = m.global_position
		elif c.activa and desde != Vector3.ZERO:
			salto = maxf(salto, desde.distance_to(m.global_position))
	_comprueba("el del sable llega y da a los %.1f s; en 40 s, %.0f de dano con %s" % [llega, antes - _j.vida, m.usadas], llega > 0.0 and llega < 9.0 and antes - _j.vida > 60.0 and m.usadas.get("sable", 0) >= 5 and m.usadas.get("carga", 0) >= 2)
	_comprueba("la embestida lo acerca hasta %.1f m de golpe" % salto, salto > 1.0)
	await _fuera([m])


## Lo paran en cualquier momento de sus tajos o de la embestida: suelta el ataque y su estela no se queda colgada en el aire
func _a_medias() -> void:
	for i in 2:
		for que: String in ["muerto", "aturdido"]:
			var vistas := 0
			var cuelgan := []
			var siguen := 0
			for cuando in range(4, 150 if i == 0 else 60, 3):
				var m := _pon("sable", Vector3(0, 0, -2.5), false)
				await _espera(4)
				m.seleccion.elegido = _j
				var t: Tecnica = m.repertorio.fisico[i]
				for k in cuando:
					if k % 12 == 0 and k < 36:      # los tres tajos
						m.repertorio.lanza(t, m)
					await _espera(1)
				vistas += int(_estelas().any(func(e: Node3D) -> bool: return e.visible))
				if que == "muerto":
					m.recibe(500.0, Vector3.FORWARD)
				else:
					m.aturde(0.6)
				await _espera(2)
				siguen += int(t.activa)
				await _espera(40)
				if not _estelas().is_empty():
					cuelgan.append(cuando)
				for e: Node in _estelas():
					e.queue_free()
				juego.bots.erase(m)
				m.queue_free()
				_j.empuje = Vector3.ZERO
				_j.global_position = Vector3.ZERO
			_comprueba("%s en cada momento de %s (con %d estelas a la vista): la suelta siempre (%d) y no cuelga ninguna %s" % [que, ["sus tajos", "la embestida"][i], vistas, siguen, cuelgan], vistas > 4 and siguen == 0 and cuelgan.is_empty())
	await _espera(30)
	_j.vida = _j.vida_maxima


func _estelas() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n is TecnicaFilo.Estela and not n.is_queued_for_deletion())


func _caen() -> void:
	var m := _pon("sable", Vector3(0, 0, -6), false)
	m.humano = _j
	await _espera(10)
	m.recibe(20.0, Vector3.FORWARD)
	m.recibe(20.0, Vector3.FORWARD)
	var en_pie := m.en_pie()
	m.recibe(20.0, Vector3.FORWARD)
	var cae := not m.en_pie()
	await _espera(200)
	_comprueba("aguanta 40 de dano, cae con 60 y vuelve entero (%.0f) a los 3 s" % m.vida, en_pie and cae and m.en_pie() and m.vida == Marine.RASO and m.muertes == 1)
	await _fuera([m])


# ---------------------------------------------------------------- todos a la vez contra el jugador quieto
func _aprietan() -> void:
	for i in 3:
		var m := _pon(["sable", "fusil", "sable"][i], Vector3(-3.0 + 3.0 * i, 0, -8))
		m.humano = _j
	var antes := _j.vida
	var encima := 0
	for k in 60 * 60:
		await _espera(1)
		encima += juego.bots.filter(func(b: Bot) -> bool: return b.repertorio.en_marcha() != null).size()
		if k % 900 == 450:
			await _foto("aprietan_%d" % (k / 900))
	var por_segundo := (antes - _j.vida) / 60.0
	_comprueba("a un jugador quieto le quitan %.1f de vida por segundo (atacan %.1f a la vez)" % [por_segundo, encima / 3600.0], por_segundo > 3.0 and por_segundo < 14.0)
