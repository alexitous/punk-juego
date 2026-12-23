extends "res://pruebas/pliego_comun.gd"
## Abanico: barre la media vuelta de delante, quita 7, aparta cuatro metros, devuelve los disparos y una barrera lo para.


func _corre() -> void:
	await _empieza()
	var t: TecnicaAbanico = j.repertorio.fruta[1]
	_comprueba("Abanico abierto", t.lista and t.puede())
	var a := _blanco(0.3, 1.9)
	var lado := _blanco(1.9, 0.5)
	var detras := _blanco(-0.4, -1.8)
	var fuera := _blanco(-0.6, 3.6)
	await _espera(5)
	var de := _lejos(a)
	_baja(1)
	await _espera(7)
	await _foto("1_cerrado")
	_comprueba("mientras abre no sale otra", not j.repertorio.lanza(j.repertorio.fruta[0], j) and j.repertorio.en_marcha() == t)
	await _espera(5)
	await _foto("2_abre")
	await _espera(5)
	await _foto("3_barre")
	_sube(1)
	await _espera(6)
	await _foto("4_abierto")
	await _espera(7)
	await _foto("5_cierra")
	await _espera(60)
	_comprueba("quita 7 al de delante y al de al lado (%.0f, %.0f)" % [a.vida, lado.vida], a.vida == 73.0 and lado.vida == 73.0)
	_comprueba("ni al de detras ni al que esta a 3,6 m", detras.vida == 80.0 and fuera.vida == 80.0)
	_comprueba("lo aparta %.1f m" % (_lejos(a) - de), _lejos(a) - de > 3.0 and _lejos(a) - de < 5.2)
	_comprueba("recarga de cuatro segundos y queda libre", t.espera == 4.0 and t.recarga > 2.0 and _limpio())
	# devuelve un disparo
	for e: Enemigo in [a, lado, detras, fuera]:
		_retira(e)
	_coloca()
	var tira := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(0.0, 0.0, -9.0), false)
	await _espera(5)
	t.recarga = 0.0
	var p := _bola(tira, Vector3(0.0, 1.3, -5.0), Vector3(0.0, 0.6, 11.0))
	await _espera(3)
	await _tap(1, 2)
	var vuelve := false
	for k in 60:
		await _espera(1)
		if is_instance_valid(p) and p.de == j and not vuelve:
			vuelve = true
			await _foto("6_devuelve")
	_comprueba("devuelve la bola: era del enemigo y ahora le da a el (%.0f; yo %.0f)" % [tira.vida, j.vida], vuelve and tira.vida < 80.0 and j.vida == j.vida_maxima)
	# una barrera delante del rival
	await _listo(t)
	_retira(tira)
	var e := _blanco(0.0, 1.8)
	var m := _tapia(e, -1.0)
	await _espera(3)
	await _tap(1, 1)
	await _espera(60)
	_comprueba("una barrera lo para (%d)" % m.paradas, m.paradas >= 1 and e.vida == 80.0)
	m.queue_free()
	await _espera(60)
	_comprueba("no queda nada", _limpio() and _restos().is_empty())
