extends "res://pruebas/base_frutas2.gd"
## Ya viene: el gigante sale a un lado, tarda en llegar, aplasta a quien no se aparte (8) y tambien a quien lo ha llamado (4).


func _corre() -> void:
	await _prepara("caracol", 5.0)
	await _limpio(5.0)
	await _pulsa(4)
	await _espera(20)
	var g := _primero("CaracolGigante") as CaracolGigante
	var sale := Comun.llano(g.global_position - a.global_position).length() if g != null else -1.0
	_comprueba("sale a %.1f m de el" % sale, g != null and sale > 2.4 and sale < 4.0)
	var k := await _hasta(func() -> bool: return a.vida < 90.0, 260)
	_comprueba("le da tiempo a apartarse: llega a los %.1f s, y hace %.0f" % [k / 60.0, 90.0 - a.vida], k > 60 and k < 200 and is_equal_approx(a.vida, 82.0))
	await _espera(20)
	var chafado := a._modelo.scale.y
	await _espera(50)
	_comprueba("lo deja planchado (%.2f)" % chafado, chafado < 0.4 and a._hace == Enemigo.Hace.AGUANTA)
	# debajo del caracol no lo ve nadie: tiene que seguir plano cuando ya le ha pasado la cola
	k = await _hasta(func() -> bool: return not is_instance_valid(g) or Comun.llano(a.global_position - g.global_position).dot(g.va) < -CaracolGigante.COLA - 0.2, 400)
	var plano := a._modelo.scale.y
	_comprueba("a los %.1f s le ha pasado la cola y sigue plano (%.2f)" % [(k + 70) / 60.0, plano], is_instance_valid(g) and plano < 0.4)
	k = await _hasta(func() -> bool: return a._modelo.scale.y > 0.95, 240)
	_comprueba("y se le pasa %.1f s despues; solo lo pisa una vez (%.0f)" % [k / 60.0, a.vida], k > 20 and k < 150 and is_equal_approx(a.vida, 82.0))
	var fin := await _hasta(func() -> bool: return _cuantas("CaracolGigante") == 0, 700)
	_comprueba("pasa y se va", fin >= 0)
	await _espera(640)
	# quien se aparta se libra
	await _limpio(5.0)
	await _pulsa(4)
	await _espera(40)
	g = _primero("CaracolGigante") as CaracolGigante
	a.global_position += g.va.cross(Vector3.UP) * 3.2
	await _espera(600)
	_comprueba("apartandose tres metros se libra (%.0f)" % a.vida, is_equal_approx(a.vida, 90.0))
	await _espera(640)
	# quien lo llama, si se queda en medio
	await _limpio(5.0)
	var v := j.vida
	await _pulsa(4)
	await _espera(50)
	g = _primero("CaracolGigante") as CaracolGigante
	j.global_position = Comun.llano(g.global_position) + g.va * 3.0
	_pon(a, Vector3(0, 0, 50))
	var minima := v
	var chafa := 1.0
	for c in 260:
		await _espera(1)
		minima = minf(minima, j.vida)
		chafa = minf(chafa, j._modelo.scale.y)
	_comprueba("a quien lo llama tambien lo aplasta (%.0f, %.2f)" % [v - minima, chafa], is_equal_approx(v - minima, 4.0) and chafa < 0.4)
	await _espera(900)
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(4)
	await _espera(420)
	_comprueba("un domo lo para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(700)
	await _nada_raro(4, 0)
	await _final(4, 16, 1250)
