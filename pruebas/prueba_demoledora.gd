extends "res://pruebas/base_frutas2.gd"
## Bola de derribo: 20 a la ida, 10 a la vuelta; sale despedido. Rebota en lo que aguanta. Quien se aparta de su camino se libra.


func _corre() -> void:
	await _prepara("derribo", 5.0)
	for lejos: float in [2.0, 5.0, 8.0]:
		await _limpio(lejos)
		var z := a.global_position
		await _pulsa(1)
		var k := await _hasta(func() -> bool: return a.vida < 90.0, 90)
		var hizo := 90.0 - a.vida
		await _espera(40)
		_comprueba("a %.0f m le da a los %.2f s: %.0f, y lo manda a %.1f m" % [lejos, k / 60.0, hizo, z.distance_to(a.global_position)], k > 20 and k < 60 and is_equal_approx(hizo, 20.0) and z.distance_to(a.global_position) > 4.5)
		await _espera(160)
	# si no se mueve del sitio, tambien a la vuelta
	await _limpio(5.0)
	await _pulsa(1)
	for k in 150:
		a.global_position = Vector3(0, a.global_position.y, -5.0)
		a.empuje = Vector3.ZERO
		await _espera(1)
	_comprueba("si sigue ahi, a la vuelta la mitad: %.0f en total" % (90.0 - a.vida), is_equal_approx(a.vida, 60.0))
	await _espera(60)
	# de lado se libra
	await _limpio(5.0)
	await _pulsa(1)
	await _espera(8)
	a.global_position = Vector3(3.4, 0, -4.4)
	await _espera(150)
	_comprueba("quien se aparta se libra (%.0f)" % a.vida, is_equal_approx(a.vida, 90.0))
	# con cascote, mas
	DerriboCascote.de(j).suma(10, j.global_position, [Color.WHITE])
	await _limpio(5.0)
	await _pulsa(1)
	await _hasta(func() -> bool: return a.vida < 90.0, 90)
	_comprueba("con diez trozos, 30 (%.0f)" % (90.0 - a.vida), is_equal_approx(a.vida, 60.0))
	DerriboCascote.de(j).gasta()
	await _espera(160)
	# un domo la hace rebotar
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(1)
	var vuelve := await _hasta(func() -> bool:
		var b := _primero("DerriboBola") as DerriboBola
		return b != null and b.fase == DerriboBola.Fase.VUELTA, 90)
	await _espera(150)
	_comprueba("un domo la hace volver (a los %.2f s) y no le pasa nada (%.0f, %d)" % [vuelve / 60.0, a.vida, d.paradas], vuelve > 0 and vuelve < 50 and is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	await _nada_raro(1, 0)
	await _final(1, 12, 220)
