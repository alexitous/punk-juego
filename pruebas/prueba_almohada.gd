extends "res://pruebas/base_siesta.gd"
## Almohadazo: dos golpes de 3 que empujan el doble que un punetazo, el segundo deja plano; plumas, alcance, barrera y nada puesto al acabar.


func _corre() -> void:
	var j := await _prepara()
	_comprueba("cinco habilidades listas, la primera Almohadazo", j.repertorio.actuales().size() == 5 and j.repertorio.actuales().all(func(q: Tecnica) -> bool: return q.lista) and j.repertorio.actuales()[0].nombre == "Almohadazo")
	var t: TecnicaAlmohada = j.repertorio.actuales()[0]
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.22
	j.rumbo = PI
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0, 0, -1.9), false)
	var atras := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + Vector3(2.1, 0, 1.2), false)
	juego.seleccion.elegido = a   # el de detras queda entre la camara y el jugador: que no lo elija a el
	await _espera(20)
	# el empujon de un punetazo normal, para comparar
	a.recibe(0.0, Vector3(0, 0, -1), Combo.PASOS[1][4])
	var z := a.global_position
	await _espera(40)
	var normal := a.global_position.distance_to(z)
	a.global_position = j.global_position + Vector3(0, 0, -1.9)
	a.vida = 80.0
	await _espera(20)
	await _pulsa(0)
	await _espera(3)
	await _foto("1_coge_vuelo")
	_comprueba("lleva el almohadon y no puede lanzar otra", _cuantas("SiestaAlmohadon") == 1 and j.repertorio.en_marcha() == t)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("mientras pega no sale el bostezo", _cuantas("SiestaAro") == 0)
	z = a.global_position
	var dio := -1
	for k in 20:
		await _espera(1)
		if a.vida < 80.0:
			dio = k
			break
	await _foto("2_golpe1")
	_comprueba("el primero hace 3 (%.1f)" % (80.0 - a.vida), is_equal_approx(a.vida, 77.0) and dio >= 0)
	var plumas: SiestaPlumas = get_tree().get_first_node_in_group(SiestaPlumas.GRUPO)
	_comprueba("suelta cuatro plumas", plumas != null and plumas.vivas() == 4)
	await _espera(3)
	await _foto("3_plumas")
	await _espera(18)
	await _foto("3_al_hombro")
	await _espera(14)
	var suyo := a.global_position.distance_to(z)
	_comprueba("empuja mas del doble que un punetazo (%.2f m y %.2f)" % [suyo, normal], suyo > normal * 2.0)
	# segundo golpe: encadena, cae y chafa
	a.global_position = j.global_position + Vector3(0, 0, -1.9)
	a.vida = 80.0
	await _espera(2)
	await _pulsa(0)
	_comprueba("el siguiente toque da el segundo golpe", t._paso == 1)
	var plano := 1.0
	var sacado := 0
	for k in 40:
		await _espera(1)
		plano = minf(plano, a._modelo.scale.y)
		if k == 6:
			await _foto("4_por_encima")
		if a.vida < 80.0 and sacado < 2:
			sacado += 1
			await _espera(2 + sacado)
			await _foto("5_chafado_%d" % sacado)
	_comprueba("el segundo hace 3 y lo deja plano (%.1f, talla %.2f)" % [80.0 - a.vida, plano], is_equal_approx(a.vida, 77.0) and plano < 0.5)
	_comprueba("al de detras no le toca", is_equal_approx(atras.vida, 80.0))
	await _espera(30)
	_comprueba("recupera la forma (%.2f)" % a._modelo.scale.y, a._modelo.scale.is_equal_approx(Vector3.ONE))
	await _espera(60)
	_comprueba("el almohadon se guarda solo y queda libre", _cuantas("SiestaAlmohadon") == 0 and j.repertorio.en_marcha() == null)
	await _espera(240)
	_comprueba("no queda nada", _nada())
	# dos toques seguidos dan los dos golpes
	a.global_position = j.global_position + Vector3(0, 0, -1.7)
	a.vida = 80.0
	await _espera(10)
	await _pulsa(0)
	await _espera(2)
	await _pulsa(0)
	await _espera(70)
	_comprueba("dos toques seguidos, dos golpes (%.1f)" % (80.0 - a.vida), is_equal_approx(a.vida, 74.0))
	# a cuatro metros no llega
	a.global_position = j.global_position + Vector3(0, 0, -4.6)
	a.vida = 80.0
	await _espera(60)
	await _pulsa(0)
	await _espera(40)
	_comprueba("a cuatro metros y medio no llega (%.0f)" % a.vida, is_equal_approx(a.vida, 80.0))
	# una barrera lo para
	await _espera(60)
	a.global_position = j.global_position + Vector3(0, 0, -3.0)
	var d := _domo(a)
	await _espera(20)
	await _pulsa(0)
	await _espera(24)
	await _pulsa(0)
	await _espera(40)
	_comprueba("una barrera lo para (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 1)
	d.deshace()
	await _espera(40)
	# cambiar de fruta con el almohadon en la mano
	await _pulsa(0, 1)
	await _espera(32)
	_comprueba("cambia de fruta con el almohadon puesto", j.come("panal"))
	await _espera(260)
	_comprueba("y no se queda nada", _nada())
