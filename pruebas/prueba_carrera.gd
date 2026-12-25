extends "res://pruebas/base_frutas2.gd"
## Carrera: tres caracoles, cada uno a su paso; el que llega se le sube a la cabeza y pesa. No gana siempre el mismo.


func _corre() -> void:
	await _prepara("caracol", 4.0)
	await _limpio(4.0)
	await _pulsa(3)
	await _espera(14)
	var l := juego.find_children("*", "CaracolCorredor", true, false)
	var pasos := l.map(func(c: CaracolCorredor) -> float: return c.paso)
	_comprueba("salen tres, cada uno a su paso: %s" % [pasos], l.size() == 3 and pasos.min() == CaracolCorredor.PASOS[0] and pasos.max() == CaracolCorredor.PASOS[2])
	var golpes := []
	var v := a.vida
	var encima := 0
	var freno := 1.0
	for k in 420:
		await _espera(1)
		encima = maxi(encima, CaracolEncima.cuantos(a))
		freno = minf(freno, a.freno())
		if a.vida < v:
			golpes.append([k, v - a.vida])
			v = a.vida
	_comprueba("los que llegan hacen dos cada uno: %s" % [golpes], golpes.size() >= 2 and golpes.all(func(g: Array) -> bool: return is_equal_approx(g[1], 2.0)))
	_comprueba("y se le suben (%d a la vez): pesan (%.2f)" % [encima, freno], encima >= 1 and freno <= 0.83)
	await _espera(300)
	_comprueba("al rato se bajan (%d)" % _cuantas("CaracolEncima"), _cuantas("CaracolEncima") == 0 and _cuantas("CaracolCorredor") == 0)
	# quien gana cambia
	var ganan := {}
	for vez in 7:
		await _limpio(3.4)
		await _pulsa(3)
		await _espera(14)
		var gana := 0
		for k in 300:
			await _espera(1)
			var arriba := juego.find_children("*", "CaracolCorredor", true, false).filter(func(c: CaracolCorredor) -> bool: return not c.dados.is_empty())
			if not arriba.is_empty() or CaracolEncima.cuantos(a) > 0:
				var quedan := juego.find_children("*", "CaracolCorredor", true, false).filter(func(c: CaracolCorredor) -> bool: return not c.parado).map(func(c: CaracolCorredor) -> int: return c.dorsal)
				gana = [1, 2, 3].filter(func(n: int) -> bool: return not n in quedan)[0] if quedan.size() < 3 else 0
				break
		ganan[gana] = int(ganan.get(gana, 0)) + 1
		await _espera(520)
	_comprueba("en siete carreras no gana siempre el mismo: %s" % ganan, ganan.size() >= 2 and not ganan.has(0))
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(3)
	await _espera(420)
	_comprueba("un domo los para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(200)
	await _nada_raro(3, 0)
	await _final(3, 14, 1150)
