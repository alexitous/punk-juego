extends "res://pruebas/base_frutas2.gd"
## Media sandia: para tres golpes, cura cuatro por segundo, anda despacio y al soltarla escupe las pepitas.


func _corre() -> void:
	await _prepara("macedonia", 2.4)
	var t := _t(2) as TecnicaMediasandia
	await _limpio(2.4)
	j.vida = 50.0
	j._sin_dano = 0.0
	_toca(1, juego.botonera.centro(2), true)
	await _espera(60)
	_comprueba("esta dentro y es una barrera", t.activa and is_instance_valid(t.casco) and t.casco.bloquea())
	j._sin_dano = 0.0
	await _espera(60)
	_comprueba("se cura cuatro por segundo (%.0f en dos)" % (j.vida - 50.0), j.vida >= 56.0 and j.vida <= 59.0)
	# cuatro golpes: tres los para, separados
	var v := j.vida
	for k in 2:
		Barrera.detiene(get_tree(), a.pecho(), j.pecho(), 0.1, a)
		await _espera(3)
		Barrera.detiene(get_tree(), a.pecho(), j.pecho(), 0.1, a)      # pegado al otro: cuenta como el mismo
		await _espera(16)
	var quedan := t.casco._trozos.filter(func(m: Variant) -> bool: return is_instance_valid(m)).size()
	_comprueba("dos golpes, dos pedazos menos (queda %d) y ni un rasguno" % quedan, quedan == 1 and j.vida >= v and t.activa)
	a.vida = 90.0
	_pon(a, Vector3(0, 0, -2.4))
	Barrera.detiene(get_tree(), a.pecho(), j.pecho(), 0.1, a)
	await _espera(20)
	_comprueba("con el tercero se rompe y salen las pepitas: %.0f" % (90.0 - a.vida), not t.activa and a.vida <= 87.0 and a.vida >= 83.0 and _cuantas("MacedoniaCasco") == 0)
	_toca(1, juego.botonera.centro(2), false)
	await _espera(60)
	# se acaba sola a los cuatro segundos, y de lejos hace menos
	await _limpio(3.4)
	_toca(1, juego.botonera.centro(2), true)
	var k := await _hasta(func() -> bool: return t.recarga > 0.0, 300)
	await _espera(20)
	_comprueba("dura %.1f s; a tres metros y medio, %.0f" % [k / 60.0, 90.0 - a.vida], k > 230 and k < 250 and is_equal_approx(90.0 - a.vida, 3.0))
	_toca(1, juego.botonera.centro(2), false)
	# no deja entrar a nadie
	await _limpio(0.9)
	_toca(1, juego.botonera.centro(2), true)
	await _espera(30)
	_comprueba("nadie cabe dentro con el (%.2f m)" % Comun.llano(a.global_position - j.global_position).length(), Comun.llano(a.global_position - j.global_position).length() > 1.3)
	_toca(1, juego.botonera.centro(2), false)
	await _espera(30)
	# las pepitas no pasan una barrera
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	j.global_position = Vector3(0, 0, -6.0 + 4.2)
	await _pulsa(2, 30)
	await _espera(30)
	_comprueba("un domo para las pepitas (%.0f)" % a.vida, a.vida >= 90.0)
	d.deshace()
	await _espera(60)
	await _nada_raro(2, 0)
	await _final(2, 30)
