extends "res://pruebas/base_frutas2.gd"
## Frutazo: salen las cinco antes de repetir, la que toca se ve antes en la mano y en el boton, y cada una hace lo suyo.


func _corre() -> void:
	await _prepara("macedonia")
	var t := _t(0) as TecnicaFrutazo
	_comprueba("cinco habilidades listas, la primera Frutazo", j.repertorio.fruta.size() == 5 and t.nombre == "Frutazo")
	await _espera(10)
	_comprueba("la que toca esta en la mano antes de lanzarla", is_instance_valid(t.mano) and t.mano.visible and t.mano.cual == t.cual and t.cara() == t.cual)
	# las cinco antes de repetir
	var salen := []
	for k in 10:
		salen.append(t.cual)
		await _pulsa(0)
		await _hasta(func() -> bool: return j.repertorio.en_marcha() == null)
		await _espera(2)
	var dos := [salen.slice(0, 5), salen.slice(5, 10)]
	_comprueba("salen las cinco antes de repetir ninguna, y nunca dos seguidas: %s" % [salen], dos.all(func(l: Array) -> bool: return range(5).all(func(i: int) -> bool: return i in l)) and range(9).all(func(i: int) -> bool: return salen[i] != salen[i + 1]))
	await _espera(200)
	for n in juego.find_children("*", "MacedoniaCascara", true, false):
		n.queue_free()
	var b := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(1.3, 0, -5.0), false)
	_base.append(b)
	for q: Array in [[MacedoniaPiezas.SANDIA, 4.0, 4.0], [MacedoniaPiezas.PLATANO, 2.0, 0.0], [MacedoniaPiezas.COCO, 5.0, 0.0], [MacedoniaPiezas.UVAS, 5.0, 0.0], [MacedoniaPiezas.PINA, 5.0, 4.0]]:
		await _limpio(5.0)
		_pon(b, Vector3(1.3, 0, -5.0))
		t.pon(q[0])
		await _espera(12)
		var z := a.global_position
		await _pulsa(0)
		await _espera(95)
		var hace := 90.0 - a.vida
		var otro := 90.0 - b.vida
		_comprueba("%s: %.0f al rival y %.0f al de al lado (%.1f m)" % [MacedoniaPiezas.NOMBRES[q[0]], hace, otro, z.distance_to(a.global_position)], (is_equal_approx(hace, q[1]) if q[0] != MacedoniaPiezas.UVAS else hace >= 2.0 and hace <= 5.0) and is_equal_approx(otro, q[2]))
		if q[0] == MacedoniaPiezas.PLATANO:
			_comprueba("el platano deja su cascara delante", _cuantas("MacedoniaCascara") == 1)
			for n in juego.find_children("*", "MacedoniaCascara", true, false):
				n.queue_free()
		if q[0] == MacedoniaPiezas.PINA:
			_comprueba("la pina lo manda a mas de un metro", z.distance_to(a.global_position) > 1.0)
	_pon(b, Vector3(20, 0, 60))
	# una barrera la para
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	for q in 5:
		t.pon(q)
		await _espera(2)
		await _pulsa(0)
		await _espera(80)
	_comprueba("un domo para las cinco (%.0f)" % a.vida, is_equal_approx(a.vida, 90.0) and d.paradas >= 5)
	d.deshace()
	await _espera(60)
	# sin nadie delante, cae al suelo a siete metros
	_pon(a, Vector3(0, 0, 60))
	juego.seleccion.elegido = null
	t.pon(MacedoniaPiezas.COCO)
	await _espera(4)
	await _pulsa(0)
	await _espera(10)
	var c := _primero("MacedoniaLanzada") as Node3D
	var lejos := 0.0
	for k in 60:
		if is_instance_valid(c):
			lejos = Comun.llano(c.global_position).length()
		await _espera(1)
	_comprueba("sin rival llega a %.1f m" % lejos, lejos > 5.5 and lejos < 9.0)
	for n in juego.find_children("*", "MacedoniaCascara", true, false):
		n.queue_free()
	await _nada_raro(0, 1)
	for n in juego.find_children("*", "MacedoniaCascara", true, false):
		n.queue_free()
	await _final(0, 6, 560)
	_comprueba("al volver a comerla, otra vez con una en la mano", is_instance_valid((_t(0) as TecnicaFrutazo).mano) or await _hasta(func() -> bool: return is_instance_valid((_t(0) as TecnicaFrutazo).mano), 20) >= 0)
	j.come("panal")
	await _espera(5)
	_comprueba("y al cambiar de fruta, la suelta", _cuantas("MacedoniaMano") == 0)
