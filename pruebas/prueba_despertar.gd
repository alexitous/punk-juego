extends "res://pruebas/base_prueba.gd"
## Despertar: flota 1,2 m, recibe el 40 %, punos de 20 bajo cada rival a menos de 12 m, recargas al triple y, a los 9 s, 62 en 6 m.
## Y sobre todo que se quite siempre: al acabar, si cae, si cambia de fruta, si lo encierran.


func _pulsa_corto(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _sano(j: Jugador) -> bool:
	var camara := j is Bot or _cuantas("IdoloCaida") > 0 or (j.camara.aleja == 0.0 and j.camara.lado == 0.0)
	return is_equal_approx(j.encaja, 1.0) and is_equal_approx(j.aplomo, 1.0) and j._aire_meta == 0.0 and camara


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("idolo")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaDespertar = j.repertorio.actuales()[4]
	juego.camara.guinada = 0.0
	j.rumbo = PI
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(-3.4, 0, -6.0), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + Vector3(3.6, 0, -7.0), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0.0, 0, -13.5), false)
	await _espera(20)
	await _pulsa_corto(4)
	await _espera(16)
	await _foto("1_despierta")
	_comprueba("recibe el 40 %% desde el primer momento (%.1f)" % j.encaja, is_equal_approx(j.encaja, 0.4) and t.puesto())
	await _espera(30)
	await _foto("2_despierto")
	_comprueba("flota a %.2f m y ya puede hacer otra cosa" % j.global_position.y, absf(j.global_position.y - 1.2) < 0.08 and j.repertorio.en_marcha() == null)
	# punos del suelo
	var alto := 0.0
	var fotos := 0
	for k in 70:
		await _espera(1)
		alto = maxf(alto, a.global_position.y)
		if fotos == 0 and not t.despierto._punos.is_empty() and t.despierto._punos[0][2] > 0.2:
			fotos = 1
			await _foto("3_el_suelo_se_enciende")
		if fotos == 1 and a.vida < 80.0:
			fotos = 2
			await _espera(4)
			await _foto("3_punos")
	_comprueba("un puno bajo cada rival: 20 y lo levanta (%.0f y %.0f, sube %.1f m)" % [a.vida, b.vida, alto], is_equal_approx(a.vida, 60.0) and is_equal_approx(b.vida, 60.0) and alto > 0.7)
	_comprueba("al que esta a mas de 12 m, no (%.0f)" % c.vida, is_equal_approx(c.vida, 80.0))
	# las demas recargan al triple; la suya no
	var palma: Tecnica = j.repertorio.actuales()[1]
	palma.recarga = 8.0
	var suya := t.recarga
	await _espera(60)
	_comprueba("en un segundo la Palma recupera %.1f s y Despertar %.1f" % [8.0 - palma.recarga, suya - t.recarga], absf(8.0 - palma.recarga - 3.0) < 0.15 and absf(suya - t.recarga - 1.0) < 0.1)
	var v0 := j.vida
	var p0 := j.global_position
	j.recibe(20.0, Vector3.BACK, 6.0)
	await _espera(12)
	_comprueba("de 20 pierde 8 y apenas lo mueven (%.1f, %.2f m)" % [v0 - j.vida, p0.distance_to(j.global_position)], is_equal_approx(v0 - j.vida, 8.0) and p0.distance_to(j.global_position) < 0.35)
	# puede andar y usar las demas en el aire
	a.vida = 80.0
	a.global_position = j.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -2.8)
	a.empuje = Vector3.ZERO
	await _pulsa_corto(0)
	await _espera(14)
	await _foto("4_con_manotazo")
	_comprueba("despierto puede dar manotazos (%.0f)" % a.vida, a.vida < 80.0 and t.puesto())
	await _espera(50)
	_comprueba("y la camara sigue retirada", juego.camara.aleja >= 3.0 and absf(j.global_position.y - 1.2) < 0.1)
	# el final: a los nueve segundos cae la mascara
	a.global_position = j.global_position * Vector3(1, 0, 1) + Vector3(-1.0, 0, -5.0)
	b.global_position = j.global_position * Vector3(1, 0, 1) + Vector3(2.5, 0, -7.0)
	var cayo := false
	var vidas := [0.0, 0.0]
	for k in 400:
		await _espera(1)
		if _cuantas("IdoloCaida") > 0 and not cayo:
			cayo = true
			_comprueba("se acaba a los nueve segundos (le quedaban %.2f) y el personaje vuelve a ser el de siempre" % t.despierto.queda, t.despierto.queda <= 0.0 and _sano(j))
			for e: Enemigo in [a, b]:
				e.vida = 80.0
				e.empuje = Vector3.ZERO
			a.global_position = Vector3(a.global_position.x, 0, a.global_position.z)
			await _espera(12)
			await _foto("5_mascara_salta")
			await _espera(14)
			await _foto("5_mascara_crece")
			await _espera(14)
			await _foto("5_mascara_cae")
			for q in 30:
				await _espera(1)
				if a.vida < 80.0:
					break
			vidas = [a.vida, b.vida]
			await _espera(2)
			await _foto("6_golpe_final")
			await _espera(24)
			await _foto("6_tumbada")
			await _espera(56)
			await _foto("6_se_deshace")
			break
	_comprueba("cae la mascara: 62 en 6 m (%.0f y %.0f)" % vidas, cayo and is_equal_approx(vidas[0], 18.0) and is_equal_approx(vidas[1], 18.0))
	await _espera(170)
	_comprueba("no queda nada y pisa el suelo (%.2f)" % j.global_position.y, _cuantas("IdoloDespierto") == 0 and _cuantas("IdoloCaida") == 0 and _cuantas("IdoloMascara") == 0 and _cuantas("IdoloCascotes") == 0 and _cuantas("IdoloHuella") == 0 and j.global_position.y < 0.02 and _sano(j))
	_comprueba("recarga de 30 s contada desde que se lanza (%.1f)" % t.recarga, t.recarga > 5.0 and t.recarga < 21.0)
	await _pulsa_corto(4)
	await _espera(3)
	_comprueba("en recarga no sale", not t.puesto())
	# se acaba en mitad de un manotazo: la camara tiene que volver igual
	for e: Enemigo in [a, b, c]:
		e.global_position = Vector3(0, 0, 60)
	t.recarga = 0.0
	await _pulsa_corto(4)
	await _espera(60)
	t.despierto.queda = 0.12
	await _pulsa_corto(0)
	await _espera(4)
	var dando := j.repertorio.en_marcha() != null
	await _espera(200)
	_comprueba("si se acaba en mitad de un manotazo, la camara vuelve igual (%.1f y %.1f)" % [j.camara.aleja, j.camara.lado], dando and not t.puesto() and _sano(j) and _cuantas("IdoloCamara") == 0)
	# una barrera protege de los punos
	for e: Enemigo in [b, c]:
		e.global_position = Vector3(0, 0, 60)
	a.vida = 80.0
	a.empuje = Vector3.ZERO
	a.global_position = j.global_position + Vector3(0, 0, -6.0)
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	t.recarga = 0.0
	await _pulsa_corto(4)
	await _espera(110)
	_comprueba("una barrera para los punos (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	# lo encierran a medias: baja, y al salir vuelve a subir
	j.preso = true
	await _espera(40)
	var bajo := j.global_position.y
	j.preso = false
	await _espera(60)
	_comprueba("encerrado baja (%.2f m) y al salir vuelve a subir (%.2f m)" % [bajo, j.global_position.y], bajo < 0.1 and j.global_position.y > 1.0)
	# cambia de fruta a medias
	_comprueba("cambia de fruta despierto", t.puesto() and j.come("panal"))
	_comprueba("y en ese instante deja de serlo", _sano(j))
	await _espera(70)
	_comprueba("cae al suelo, sin mascara, sin manos y sin golpe final", j.global_position.y < 0.02 and _cuantas("IdoloDespierto") == 0 and _cuantas("IdoloCaida") == 0 and _cuantas("IdoloMascara") == 0)
	# cambia mientras se transforma no se puede; nada mas acabar, si
	await _come("idolo")
	t = j.repertorio.actuales()[4]
	await _pulsa_corto(4)
	for k in 90:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	_comprueba("y nada mas transformarse, tambien", j.come("panal") and _sano(j))
	t = null
	await _espera(60)
	_comprueba("sin restos", _cuantas("IdoloDespierto") == 0 and _cuantas("IdoloMascara") == 0 and j.global_position.y < 0.02)
	# un bot que cae transformado, y vuelve
	var bot: Bot = juego._bot("idolo", Vector3(3, 0, -5))
	bot.pelea = false
	await _espera(40)
	bot.repertorio.lanza(bot.repertorio.fruta[4], bot)
	await _espera(70)
	var despierto := bot.encaja < 0.5 and bot.global_position.y > 1.0
	bot.recibe(1000.0, Vector3.BACK, 3.0)
	await _espera(3)
	_comprueba("si cae, deja de serlo en el acto", despierto and not bot.en_pie() and _sano(bot))
	await _espera(60)
	_comprueba("y no hay golpe final ni restos (a %.2f m)" % bot.global_position.y, _cuantas("IdoloCaida") == 0 and _cuantas("IdoloDespierto") == 0 and _cuantas("IdoloMascara") == 0 and bot.global_position.y < 0.05)
	await _espera(140)
	_comprueba("vuelve como si nada", bot.en_pie() and _sano(bot))
