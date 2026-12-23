extends "res://pruebas/abismo_comun.gd"
## Presion: una gota vuela, se traga al rival y lo aprieta tres veces, 8, 8 y 14. Preso 1,6 s. 8 s de recarga.


func _corre() -> void:
	await _prepara()
	var t: TecnicaPresion = j.repertorio.fruta[1]
	_comprueba("el hueco esta abierto", t.lista and t.id == "presion")
	await _pulsa(1)
	await _espera(3)
	_comprueba("sin nadie delante no se gasta", t.recarga == 0.0 and not t.activa and _restos().is_empty())
	var a := _planton(6.0)
	var otro := _planton(6.4, 24.0)
	await _espera(10)
	_toca(1, b.centro(1), true)
	await _espera(2)
	_toca(1, b.centro(1), false)      # soltar enseguida no rompe nada
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras la forma no se lanza otra", j.repertorio.en_marcha() == t)
	var danos := []
	var vida := a.vida
	var preso := 0
	var alto := 0.0
	var primero := 0
	var fotos := {9: "1_forma", 20: "2_vuela"}
	var k := 4
	while k < 190:
		await _espera(1)
		k += 1
		if a.preso:
			if primero == 0:
				primero = k
			preso += 1
			alto = maxf(alto, a.global_position.y)
		if a.vida < vida:
			danos.append(vida - a.vida)
			vida = a.vida
			if danos.size() == 1:
				await _foto("4_pulso1")
				k += 1
				preso += int(a.preso)
			elif danos.size() == 2:
				await _espera(2)
				await _foto("5_pulso2")
				k += 3
				preso += 3 * int(a.preso)
			elif danos.size() == 3:
				await _espera(1)
				await _foto("6_pulso3")
				k += 2
				preso += 2 * int(a.preso)
		if fotos.has(k):
			await _foto(fotos[k])
			k += 1
		if primero > 0 and k == primero + 16:
			await _foto("3_traga")
			k += 1
			preso += 1
		if primero > 0 and danos.size() == 3 and not a.preso and not fotos.has("fin"):
			fotos["fin"] = true
			await _espera(5)
			await _foto("7_revienta")
			k += 6
	_comprueba("tres pulsos: %s" % [danos], danos == [8.0, 8.0, 14.0])
	_comprueba("preso %.2f s y flotando a %.2f m" % [preso / 60.0, alto], preso / 60.0 > 1.45 and preso / 60.0 < 1.75 and alto > 0.35)
	_comprueba("al de al lado no le hace nada", otro.vida == otro.vida_maxima)
	_comprueba("queda libre y en el suelo", _libre(a) and a.global_position.y < 0.05)
	_comprueba("recarga de 8 s (faltan %.1f)" % t.recarga, t.recarga > 3.5 and t.recarga < 6.0 and not t.activa)
	await _espera(40)
	_comprueba("no queda nada puesto ni en la escena", _restos().is_empty() and _libre(j) and _suelto())
	# muere dentro
	t.recarga = 0.0
	_repone(a, 6.0)
	a.vida = 12.0
	await _pulsa(1)
	await _espera(150)
	_comprueba("si muere dentro lo suelta", a.vida == 0.0 and not a.preso and _pieza("AbismoPresion") == null)
	await _espera(330)
	# una barrera
	t.recarga = 0.0
	_repone(a, 6.0)
	var m := _domo_de(a)
	await _espera(20)
	await _pulsa(1)
	await _espera(80)
	_comprueba("una barrera la para (%d)" % m.paradas, a.vida == a.vida_maxima and not a.preso and m.paradas >= 1)
	m.deshace()
	await _espera(40)
	# una pared del escenario
	t.recarga = 0.0
	_repone(a, 6.0)
	var pared := _pared(3.5)
	await _espera(5)
	await _pulsa(1)
	await _espera(70)
	_comprueba("no atraviesa las paredes", a.vida == a.vida_maxima and not a.preso)
	pared.queue_free()
	await _espera(20)
	# el nodo desaparece con alguien dentro
	t.recarga = 0.0
	_repone(a, 5.0)
	await _pulsa(1)
	await _espera(60)
	var antes := a.preso
	_pieza("AbismoPresion").queue_free()
	await _espera(3)
	_comprueba("si la esfera se borra, lo suelta", antes and not a.preso and is_inf(a.techo))
	await _espera(30)
	# cambia de fruta con el rival dentro
	t.recarga = 0.0
	_repone(a, 5.0)
	await _pulsa(1)
	await _espera(50)
	_comprueba("puede cambiar de fruta en cuanto la lanza", j.come("panal") and a.preso)
	await _espera(150)
	_comprueba("y acaba sola", _restos().is_empty() and _libre(a))
