extends "res://pruebas/base_tinta.gd"
## Marea: anuncio, anchura, arrastre, dano unico, rastro que frena, barrera que la corta y limpieza.


func _ola() -> TintaOla:
	for n in juego.get_children():
		if n is TintaOla and not n.is_queued_for_deletion():
			return n
	return null


func _corre() -> void:
	await _empieza()
	var t: Tecnica = j.repertorio.fruta[4]
	var a := _blanco(0.4, 4.5)
	var c := _blanco(-2.4, 8.0)
	var aparte := _blanco(5.2, 6.0)
	var lejos := _blanco(0.0, 18.0)
	var atras := _blanco(1.0, -4.5)
	await _espera(5)
	_baja(4)
	await _espera(20)
	await _foto("1_anuncio")
	_sube(4)
	_comprueba("levanta los brazos y la ola aun no avanza", j.repertorio.en_marcha() == t and _ola() != null and _ola().recorrido == 0.0 and j._postura_meta == 1.0)
	_baja(0, 2)
	await _espera(1)
	_sube(0, 2)
	_comprueba("no sale otra a la vez", j.repertorio.en_marcha() == t)
	await _espera(8)
	await _foto("2_sale")
	await _espera(6)
	await _foto("3_pasa")
	await _espera(8)
	var o := _ola()
	var r0 := o.recorrido
	await _foto("4_arrastra")
	await _espera(18)
	_comprueba("avanza a 12 m/s (%.2f m en %d cuadros)" % [o.recorrido - r0, 20], o.recorrido - r0 > 3.5)
	# en seco no pasan los cuadros de las fotos y aun va por 6,4 m; con dibujo, por 7,2. Estaba a 4,5
	_comprueba("lleva al primero con ella (a %.1f m)" % (j.global_position.z - a.global_position.z), a.preso and j.global_position.z - a.global_position.z > 6.0 and absf(j.global_position.z - a.global_position.z + TintaOla.DETRAS - o.recorrido) < 1.2)
	await _foto("5_lejos")
	var k := 0
	while is_instance_valid(o) and o._fin < 0.0 and k < 120:
		await _espera(1)
		k += 1
	_comprueba("recorre 15 m (%.1f)" % o.recorrido, is_equal_approx(o.recorrido, 15.0))
	await _espera(6)
	await _foto("6_rompe")
	_comprueba("los suelta al romper", not a.preso and not c.preso)
	var fin := j.global_position.z - a.global_position.z
	_comprueba("los deja a unos 14 m (%.1f y %.1f)" % [fin, j.global_position.z - c.global_position.z], fin > 12.5 and fin < 16.0 and j.global_position.z - c.global_position.z > 11.5)
	_comprueba("30 de dano una sola vez (%.0f y %.0f)" % [80.0 - a.vida, 80.0 - c.vida], is_equal_approx(a.vida, 50.0) and is_equal_approx(c.vida, 50.0))
	_comprueba("ni al de fuera del ancho, ni al de 18 m, ni al de detras", aparte.vida == 80.0 and lejos.vida == 80.0 and atras.vida == 80.0)
	_comprueba("al terminar queda libre; recarga de once", _limpio() and t.espera == 11.0 and t.recarga > 8.0)
	# rastro
	for e in [aparte, lejos, atras]:
		_retira(e)
	var s := _blanco(1.2, 10.5, true)
	await _espera(14)   # recien puesto tarda un momento en echar a andar
	var p := s.global_position
	await _espera(30)
	var hecho := s.global_position.distance_to(p)
	await _foto("7_rastro")
	_comprueba("el rastro frena a la mitad (%.2f m en medio segundo; suelto, 1,70)" % hecho, absf(hecho - 0.85) < 0.05 and Tintero.manchado(s))
	await _espera(120)
	p = s.global_position
	s.global_position = Vector3(1.2, 0, -9.0)
	await _espera(30)
	_comprueba("a los tres segundos ya no frena (%.2f m)" % s.global_position.distance_to(Vector3(1.2, 0, -9.0)), s.global_position.distance_to(Vector3(1.2, 0, -9.0)) > 1.5)
	await _espera(40)
	_comprueba("y no queda nada en la escena", _restos().is_empty())
	_comprueba("los arrastrados siguen vivos y en pie", a.en_pie() and not a.preso and a.global_position.y < 0.05)
	for e in [s, a, c]:
		_retira(e)
	# barrera: corta sus carriles y protege a quien este dentro; el resto sigue
	_coloca()
	t.recarga = 0.0
	var g := _blanco(-1.0, 7.0)
	var libre := _blanco(1.95, 6.9)
	var d := _domo(g)
	await _espera(20)
	await _tap(4)
	await _espera(24 + 30)
	await _foto("8_barrera")
	await _espera(16)
	await _foto("9_sigue")
	await _espera(50)
	_comprueba("la barrera la corta (%d) y el de dentro ni se entera" % d.paradas, d.paradas >= 2 and g.vida == 80.0 and not g.preso)
	_comprueba("el que no tiene barrera delante si se la lleva (%.0f)" % (80.0 - libre.vida), is_equal_approx(libre.vida, 50.0))
	d.deshace()
	# un muro de lado a lado la para entera; y si muere arrastrado no se queda preso
	await _espera(120)
	_retira(g)
	_retira(libre)
	t.recarga = 0.0
	var x := _blanco(0.0, 3.0)
	x.vida = 20.0
	var y := _blanco(1.0, 9.5)
	var m := _tapia(y, j.global_position.z - 8.0)
	await _espera(5)
	await _tap(4)
	await _espera(24 + 95)
	_comprueba("un muro la para entera (%d)" % m.paradas, _ola() == null and y.vida == 80.0 and m.paradas >= 6)
	_comprueba("el que cae con la ola no se queda preso", x.vida <= 0.0 and not x.preso)
	m.queue_free()
	# si se quita la ola a medias, nadie se queda preso
	await _espera(200)
	_retira(x)
	_retira(y)
	t.recarga = 0.0
	var z := _blanco(0.0, 3.0)
	await _tap(4)
	await _espera(45)
	var estaba := z.preso
	_ola().queue_free()
	await _espera(3)
	_comprueba("si la ola se borra a medias suelta al que llevaba", estaba and not z.preso)
	# y si el que se borra es el arrastrado, la ola sigue
	await _espera(200)
	_retira(z)
	t.recarga = 0.0
	var q := _blanco(0.0, 3.0)
	await _tap(4)
	await _espera(45)
	estaba = q.preso
	_retira(q)
	await _espera(10)
	_comprueba("si desaparece un arrastrado la ola sigue", estaba and _ola() != null and _ola()._lleva.is_empty())
	await _espera(260)
	_comprueba("todo limpio al final", _limpio() and _restos().is_empty())
