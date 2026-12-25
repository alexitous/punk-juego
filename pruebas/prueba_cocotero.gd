extends "res://pruebas/base_frutas2.gd"
## Cocotero: brota junto al rival y le suelta tres cocos, cuatro cada uno; el ultimo lo deja aturdido. Si se aparta, fallan.


func _corre() -> void:
	await _prepara("macedonia", 5.0)
	await _limpio(5.0)
	await _pulsa(3)
	await _espera(16)
	var c := _primero("MacedoniaCocotero") as Node3D
	_comprueba("brota a %.1f m del rival" % (Comun.llano(c.global_position - a.global_position).length() if c != null else -1.0), c != null and Comun.llano(c.global_position - a.global_position).length() < 1.7)
	var golpes := []
	var v := a.vida
	for k in 130:
		await _espera(1)
		if a.vida < v:
			golpes.append([k, v - a.vida])
			v = a.vida
	_comprueba("tres cocos de cuatro: %s" % [golpes], golpes.size() == 3 and golpes.all(func(g: Array) -> bool: return is_equal_approx(g[1], 4.0)))
	_comprueba("y el ultimo lo aturde", a._hace == Enemigo.Hace.AGUANTA or a._t < 1.0)
	await _espera(100)
	_comprueba("la palmera se va (%d)" % _cuantas("MacedoniaCocotero"), _cuantas("MacedoniaCocotero") == 0)
	# corriendo se escapa
	await _limpio(5.0)
	await _pulsa(3)
	await _espera(18)
	for k in 110:
		a.global_position += Vector3(0.14, 0, 0)
		await _espera(1)
	_comprueba("corriendo no le dan todos (%.0f)" % (90.0 - a.vida), 90.0 - a.vida <= 4.0)
	# sin rival, a tres metros y medio, y no se mete en una pared
	_pon(a, Vector3(0, 0, 60))
	juego.seleccion.elegido = null
	_t(3).recarga = 0.0
	await _espera(60)
	await _pulsa(3)
	await _espera(20)
	c = _primero("MacedoniaCocotero") as Node3D
	_comprueba("sin nadie sale delante (%.1f m)" % (Comun.llano(c.global_position - j.global_position).length() if c != null else -1.0), c != null and Comun.llano(c.global_position - j.global_position).length() < 4.0)
	await _espera(160)
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(3)
	await _espera(150)
	_comprueba("un domo para los cocos (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	await _nada_raro(3, 0)
	await _final(3)
