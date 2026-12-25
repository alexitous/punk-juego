extends "res://pruebas/base_frutas2.gd"
## Reptar: nueve metros por segundo, por donde diga el joystick, dejando baba. No hiere.


func _corre() -> void:
	await _prepara("caracol", 4.0)
	await _limpio(4.0)
	_pon(a, Vector3(1.0, 0, -8.0))
	juego.botonera._pulsa(1)
	var k := 0
	var tumbado := 0.0
	var frenado := 1.0
	while _t(1).activa or k < 3:
		k += 1
		if k > 240:
			break
		tumbado = maxf(tumbado, j.vuelco)
		if CaracolBaba.hay(j) != null and CaracolBaba.hay(j).pisa(a.global_position, 0.4):
			a.global_position = Vector3(0.2, 0, -8.0)
		frenado = minf(frenado, a.freno())
		await _espera(1)
	juego.botonera._suelta(1)
	var lejos := Comun.llano(j.global_position).length()
	_comprueba("dura %.1f s y hace %.0f m, echado (%.1f)" % [k / 60.0, lejos, tumbado], k > 142 and k < 158 and lejos > 18.0 and lejos < 24.0 and tumbado > 1.1)
	_comprueba("deja una calle de baba (%d) que frena al que la pisa (%.2f) y no hiere (%.0f)" % [CaracolBaba.hay(j).cuantos(), frenado, a.vida], CaracolBaba.hay(j).cuantos() > 25 and frenado <= 0.5 and is_equal_approx(a.vida, 90.0))
	_comprueba("se levanta derecho: %s" % _puesto(), _puesto() == "")
	await _espera(620)
	# gira con el joystick
	await _limpio(60.0)
	juego.seleccion.elegido = null
	juego.botonera._pulsa(1)
	_joystick(Vector2(1, 0))
	await _espera(70)
	_joystick(Vector2.ZERO)
	juego.botonera._suelta(1)
	await _espera(3)
	_comprueba("va hacia donde se le dice (%s)" % j.global_position.round(), j.global_position.x > 5.0 and not _t(1).activa)
	await _espera(620)
	await _nada_raro(1, 0)
	await _final(1, 30, 700)
	_comprueba("ni la concha ni los cuernos se le quedan puestos", _cuantas("ComunPegada") == 0)
