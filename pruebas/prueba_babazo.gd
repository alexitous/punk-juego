extends "res://pruebas/base_frutas2.gd"
## Babazo: 2 de dano, frena y deja charco. Y lo que hace unica a la fruta: fuera de su baba es la mas lenta; encima, la que mas corre.


func _corre() -> void:
	await _prepara("caracol", 5.0)
	await _limpio(5.0)
	await _pulsa(0)
	var k := await _hasta(func() -> bool: return a.vida < 90.0, 90)
	await _espera(3)
	_comprueba("le da a los %.2f s: %.0f, lo frena (%.2f) y se le queda pegado (%d)" % [k / 60.0, 90.0 - a.vida, a.freno(), _cuantas("CaracolPlasta")], k > 10 and k < 60 and is_equal_approx(a.vida, 88.0) and a.freno() <= 0.6 and _cuantas("CaracolPlasta") == 1)
	var baba := CaracolBaba.hay(j)
	_comprueba("y deja charco a sus pies", baba != null and baba.cuantos() == 1 and baba.pisa(Vector3(a.global_position.x, 0, a.global_position.z)))
	await _espera(120)
	_comprueba("se le cae la plasta, y encima del charco sigue frenado (%.2f)" % a.freno(), _cuantas("CaracolPlasta") == 0 and is_equal_approx(a.freno(), CaracolBaba.FRENO))
	await _espera(720)
	_comprueba("a los doce segundos se ha secado", CaracolBaba.hay(j) == null)
	# sin nadie, cae a cuatro metros y medio
	await _limpio(60.0)
	juego.seleccion.elegido = null
	await _pulsa(0)
	await _espera(70)
	baba = CaracolBaba.hay(j)
	_comprueba("sin nadie, cae delante", baba != null and baba.cuantos() == 1 and baba.pisa(Vector3(0, 0, -4.4), 0.6))
	await _espera(860)
	# lo que anda: con otra fruta, con esta y sobre la baba
	j.come("panal")
	var normal := await _anda()
	await _come("caracol")
	var lento := await _anda()
	for i in 26:
		CaracolBaba.suya(j).vierte(Vector3(0, 0, -0.8 * i), 1.1, 9.0)
	var corre := await _anda()
	_comprueba("anda %.1f m por segundo; con el caracol, %.1f; sobre la baba, %.1f" % [normal, lento, corre], normal > 2.0 and lento < normal * 0.62 and lento > normal * 0.45 and corre > normal * 1.2 and corre < normal * 1.45)
	await _espera(700)
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(0)
	await _espera(80)
	_comprueba("un domo lo para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	await _nada_raro(0, 1)
	await _final(0, 6, 960)
	j.come("panal")
	await _espera(3)
	var vuelve := await _anda()
	_comprueba("con otra fruta vuelve a andar como todos (%.1f)" % vuelve, normal > 2.0 and absf(vuelve - normal) < 0.4)


## Metros por segundo a fondo, ya lanzado
func _anda() -> float:
	await _limpio(60.0)
	juego.seleccion.elegido = null
	_joystick(Vector2(0, -1))
	await _espera(40)
	var z := j.global_position
	await _espera(60)
	_joystick(Vector2.ZERO)
	return z.distance_to(j.global_position)
