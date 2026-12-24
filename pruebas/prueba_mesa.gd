extends "res://pruebas/base_prueba.gd"
## Con muchas frutas no se preparan todas: solo las de la partida. Las demas se preparan cuando el jugador las elige.


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	b.prepara = juego._se_puede_comer   # en las pruebas no la pone el juego
	await _espera(10)
	juego._salen_los_bots()
	for k in 900:
		if not juego.bots.is_empty():
			break
		await _espera(1)
	var rivales: Array = juego.bots.filter(func(q: Bot) -> bool: return not q is Marine)
	_comprueba("salen %d rivales y %d marines con %d frutas preparadas: %s" % [rivales.size(), juego.bots.size() - rivales.size(), juego._tibias.size(), juego._tibias.keys()], rivales.size() == juego.RIVALES and juego.bots.size() == juego.RIVALES + int(Islas.ficha(Islas.PRIMERA)["marines"]) and juego._tibias.size() == juego.MESA)
	var rival: Bot = rivales[0] if rivales else juego._bot()
	var fuera := 0
	for k in 300:
		rival._vuelve()
		if rival.repertorio.id_fruta not in juego._tibias:
			fuera += 1
	_comprueba("300 vueltas de un rival con fruta, todas con frutas de la partida (%d fuera)" % fuera, fuera == 0)
	for q: Bot in juego.bots:
		q.global_position = Vector3(0, 0, 60)
	var sin: Array = Frutas.TODAS.filter(func(f: String) -> bool: return f not in juego._tibias)
	var con: String = juego._tibias.keys().filter(func(f: String) -> bool: return f != j.repertorio.id_fruta)[0]
	b._come(con)
	_comprueba("una preparada se come al momento (%s)" % con, j.repertorio.id_fruta == con)
	b._come(sin[0])
	_comprueba("una sin preparar avisa y deja jugar con la de antes", j.repertorio.id_fruta == con and b._aviso.begins_with("Preparando"))
	var tarda := 0
	while j.repertorio.id_fruta != sin[0] and tarda < 200:
		tarda += 1
		await _espera(1)
	_comprueba("y se la come en %d cuadros (%s)" % [tarda, sin[0]], j.repertorio.id_fruta == sin[0] and tarda < 40)
	b._come(sin[1])
	await _espera(3)
	b._come(sin[2])
	for k in 200:
		if j.repertorio.id_fruta == sin[2]:
			break
		await _espera(1)
	await _espera(60)
	_comprueba("si cambia de idea a medias, gana la ultima (%s)" % j.repertorio.id_fruta, j.repertorio.id_fruta == sin[2])
	await _come("panal")
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	b._pulsa(0)
	await _espera(5)
	b._come(sin[3])
	await _espera(60)
	var espera := j.repertorio.id_fruta == "panal" and j.repertorio.en_marcha() != null
	b._suelta(0)
	await _espera(60)
	_comprueba("en medio de una habilidad espera a que acabe (%s)" % j.repertorio.id_fruta, espera and j.repertorio.id_fruta == sin[3])
	# si algo se lleva el hueco a medio preparar, hay que descontarlo igual: quien espera a que no quede ninguno no acabaria nunca
	await juego._preparado()
	var hueco: Node = juego._caja_tibia().get_parent().get_parent()
	await _espera(2)
	hueco.free()
	await _espera(10)
	_comprueba("si se borra el hueco a medio preparar, el juego no se queda esperando (%d)" % juego._huecos, juego._huecos == 0)
