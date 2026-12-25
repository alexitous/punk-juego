extends "res://pruebas/base_frutas2.gd"
## Ensaladera: cae boca abajo, encierra a quien pilla y al segundo suena el gong. Quien se aparta de la marca se libra.


func _corre() -> void:
	await _prepara("macedonia", 5.0)
	await _limpio(5.0)
	_toca(1, juego.botonera.centro(4), true)
	await _espera(30)
	_comprueba("mientras apunta hay un aro sobre el rival", _cuantas("Apunte") == 1 and _t(4).activa)
	_toca(1, juego.botonera.centro(4), false)
	var k := await _hasta(func() -> bool: return a.vida < 90.0, 120)
	_comprueba("cae a los %.2f s: 6 (%.0f), y lo deja dentro" % [k / 60.0, 90.0 - a.vida], k > 25 and k < 50 and is_equal_approx(a.vida, 84.0) and a.preso)
	await _espera(20)
	var dentro := a.preso and a._hace == Enemigo.Hace.PRESO
	k = await _hasta(func() -> bool: return a.vida < 84.0, 120)
	var sale := await _hasta(func() -> bool: return not a.preso, 40)
	_comprueba("dentro se agacha, y a los %.2f s suena el gong: 8 mas (%.0f); sale %d pasos despues, aturdido" % [(k + 20) / 60.0, 90.0 - a.vida, sale], dentro and is_equal_approx(a.vida, 76.0) and sale > 4 and sale < 20 and a._hace == Enemigo.Hace.AGUANTA)
	await _espera(200)
	_comprueba("recupera su talla (%.2f) y anda" % a._modelo.scale.y, a._modelo.scale.is_equal_approx(Vector3.ONE) and is_inf(a.techo))
	# apartarse a tiempo
	await _limpio(5.0)
	await _pulsa(4, 20)
	await _espera(6)
	a.global_position += Vector3(3.0, 0, 0)
	await _espera(120)
	_comprueba("si se aparta se libra (%.0f)" % a.vida, is_equal_approx(a.vida, 90.0) and not a.preso)
	# al borde le da pero no lo encierra
	await _limpio(5.0)
	await _pulsa(4, 20)
	await _espera(6)
	a.global_position += Vector3(1.45, 0, 0)
	await _espera(120)
	_comprueba("al borde, 6 y fuera (%.0f)" % (90.0 - a.vida), is_equal_approx(a.vida, 84.0) and not a.preso)
	# muere dentro: no se queda preso
	await _limpio(5.0, 5.0)
	await _pulsa(4, 20)
	await _espera(140)
	_comprueba("si cae con el golpe no se queda preso", not a.preso)
	a.vida = 90.0
	await _espera(200)
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(4, 20)
	await _espera(150)
	_comprueba("un domo la para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	await _nada_raro(4, 0)
	await _final(4, 12)
