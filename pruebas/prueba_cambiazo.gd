extends "res://pruebas/azar_comun.gd"
## Cambiazo: los dos cambian de sitio, el rival acaba de espaldas y sin poder hacer nada, y la camara termina mirandolo.


func _corre() -> void:
	await _prepara()
	var t := _t(3) as TecnicaCambiazo
	_comprueba("el cambiazo esta abierto", t.lista and t.id == "cambiazo")
	# sin nadie a tiro
	await _pulsa(3)
	_comprueba("sin rival avisa y no gasta la recarga", t.recarga == 0.0 and j.repertorio.en_marcha() == null and _restos().is_empty() and juego.marcador._textos.any(func(x: Dictionary) -> bool: return x["que"] == "SIN OBJETIVO"))
	# a uno que viene andando
	var e := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(1.0, 0.0, -8.0))
	await _al_centro(0.22, 3.6)
	await _espera(20)
	var el := j.global_position
	_toca(1, b.centro(3), true)
	await _espera(2)
	_toca(1, b.centro(3), false)
	_comprueba("empieza sin moverlos", j.repertorio.en_marcha() == t and j.global_position.distance_to(el) < 0.2)
	_toca(2, b.centro(0), true)
	await _espera(1)
	_toca(2, b.centro(0), false)
	_comprueba("no se lanza otra a la vez", _uno(AzarDado) == null)
	# segun va el reloj de la habilidad: con capturas se pierden cuadros
	var fotos := [[0.12, "01_se_levantan"], [0.22, "02_tapados"], [0.36, "03_dan_la_vuelta"], [0.46, "04_de_lado"], [0.56, "05_ya_cambiados"], [0.70, "06_descubiertos"]]
	var rival := e.global_position
	var visto := false
	while j.repertorio.en_marcha() == t:
		if not t._cambio:
			rival = e.global_position
			el = j.global_position
		elif not visto:
			visto = true
			_comprueba("cambian de sitio (el a %.2f m de donde estaba el rival; el rival a %.2f m de donde estaba el)" % [j.global_position.distance_to(rival), e.global_position.distance_to(el)], j.global_position.distance_to(rival) < 0.25 and e.global_position.distance_to(el) < 0.25)
			_comprueba("intocable mientras tanto", j.intocable)
			var vida := j.vida
			j.recibe(20.0, Vector3.BACK)
			_comprueba("y no le quitan vida", j.vida >= vida)
		if not fotos.is_empty() and t._t >= fotos[0][0]:
			await _foto(fotos.pop_front()[1])
		await _espera(1)
	_comprueba("ha cambiado", visto)
	var hacia := j.global_position - e.global_position
	hacia.y = 0.0
	var de_cara := e.global_basis.z.dot(hacia.normalized())
	var sitio := e.global_position
	_comprueba("el rival queda de espaldas (%.2f)" % de_cara, de_cara < -0.95)
	await _espera(6)
	await _foto("07_de_espaldas")
	_comprueba("y quieto (%.2f m)" % e.global_position.distance_to(sitio), e.global_position.distance_to(sitio) < 0.1 and e._hace == Enemigo.Hace.AGUANTA)
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	var d := e.global_position - j.global_position
	_comprueba("la camara acaba mirando al rival (%.2f) y el tambien (%.2f)" % [frente.dot(d.normalized()), j.global_basis.z.dot(d.normalized())], frente.dot(d.normalized()) > 0.95 and j.global_basis.z.dot(d.normalized()) > 0.9)
	_comprueba("ya puede atacarlo", j.repertorio.en_marcha() == null and not j.intocable)
	await _espera(45)
	_comprueba("medio segundo despues el rival vuelve a lo suyo", e._hace != Enemigo.Hace.AGUANTA)
	_comprueba("recarga de nueve segundos", t.recarga > 6.5 and t.recarga < 9.0)
	await _espera(40)
	_comprueba("no queda nada", _restos().is_empty() and _libre())
	# sirve para salir de un golpe: el dado del rival le da a el mismo... y para moverse de verdad despues
	e.despierto = false
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -10.0))
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(75)
	var joy := Vector2(210.0, b.size.y - 200.0)
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 4)
	await _espera(50)
	_toca(0, joy, false)
	_comprueba("despues, hacia delante es hacia el rival (%.1f m)" % (j.global_position.z - p0.z), j.global_position.z - p0.z > 1.5)
	await _espera(40)
	# un domo ajeno: no sale y nadie se mueve
	await _al_centro()
	_pon(e, Vector3(0.0, 0.0, -6.0))
	var domo := _domo_de(e)
	await _espera(40)
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(60)
	_comprueba("bajo un domo no sale (%.2f m)" % e.global_position.distance_to(Vector3(0.0, 0.0, -6.0)), e.global_position.distance_to(Vector3(0.0, 0.0, -6.0)) < 0.1 and j.global_position.length() < 0.3 and domo.paradas >= 1 and not j.intocable)
	domo.queue_free()
	await _espera(60)
	# preso o intocable tampoco
	t.recarga = 0.0
	e.preso = true
	await _pulsa(3)
	await _espera(60)
	_comprueba("a un preso no se lo lleva", e.global_position.distance_to(Vector3(0.0, 0.0, -6.0)) < 0.1 and j.global_position.length() < 0.3)
	e.preso = false
	await _espera(100)
	# el rival desaparece antes del cambio
	_pon(e, Vector3(0.0, 0.0, -6.0))
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(4)
	_quita(e)
	await _espera(90)
	_comprueba("si el rival desaparece no pasa nada", _restos().is_empty() and _libre() and j.global_position.length() < 0.3)
	# y despues del cambio
	e = _planton(Vector3(0.0, 0.0, -6.0))
	await _espera(5)
	t.recarga = 0.0
	await _pulsa(3)
	await _espera(18)
	_quita(e)
	await _espera(100)
	_comprueba("ni despues", _restos().is_empty() and _libre())
	# pierde el foco a medias y cambia de fruta nada mas acabar
	e = _planton(j.global_position + Vector3(0.0, 0.0, 6.0))
	await _espera(5)
	t.recarga = 0.0
	_toca(1, b.centro(3), true)
	await _espera(12)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_toca(1, b.centro(3), false)
	for q in 90:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	_comprueba("se cambia de fruta nada mas acabar", j.come("geoda"))
	await _espera(90)
	_comprueba("y no queda nada puesto", _restos().is_empty() and _libre())
