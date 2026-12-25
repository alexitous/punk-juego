extends "res://pruebas/base_frutas2.gd"
## Martillo: mientras se mantiene, un golpe cada tres decimas en 2,6 m, frena a quien pilla y saca un trozo cada dos.


func _corre() -> void:
	await _prepara("derribo", 1.9)
	await _limpio(1.9)
	var golpes := []
	var v := a.vida
	juego.botonera._pulsa(2)
	var freno := 1.0
	var k := 0
	while _t(2).activa or k < 5:
		k += 1
		if k > 260:
			break
		await _espera(1)
		freno = minf(freno, a.freno())
		if a.vida < v:
			golpes.append(v - a.vida)
			v = a.vida
	juego.botonera._suelta(2)
	_comprueba("dura %.1f s y son %d golpes: %s" % [k / 60.0, golpes.size(), golpes], k > 138 and k < 152 and golpes.size() in [7, 8] and golpes[0] == 4.0 and golpes.max() <= 5.0)
	_comprueba("lo frena (%.2f) y saca trozos (%d)" % [freno, DerriboCascote.lleva(j)], freno < 0.6 and DerriboCascote.lleva(j) in [3, 4])
	DerriboCascote.de(j).gasta()
	await _espera(80)
	# de lejos, nada; y soltar lo para
	await _limpio(4.2)
	await _pulsa(2, 60)
	await _espera(4)
	_comprueba("a cuatro metros no llega (%.0f), y al soltarlo se para" % a.vida, is_equal_approx(a.vida, 90.0) and not _t(2).activa and _t(2).recarga > 5.0)
	# anda despacio
	DerriboCascote.de(j).gasta()
	await _limpio(30.0)
	juego.seleccion.elegido = null
	var z := j.global_position
	juego.botonera._pulsa(2)
	_joystick(Vector2(0, -1))
	await _espera(60)
	_joystick(Vector2.ZERO)
	var anda := z.distance_to(j.global_position)
	juego.botonera._suelta(2)
	_comprueba("anda despacio con el (%.1f m en un segundo)" % anda, anda > 0.4 and anda < 2.4)
	await _espera(40)
	# un domo
	DerriboCascote.de(j).gasta()
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	j.global_position = Vector3(0, 0, -6.0 + 3.4)
	await _pulsa(2, 60)
	await _espera(20)
	_comprueba("un domo lo para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0))
	d.deshace()
	await _espera(60)
	await _nada_raro(2, 0)
	await _final(2, 40, 200)
	await _pulsa(2, 40)
	await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 60)
	_comprueba("lleva cascote (%d)" % DerriboCascote.lleva(j), DerriboCascote.lleva(j) >= 1)
	j.come("panal")
	await _espera(5)
	_comprueba("y el cascote se cae al cambiar de fruta, aunque no se haya usado el cazo", _cuantas("DerriboCascote") == 0)
