extends "res://pruebas/abismo_comun.gd"
## Medusas: cada toque suelta una; persigue, pica 10 y frena 1,2 s. Cinco vivas como mucho y, sin nadie a la vista, hacen de mina.


func _corre() -> void:
	await _prepara()
	var t: TecnicaMedusas = j.repertorio.fruta[0]
	_comprueba("el hueco esta abierto", t.lista and t.id == "medusas")
	# contra uno quieto a 6 m
	var a := _planton(6.0)
	await _espera(10)
	await _pulsa(0)
	await _espera(8)
	await _foto("1_sale")
	_comprueba("sale una de la mano", t.banco.vivas() == 1)
	var tarda := 0
	var freno := 1.0
	for k in 150:
		await _espera(1)
		if a.vida < a.vida_maxima:
			tarda = k + 11
			freno = a.freno()
			break
		if k == 22:
			await _foto("2_nada")
	_comprueba("pica 10 a los %.2f s (%.0f)" % [tarda / 60.0, a.vida_maxima - a.vida], is_equal_approx(a.vida, 70.0) and tarda > 20 and tarda < 120)
	_comprueba("y lo frena a la mitad (%.2f)" % freno, is_equal_approx(freno, 0.5))
	await _foto("3_pica")
	await _espera(66)
	_comprueba("a los 1,1 s sigue frenado", a.freno() < 1.0)
	await _espera(12)
	_comprueba("y a los 1,3 s ya no", a.freno() == 1.0)
	# seguidas: ritmo y tope de cinco
	_repone(a, 7.0)
	a.global_position = Vector3(0, 0, 60)
	await _espera(20)
	var lanzadas := 0
	for k in 7:
		await _pulsa(0, 2)
		await _espera(21)
		lanzadas += 1
	_comprueba("siete toques: quedan cinco vivas (%d)" % t.banco.vivas(), t.banco.vivas() == 5)
	await _espera(70)
	var antes: Array = t.banco.todas.map(func(m: AbismoMedusas.Medusa) -> Vector3: return m.p)
	await _foto("4_minas")
	await _espera(60)
	var se_mueven := 0.0
	for i in t.banco.todas.size():
		if i < antes.size():
			se_mueven = maxf(se_mueven, Vector2(antes[i].x - t.banco.todas[i].p.x, antes[i].z - t.banco.todas[i].p.z).length())
	_comprueba("sin nadie a la vista se quedan de mina (%.2f m en un segundo)" % se_mueven, se_mueven < 0.35 and t.banco.vivas() == 5)
	# entra uno en la zona: van a por el
	_repone(a, 6.0, 20.0)
	await _espera(40)
	await _foto("5_a_por_el")
	await _espera(120)
	_comprueba("si entra alguien, van todas a por el (%.0f de dano)" % (a.vida_maxima - a.vida), a.vida <= a.vida_maxima - 40.0)
	# persiguen a uno que anda
	_repone(a, 5.0)
	t.recarga = 0.0
	for k in 60:
		if t.banco == null or not is_instance_valid(t.banco) or t.banco.vivas() == 0:
			break
		await _espera(5)
	_repone(a, 5.0, -10.0)
	await _pulsa(0)
	for k in 160:
		a.global_position.x += 1.9 / 60.0
		await _espera(1)
		if a.vida < a.vida_maxima:
			break
	_comprueba("alcanza a uno que anda", a.vida < a.vida_maxima)
	# una barrera
	await _espera(20)
	_repone(a, 5.0)
	var m := _domo_de(a)
	await _espera(15)
	await _pulsa(0)
	await _espera(110)
	_comprueba("una barrera la para (%d)" % m.paradas, a.vida == a.vida_maxima and m.paradas >= 1)
	m.deshace()
	await _espera(40)
	# una pared del escenario
	_repone(a, 4.6)
	var pared := _pared(3.0)
	await _espera(5)
	await _pulsa(0)
	await _espera(110)
	_comprueba("no atraviesa las paredes", a.vida == a.vida_maxima)
	pared.queue_free()
	await _espera(80)
	_comprueba("y al quitarla sigue su camino", a.vida < a.vida_maxima)
	# mientras sale no se lanza otra; y al cabo de un rato se deshacen solas
	a.global_position = Vector3(0, 0, 60)
	await _pulsa(0, 2)
	_toca(2, b.centro(1), true)
	await _espera(2)
	_toca(2, b.centro(1), false)
	_comprueba("mientras sale no se lanza otra", j.repertorio.en_marcha() == t)
	await _espera(60 * 11 + 170)
	_comprueba("a los 11 s se deshacen y no queda nada", _restos().is_empty() and _libre(j) and _suelto())
	# al cambiar de fruta acaban solas
	await _pulsa(0)
	await _espera(15)
	j.come("panal")
	await _espera(60 * 14)
	_comprueba("al cambiar de fruta tambien", _restos().is_empty())
