extends "res://pruebas/base_frutas2.gd"
## Fachada: sale detras del rival y se le cae encima. 30, y hasta 45 con el cascote, que se gasta. Quien se quita a tiempo se libra.


func _corre() -> void:
	await _prepara("derribo", 5.0)
	await _limpio(5.0)
	juego.botonera._pulsa(4)
	await _espera(24)
	_comprueba("mientras apunta hay un aro", _cuantas("Apunte") == 1)
	juego.botonera._suelta(4)
	await _espera(20)
	var f := _primero("DerriboFachada") as DerriboFachada
	var detras := (f.global_position - a.global_position).dot(f.hacia) if f != null else -1.0
	_comprueba("sale %.1f m detras de el" % detras, f != null and detras > 1.8 and detras < 3.2)
	var k := await _hasta(func() -> bool: return a.vida < 90.0, 90)
	_comprueba("le cae encima a los %.2f s: %.0f" % [(k + 20) / 60.0, 90.0 - a.vida], k > 25 and k < 50 and is_equal_approx(a.vida, 60.0))
	_comprueba("a quien la llama no le hace nada", j.vida == j.vida_maxima)
	await _espera(130)
	_comprueba("los restos se hunden (%d)" % _cuantas("DerriboFachada"), _cuantas("DerriboFachada") == 0)
	# con cascote
	DerriboCascote.de(j).suma(10, j.global_position, [Color.WHITE])
	await _limpio(5.0)
	await _pulsa(4, 20)
	await _espera(3)
	var quedan := DerriboCascote.lleva(j)
	await _espera(90)
	_comprueba("con diez trozos, %.0f, y los gasta (%d)" % [90.0 - a.vida, quedan], is_equal_approx(a.vida, 45.0) and quedan == 0)
	await _espera(100)
	# apartarse a un lado
	await _limpio(5.0)
	await _pulsa(4, 20)
	await _espera(10)
	a.global_position += Vector3(3.6, 0, 0)
	await _espera(100)
	_comprueba("de lado se libra (%.0f)" % a.vida, is_equal_approx(a.vida, 90.0))
	await _espera(100)
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(4, 20)
	await _espera(100)
	_comprueba("un domo la para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(100)
	await _nada_raro(4, 0)
	await _final(4, 14, 260)
