extends "res://pruebas/base_tinta.gd"
## Trazo: dano, alcance, anchura, atraviesa, cadencia, el tercero grande, manchado, barrera y limpieza.


func _corre() -> void:
	await _empieza()
	var cerca := _blanco(0.0, 3.0)
	var detras := _blanco(0.5, 5.2)
	var lejos := _blanco(0.0, 8.2)
	var aparte := _blanco(2.2, 4.0)
	await _espera(5)
	# un toque
	_baja(0)
	await _espera(8)
	await _foto("1_anuncio")
	_sube(0)
	_comprueba("al pulsar empieza el trazo y mira al enemigo", j.repertorio.en_marcha() != null and not is_nan(j.apunta))
	await _espera(5)
	await _foto("2_sale")
	await _espera(2)
	await _foto("3_vuela")
	await _espera(8)
	await _foto("4_golpe")
	await _espera(30)
	_comprueba("hiere 11 al de delante (%.1f)" % (80.0 - cerca.vida), is_equal_approx(cerca.vida, 69.0))
	_comprueba("y lo atraviesa: 11 al de detras (%.1f)" % (80.0 - detras.vida), is_equal_approx(detras.vida, 69.0))
	_comprueba("no llega a 8 m ni al que esta a un lado", lejos.vida == 80.0 and aparte.vida == 80.0)
	_comprueba("los tocados quedan manchados y los demas no", Tintero.manchado(cerca) and Tintero.manchado(detras) and not Tintero.manchado(lejos) and not Tintero.manchado(aparte))
	_comprueba("al terminar no queda nada activo", _limpio())
	# segundo golpe sobre manchado
	await _tap(0)
	await _espera(50)
	_comprueba("manchado recibe un 30 %% mas (%.1f)" % (69.0 - cerca.vida), absf(69.0 - cerca.vida - 14.3) < 0.01)
	# la mancha dura cinco segundos
	await _espera(230)
	_comprueba("a los 4,6 s sigue manchado", Tintero.manchado(cerca))
	await _espera(80)
	_comprueba("a los 5,9 s ya no, y sus gotas se han borrado", not Tintero.manchado(cerca) and cerca.find_children("*", "TintaManchado", true, false).is_empty())
	_comprueba("ninguna pincelada en la escena", _restos().is_empty())
	# tres seguidos, aporreando el boton
	for e in [cerca, detras, lejos, aparte]:
		_retira(e)
	var a := _blanco(0.0, 4.0)
	var ancho := _blanco(1.75, 4.0)
	await _espera(5)
	var t: TecnicaTrazo = j.repertorio.fruta[0]
	var salidas: Array[int] = []
	var antes := false
	var z0 := a.global_position.z
	for k in 120:
		if k % 6 == 0 and t._n < 2:
			_baja(0)
		elif k % 6 == 3:
			_sube(0)
		await _espera(1)
		if t._salio and not antes:
			salidas.append(k)
		antes = t._salio
		if salidas.size() == 3 and k == salidas[2] + 4:
			await _foto("5_grande")
		if salidas.size() == 3 and k > salidas[2] + 3:
			break
	_sube(0)
	_comprueba("sale uno cada 0,38 s aunque se aporree (cuadros %s)" % [salidas], salidas.size() == 3 and absi(salidas[1] - salidas[0] - 23) <= 1 and absi(salidas[2] - salidas[1] - 23) <= 1)
	await _espera(6)
	await _foto("6_grande_golpe")
	await _espera(45)
	_comprueba("11 + 14,3 + 23,4 al del centro (%.1f)" % (80.0 - a.vida), absf(80.0 - a.vida - 48.7) < 0.05)
	_comprueba("el grande alcanza a 1,75 m del centro y los otros no (%.1f)" % (80.0 - ancho.vida), is_equal_approx(80.0 - ancho.vida, 18.0))
	_comprueba("y empuja (%.2f m)" % (z0 - a.global_position.z), z0 - a.global_position.z > 1.2)
	# otra habilidad a la vez
	_retira(a)
	_retira(ancho)
	await _espera(60)
	_baja(0)
	await _espera(3)
	_baja(4, 2)
	await _espera(2)
	_comprueba("con el trazo en marcha no sale otra", j.repertorio.en_marcha() == t)
	_sube(4, 2)
	_sube(0)
	await _espera(60)
	# una barrera lo para
	var g := _blanco(0.0, 5.0)
	var tras := _blanco(1.2, 6.6)
	var d := _domo(g)
	await _espera(30)
	await _tap(0)
	await _espera(18)
	await _foto("7_barrera")
	await _espera(30)
	_comprueba("la barrera lo para (%d) y no hiere al de dentro ni al de detras" % d.paradas, d.paradas >= 1 and g.vida == 80.0 and tras.vida == 80.0)
	d.deshace()
	# el que cae manchado se queda sin gotas
	_retira(tras)
	await _espera(30)
	g.vida = 5.0
	Tintero.mancha(g)
	await _tap(0)
	await _espera(75)
	_comprueba("si cae, la mancha se va con el", g.vida <= 0.0 and not Tintero.manchado(g) and g.find_children("*", "TintaManchado", true, false).is_empty())
	await _espera(60)
	_comprueba("todo limpio al final", _limpio() and _restos().is_empty())
