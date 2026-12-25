extends "res://pruebas/zarza_comun.gd"
## Fauces: se apunta manteniendo, brota donde se suelta, muerde 34, mastica 0,9 s y escupe a 6 m con 8 mas.


func _boca() -> ZarzaBoca:
	for n in _restos():
		if n is ZarzaBoca:
			return n
	return null


func _corre() -> void:
	await _prepara()
	var t: Tecnica = j.repertorio.fruta[4]
	_comprueba("el hueco esta abierto", t.lista and t.id == "fauces")
	# apuntar sin nadie: el aro se aleja hasta 13 m y no muerde a nadie
	_toca(1, b.centro(4), true)
	await _espera(100)
	_comprueba("mientras se mantiene, apunta (%.1f m) y no sale nada" % _lejos(t.apunte, j.global_position), t.activa and _boca() == null and absf(_lejos(t.apunte, j.global_position) - 13.0) < 0.5)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras apunta no sale otra", j.repertorio.en_marcha() == t)
	await _foto("0_apunta")
	_toca(1, b.centro(4), false)
	await _espera(60)
	_comprueba("sin nadie dentro brota igual y no gasta de mas", _boca() != null and _boca().presas.is_empty() and t.recarga > 10.0 and not t.activa)
	await _espera(130)
	_comprueba("y se va", _restos().is_empty() and t.apunte == null)
	# con tres enemigos: uno en el centro, otro dentro y otro fuera
	t.recarga = 0.0
	var a := _planton(7.0)
	var c := _planton(8.3, 7.0, Enemigo.Tipo.LANZADOR)
	var fuera := _planton(7.6, -26.0)
	await _mira(0.0, 0.26, 4.4)
	_toca(1, b.centro(4), true)
	await _espera(30)
	await _foto("1_apunta")
	_toca(1, b.centro(4), false)
	var k := 0
	var alto := 0.0
	var tarda := 0
	var masca := 0
	var sitio := a.global_position
	var fotos := {14: "2_grietas", 30: "2_grietas_b", 36: "3_sale", 38: "3_sale_b", 41: "3_sale_c", 44: "4_abierta", 46: "4_cierra", 48: "4_muerde", 52: "4_muerde_b", 62: "5_mastica_a", 72: "5_mastica_b", 84: "5_mastica_c", 99: "6_coge_impulso", 103: "6_escupe", 108: "6_escupe_b", 116: "6_escupe_c", 134: "7_marchita", 158: "7_marchita_b"}
	while k < 165:
		await _espera(1)
		k += 1
		if a.vida < a.vida_maxima and tarda == 0:
			tarda = k
		if a.preso:
			masca += 1
			alto = maxf(alto, a.global_position.y)
		if fotos.has(k):
			await _foto(fotos[k])
			if not _en_seco():      # la foto gasta un cuadro; en seco no hay foto
				k += 1
				masca += 1 if a.preso else 0
	_comprueba("muerde %.2f s despues de soltar" % (tarda / 60.0), tarda / 60.0 > 0.55 and tarda / 60.0 < 0.95)
	_comprueba("34 de dano y 8 mas al escupir (%.0f y %.0f)" % [a.vida_maxima - a.vida, c.vida_maxima - c.vida], is_equal_approx(a.vida, 38.0) and is_equal_approx(c.vida, 38.0))
	_comprueba("lo sube %.1f m y lo mastica (%.2f s preso)" % [alto, masca / 60.0], alto > 1.5 and masca / 60.0 > 0.95 and masca / 60.0 < 1.35)
	_comprueba("al de fuera del aro no lo toca", fuera.vida == fuera.vida_maxima)
	await _espera(60)
	_comprueba("lo escupe a %.1f m, y queda libre en el suelo" % _lejos(a, sitio), absf(_lejos(a, sitio) - 6.0) < 1.0 and not a.preso and not c.preso and a.global_position.y < 0.05 and is_inf(a.techo))
	await _espera(40)
	_comprueba("no queda nada en la escena", _restos().is_empty() and is_nan(j.apunta) and juego.camara.aleja == 0.0)
	# uno que muere del mordisco
	for e: Enemigo in [c, fuera]:
		_aparta(e)
	t.recarga = 0.0
	a.global_position = _sitio(6.0)
	a.reset_physics_interpolation()
	a.vida = 20.0
	await _espera(20)
	_toca(1, b.centro(4), true)      # toque rapido: va al enemigo aunque el aro no haya llegado
	_toca(1, b.centro(4), false)
	await _espera(75)
	_comprueba("un toque rapido tambien le acierta, y si muere sigue en la boca", a.vida == 0.0 and _boca() != null and _boca().presas.has(a))
	await _foto("8_muerto")
	await _espera(110)
	_comprueba("lo escupe igual y lo suelta", not a.preso and a.global_position.y < 0.05)
	await _espera(190)
	_comprueba("y vuelve a levantarse", a.en_pie())
	# una barrera
	t.recarga = 0.0
	a.global_position = _sitio(6.0)
	a.reset_physics_interpolation()
	var m := _domo_de(a)
	await _espera(20)
	await _pulsa(4, 20)
	await _espera(42)
	await _foto("9_barrera")
	await _espera(100)
	_comprueba("la barrera no la deja salir (%d)" % m.paradas, a.vida == a.vida_maxima and not a.preso and m.paradas >= 1 and _restos().is_empty())
	m.deshace()
	await _espera(40)
	# despues del Cepo: las raices ceden al preso
	t.recarga = 0.0
	j.repertorio.fruta[2].recarga = 0.0
	a.vida = a.vida_maxima
	await _pulsa(2)
	await _espera(40)
	var raices := a.preso
	await _pulsa(4, 12)
	await _espera(55)
	_comprueba("si estaba en el Cepo tambien se lo come", raices and a.preso and _boca() != null and _boca().presas.has(a))
	await _espera(170)
	_comprueba("y al acabar queda libre", not a.preso and _restos().is_empty() and a.global_position.y < 0.05)
	a.global_position = _sitio(6.0)
	a.reset_physics_interpolation()
	# el nodo desaparece con alguien en la boca, y perder el foco apuntando
	t.recarga = 0.0
	await _pulsa(4, 20)
	await _espera(70)
	var antes := a.preso
	_boca().queue_free()
	await _espera(3)
	_comprueba("si la planta se borra, lo suelta", antes and not a.preso)
	await _espera(60)
	t.recarga = 0.0
	_toca(1, b.centro(4), true)
	await _espera(10)
	b._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(45)
	_comprueba("al perder el foco no se queda apuntando", not t.activa and t.apunte == null)
	_toca(1, b.centro(4), false)
	j.come("panal")
	await _espera(220)
	_comprueba("y al cambiar de fruta acaba sola", _restos().is_empty() and not a.preso)
