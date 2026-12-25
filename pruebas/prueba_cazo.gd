extends "res://pruebas/base_frutas2.gd"
## Cazo: 8, 8 y 12; el segundo levanta y el tercero arranca un trozo si no lleva ninguno. Y el cascote: lo que rompe del pueblo se le pega a la espalda, hasta
## diez, y cada uno suma un cinco por ciento.


func _corre() -> void:
	await _prepara("derribo", 1.9)
	await _limpio(1.9)
	var g := await _tres()
	_comprueba("tres golpes: %s" % [g], g[0] == [8.0, 8.0, 12.0])
	_comprueba("el segundo lo levanta (%.1f m) y el tercero arranca un trozo (%d)" % [g[1], DerriboCascote.lleva(j)], g[1] > 0.3 and DerriboCascote.lleva(j) == 1)
	_comprueba("lleva el cazo puesto y luego se lo quita (%d)" % _cuantas("ComunPegada"), g[2] and await _hasta(func() -> bool: return _cuantas("ComunPegada") == 0, 90) >= 0)
	await _limpio(1.9)
	g = await _tres()
	_comprueba("con uno ya puesto no arranca mas (%d)" % DerriboCascote.lleva(j), DerriboCascote.lleva(j) == 1)
	DerriboCascote.de(j).suma(30, j.global_position, [Color.WHITE])
	_comprueba("diez como mucho (%d): la mitad mas de dano" % DerriboCascote.lleva(j), DerriboCascote.lleva(j) == 10 and is_equal_approx(DerriboCascote.factor(j), 1.5))
	await _limpio(1.9)
	g = await _tres()
	_comprueba("con diez: %s" % [g[0]], g[0] == [12.0, 12.0, 18.0])
	# una barrera lo para
	await _limpio(6.0)
	var d := _domo(a)
	await _espera(20)
	j.global_position = Vector3(0, 0, -6.0 + 3.3)
	await _pulsa(0)
	await _espera(40)
	_comprueba("un domo lo para (%.0f, %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 90.0) and d.paradas >= 1)
	d.deshace()
	await _espera(60)
	await _nada_raro(0, 1)
	await _final(0, 6, 200)
	await _come("derribo")
	await _del_pueblo()


## [lo que ha hecho cada golpe, lo que ha subido, si llevaba el cazo]
func _tres() -> Array:
	var golpes := []
	var v := a.vida
	var sube := 0.0
	var cazo := false
	for k in 3:
		juego.botonera._pulsa(0)
		for c in 22 if k < 2 else 60:
			if c == 3:
				juego.botonera._suelta(0)
			await _espera(1)
			sube = maxf(sube, a.global_position.y)
			cazo = cazo or _cuantas("ComunPegada") == 1
			if a.vida < v:
				golpes.append(v - a.vida)
				v = a.vida
	return [golpes, sube, cazo]


## En el pueblo de verdad: un trasto, uno o dos; una casa, los diez; lo que rompe otro no cuenta
func _del_pueblo() -> void:
	juego.pon_villa()
	await _espera(20)
	var des: Destrozos = juego.escenario.destrozos
	DerriboCascote.de(j).gasta()
	await _espera(5)
	var trasto := -1
	var casa := -1
	for o in des._estado.size():
		var tipo := int(des._d[o * des._n + Destrozos.DE])
		if tipo == DerriboCascote.CASA and casa < 0:
			casa = o
		elif trasto < 0 and des.nombre(o) == "barril" and des.centro(o).y < 1.0:
			trasto = o
	_comprueba("hay un barril y una casa que tirar (%d, %d)" % [trasto, casa], trasto >= 0 and casa >= 0)
	var p := des.centro(trasto)
	var sitio: Vector3 = juego.escenario.sitio_libre(Vector3(p.x, 0.05, p.z) + Vector3(1.3, 0, 0), 0.4)
	j.global_position = sitio
	_pon(a, sitio + Vector3(0, 0, 40))
	juego.seleccion.elegido = null
	var hacia := Comun.llano(p - sitio).normalized()
	j.rumbo = atan2(hacia.x, hacia.z)
	j.rotation.y = j.rumbo
	juego.camara.guinada = j.rumbo + PI
	await _espera(6)
	for k in 3:
		if not des.entero(trasto):
			break
		await _pulsa(0)
		await _espera(50)
		if DerriboCascote.lleva(j) == 1 and des.entero(trasto):      # el que arranca del suelo
			DerriboCascote.de(j).gasta()
	_comprueba("rompe el barril y se le pega (%d)" % DerriboCascote.lleva(j), not des.entero(trasto) and DerriboCascote.lleva(j) >= 1 and DerriboCascote.lleva(j) <= 4)
	DerriboCascote.de(j).gasta()
	des._pega(a, true)
	des.rompe(casa, Vector3.RIGHT)
	await _espera(90)
	_comprueba("la casa que tira otro no le da nada (%d)" % DerriboCascote.lleva(j), DerriboCascote.lleva(j) == 0 and not des.entero(casa))
	des.limpia()
	await _espera(10)
	des._pega(j, true)
	des.rompe(casa, Vector3.RIGHT)
	await _espera(90)
	_comprueba("la que tira el, los diez (%d)" % DerriboCascote.lleva(j), DerriboCascote.lleva(j) == 10)
	j.come("panal")
	await _espera(5)
	_comprueba("al cambiar de fruta se le caen (%d)" % _cuantas("DerriboCascote"), _cuantas("DerriboCascote") == 0)
