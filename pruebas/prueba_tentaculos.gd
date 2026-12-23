extends "res://pruebas/abismo_comun.gd"
## Tentaculos: se apunta manteniendo; al soltar sale un charco con cinco tentaculos que azotan tres segundos. 12 por golpe, tres por rival como mucho.


func _corre() -> void:
	await _prepara()
	var t: TecnicaTentaculos = j.repertorio.fruta[2]
	_comprueba("el hueco esta abierto", t.lista and t.id == "tentaculos")
	_toca(1, b.centro(2), true)
	await _espera(90)
	_comprueba("mientras se mantiene, apunta y no sale nada", t.activa and _pieza("AbismoTentaculos") == null and absf(_lejos(t._apunte, j.global_position) - 12.0) < 0.5)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras apunta no sale otra", j.repertorio.en_marcha() == t)
	_toca(1, b.centro(2), false)
	await _espera(40)
	_comprueba("sin nadie sale igual, y ya puede hacer otra cosa", _pieza("AbismoTentaculos") != null and not t.activa and t.recarga > 9.0)
	await _espera(240)
	_comprueba("y se va (%d)" % _restos().size(), _restos().is_empty())
	# dentro, en el borde de los latigazos y fuera
	t.recarga = 0.0
	var a := _planton(7.0)
	var c := _planton(6.0, 22.0, Enemigo.Tipo.LANZADOR)
	var fuera := _planton(17.0, -5.0)
	await _espera(10)
	_toca(1, b.centro(2), true)
	await _espera(28)
	await _foto("1_apunta")
	_toca(1, b.centro(2), false)
	var golpes := {a: 0, c: 0}
	var vidas := {a: a.vida, c: c.vida}
	var primero := 0
	var k := 0
	var hechas := 0
	var fotos := {12: "2_charco", 26: "3_salen", 40: "4_impulso"}
	while k < 235:
		await _espera(1)
		k += 1
		for e: Enemigo in [a, c]:
			if e.vida < vidas[e]:
				golpes[e] += roundi((vidas[e] - e.vida) / 12.0)
				vidas[e] = e.vida
				if primero == 0:
					primero = k
				if hechas < 3 and e == a:
					hechas += 1
					await _foto("5_golpe%d" % hechas)
					k += 1
		if fotos.has(k):
			await _foto(fotos[k])
			k += 1
		if k in [110, 150]:
			await _foto("6_azotan_%d" % k)
			k += 1
		if k == 226:
			await _foto("7_se_hunden")
	_comprueba("el primer golpe, a los %.2f s" % (primero / 60.0), primero > 45 and primero < 90)
	_comprueba("tres golpes de 12 por rival como mucho (%d y %d)" % [golpes[a], golpes[c]], golpes[a] >= 2 and golpes[a] <= 3 and golpes[c] >= 1 and golpes[c] <= 3 and is_equal_approx(80.0 - a.vida, 12.0 * golpes[a]))
	_comprueba("fuera del alcance nada", fuera.vida == fuera.vida_maxima)
	await _espera(50)
	_comprueba("se hunden y no queda nada", _restos().is_empty() and _libre(j) and _libre(a) and _suelto())
	# una barrera
	for e: Enemigo in [c, fuera]:
		_aparta(e)
	t.recarga = 0.0
	_repone(a, 6.0)
	var m := _domo_de(a)
	await _espera(20)
	await _pulsa(2, 20)
	await _espera(265)
	_comprueba("una barrera los para (%d)" % m.paradas, a.vida == a.vida_maxima and m.paradas >= 1)
	m.deshace()
	await _espera(40)
	# toque rapido, perder el foco y cambiar de fruta a medias
	t.recarga = 0.0
	_repone(a, 6.0)
	_toca(1, b.centro(2), true)
	_toca(1, b.centro(2), false)
	await _espera(4)
	_comprueba("un toque rapido va al rival (a %.1f m de el)" % _lejos(_pieza("AbismoTentaculos"), a.global_position), _lejos(_pieza("AbismoTentaculos"), a.global_position) < 1.0)
	await _espera(60)
	_comprueba("puede cambiar de fruta con ellos fuera", j.come("panal"))
	await _espera(230)
	_comprueba("y acaban solos", _restos().is_empty() and a.vida < a.vida_maxima)
	await _come("abismo")
	t = j.repertorio.fruta[2]
	_toca(1, b.centro(2), true)
	await _espera(10)
	b._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(45)
	_comprueba("al perder el foco no se queda apuntando", not t.activa and t._apunte == null and is_nan(j.apunta) and j._postura_meta == 0.0)
	_comprueba("mientras duran, la camara se aparta (%.1f m)" % juego.camara.aleja, juego.camara.aleja > 1.0 and juego.camara.lado != 0.0)
	_toca(1, b.centro(2), false)
	await _espera(270)
	_comprueba("y al acabar vuelve a su sitio", _suelto() and _restos().is_empty())
