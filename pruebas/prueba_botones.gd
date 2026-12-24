extends "res://pruebas/base_prueba.gd"
## Los botones de las 17 frutas en reposo, en marcha y recargando, para compararlos con otra version: foto a foto tienen que ser iguales.
## Y que se repinten solo cuando cambian

func _corre() -> void:
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	var b: Botonera = juego.botonera
	juego.get_viewport().disable_3d = true
	await _espera(20)
	await _foto("a_fisico")
	for id: String in _frutas():
		for k in 900:
			if juego.jugador.repertorio.en_marcha() == null:
				break
			await _espera(1)
		await _come(id)
		juego.jugador.repertorio.cambia(Repertorio.Modo.FRUTA)
		await _espera(12)
		await _foto(id + "_1_reposo")
		for i in 5:
			b._pulsa(i)
			await _espera(14)
			if i in [1, 4]:
				await _foto("%s_%d_en_marcha" % [id, i + 2])
			b._suelta(i)
			await _espera(26)
		await _foto(id + "_8_recarga")
	b._abierta = true
	await _espera(4)
	await _foto("z_lista")
	b.avisa("Un aviso cualquiera")
	await _espera(20)
	await _foto("z_aviso")
	_comprueba("fotos hechas", true)
