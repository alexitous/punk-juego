extends "res://pruebas/base_hilvan.gd"
## Solo capturas de las cinco habilidades, desde la camara del jugador, para mirar el aspecto de una vez. SOLO=puntada,tijera limita cuales.


func _toca_hacer(que: String) -> bool:
	var solo := OS.get_environment("SOLO")
	return solo == "" or que in solo.split(",")


func _tira_fotos(nombre: String, cuando: Array) -> void:
	var antes := 0
	for k: int in cuando:
		await _espera(k - antes)
		antes = k
		await _foto("%s_%02d" % [nombre, k])


func _corre() -> void:
	await _prepara()
	var vertical: bool = b.size.x < b.size.y
	var e := _rival(Vector3(0.0, 0, 60))
	var o := _rival(Vector3(0.0, 0, 70))
	if _toca_hacer("puntada"):
		await _coloca(0.50, 0.16)
		_pon(e, Vector3(0.0, 0, -2.3))
		await _boton(0, 2)
		await _tira_fotos("puntada_a", [4, 9, 10, 13])
		await _boton(0, 2)
		await _tira_fotos("puntada_b", [6, 11, 14])
		await _boton(0, 2)
		await _tira_fotos("puntada_c", [12, 18, 21, 27])
		await _espera(120)
	if _toca_hacer("enhebra"):
		await _coloca(0.12, 0.24)
		_pon(e, Vector3(0.9, 0, -6.0))
		_pon(o, Vector3(0, 0, 70))
		await _boton(1, 2)
		await _tira_fotos("enhebra_a", [4, 11, 17, 21, 34])
		# anda hacia fuera hasta que el hilo tira de el
		var c := HilvanCostura.de(e)
		for k in 100:
			if c == null or c._ultimo < 0.03:
				break
			e.empuje = Vector3(0.75, 0, -0.35) * 5.0
			await _espera(1)
		await _tira_fotos("enhebra_tira", [0, 3, 9])
		await _hasta(func() -> bool: return HilvanCostura.de(e) == null, 240)
		await _tira_fotos("enhebra_fin", [8, 20])
		await _espera(80)
		await _coloca(0.30, 0.26)
		_pon(e, Vector3(-0.4, 0, -5.5))
		_pon(o, Vector3(3.6, 0, -7.0))
		await _boton(1, 2)
		await _hasta(func() -> bool: return HilvanCostura.de(o) != null, 90)
		await _tira_fotos("enhebra_dos", [3, 14, 32])
		c = HilvanCostura.de(e)
		for k in 60:
			if c == null or c._ultimo < 0.03:
				break
			o.empuje = HilvanPiezas.llano(o.global_position - e.global_position) * 5.0
			await _espera(1)
		await _tira_fotos("enhebra_dos_tira", [1, 6])
		await _hasta(func() -> bool: return HilvanCostura.de(e) == null, 240)
		await _espera(100)
	_pon(o, Vector3(0, 0, 70))
	if _toca_hacer("remiendo"):
		_pon(e, Vector3(1.2, 0, -5.0))
		await _coloca(0.45, 0.12)
		await _boton(2, 2)
		await _tira_fotos("remiendo", [8, 18, 40])
		j.recibe(9.0, Vector3(0, 0, 1), 3.0)
		await _tira_fotos("remiendo_salta", [3, 9, 18])
		_tec(2).parches.deshace()
		await _espera(120)
	if _toca_hacer("acerico"):
		await _coloca(0.15, 0.24)
		_pon(e, Vector3(0.8, 0, -6.0))
		_pon(o, Vector3(-2.4, 0, -8.0))
		_toca(1, b.centro(3), true)
		await _espera(24)
		await _foto("acerico_apunta")
		_toca(1, b.centro(3), false)
		await _tira_fotos("acerico", [14, 24, 30, 36, 50, 54, 60, 78])
		await _espera(120)
	_pon(o, Vector3(0, 0, 70))
	if _toca_hacer("tijera"):
		await _coloca(0.12, 0.20)
		_pon(e, Vector3(0.5, 0, -5.5))
		await _boton(4, 2)
		await _tira_fotos("tijera", [8, 14, 22, 32, 35, 36, 39, 48, 66, 90])
		await _espera(120)
		await _coloca(0.12, 0.20)
		_pon(e, Vector3(0.5, 0, -5.5))
		await _boton(1, 2)
		await _hasta(func() -> bool: return HilvanCostura.de(e) != null and j.repertorio.en_marcha() == null, 60)
		await _boton(4, 2)
		await _tira_fotos("tijera_cosido", [22, 36, 40])
	_comprueba("fotos hechas%s" % (" en vertical" if vertical else ""), true)
