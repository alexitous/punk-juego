extends "res://pruebas/base_tinta.gd"
## Doble: la copia atrae a los enemigos, el personaje se desliza sin que lo vean y la copia revienta al caer o al acabarse.


func _copia() -> TintaDoble:
	for n in juego.get_children():
		if n is TintaDoble and not n.is_queued_for_deletion():
			return n
	return null


func _corre() -> void:
	await _empieza()
	var t: Tecnica = j.repertorio.fruta[3]
	var peg := _blanco(0.7, 5.0, true)
	var lan := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(3.4, 0.0, -8.5))
	var lejos := _blanco(-2.0, 22.0, true)
	await _espera(5)
	var p0 := j.global_position
	_baja(3)
	await _espera(4)
	await _foto("1_se_desliza")
	_sube(3)
	_comprueba("no sale otra mientras se desliza", j.repertorio.en_marcha() == t)
	await _espera(14)
	var c := _copia()
	_comprueba("la copia queda en su sitio (a %.2f m) con 40 de vida" % c.global_position.distance_to(p0), c.global_position.distance_to(p0) < 0.05 and c.vida == 40.0 and c.bando == j.bando)
	_comprueba("quieto, se desliza 3 m hacia atras (%.2f)" % (j.global_position.z - p0.z), absf(j.global_position.z - p0.z - 3.0) < 0.05 and absf(wrapf(j.rumbo - PI, -PI, PI)) < 0.05)
	_comprueba("oculto pero a la vista del jugador, y ya puede hacer otra cosa", j.oculto and j._modelo.visible and not j.intocable and j.repertorio.en_marcha() == null)
	_comprueba("los de menos de 14 m van a por la copia; el de 22, no", peg.objetivo == c and lan.objetivo == c and lejos.objetivo == j)
	await _foto("2_copia")
	await _espera(38)
	_comprueba("sigue oculto al segundo", j.oculto)
	for k in 40:
		if not j.oculto:
			break
		await _espera(1)
	_comprueba("a los 1,2 s deja de estarlo", not j.oculto and _limpio())
	juego.camara.guinada = 0.75
	juego.camara.cabeceo = 0.16
	var v := j.vida
	var k := 0
	while c.vida == 40.0 and k < 200:
		await _espera(1)
		k += 1
	await _espera(3)
	await _foto("3_la_atacan")
	_comprueba("la hieren a ella (%.0f) y no a el" % c.vida, c.vida < 40.0 and j.vida == v)
	while is_instance_valid(c) and c._edad < 4.85:
		await _espera(1)
	await _foto("4_se_hincha")
	var antes := peg.vida
	var fuera := lan.vida
	var edad := c._edad
	while is_instance_valid(c):
		edad = c._edad
		await _espera(1)
	_comprueba("dura cinco segundos (%.2f)" % edad, absf(edad - 5.0) < 0.05)
	await _espera(4)
	await _foto("5_revienta")
	_comprueba("revienta: 16 al que esta al lado (%.0f), mancha y no alcanza al de lejos" % (antes - peg.vida), is_equal_approx(antes - peg.vida, 16.0) and Tintero.manchado(peg) and lan.vida == fuera)
	await _espera(12)
	await _foto("6_restos")
	_comprueba("los enemigos vuelven a por el personaje", peg.objetivo == j and lan.objetivo == j)
	_comprueba("recarga de nueve segundos", t.espera == 9.0 and t.recarga > 3.0)
	await _espera(130)
	_comprueba("no queda nada en la escena", _restos().is_empty())
	# hacia donde diga el joystick, y si la tumban revienta antes
	for e in [peg, lan, lejos]:
		_retira(e)
	_coloca()
	var cerca := _blanco(0.9, 1.5)
	var tras := _blanco(-1.5, 1.5)
	var m := _tapia(tras, j.global_position.z - 1.0, -99.0, 0.0)
	await _espera(5)
	t.recarga = 0.0
	await _joystick(Vector2(90, 0))
	p0 = j.global_position
	await _tap(3, 2)
	await _espera(13)
	_comprueba("con el joystick a la derecha sale hacia alli (%.2f, %.2f)" % [j.global_position.x - p0.x, j.global_position.z - p0.z], j.global_position.x - p0.x > 2.8 and absf(j.global_position.z - p0.z) < 0.3)
	await _joystick(Vector2.ZERO)
	c = _copia()
	c.recibe(100.0, Vector3.BACK)
	await _espera(14)
	_comprueba("si la tumban revienta al momento (%.0f)" % (80.0 - cerca.vida), not is_instance_valid(c) and is_equal_approx(cerca.vida, 64.0))
	_comprueba("y una barrera lo para (%d)" % m.paradas, tras.vida == 80.0 and m.paradas == 1)
	m.queue_free()
	_retira(cerca)
	_retira(tras)
	# bucear estando oculto: no se destapa a medias ni se queda escondido
	await _espera(60)
	t.recarga = 0.0
	await _tap(3)
	await _espera(18)
	_baja(2)
	await _espera(80)
	_comprueba("si bucea oculto, sigue oculto pasado el plazo del doble", j.oculto and j.intocable)
	_sube(2)
	await _espera(75)
	_comprueba("y al salir queda limpio", _limpio())
	_copia().recibe(100.0, Vector3.BACK)
	await _espera(20)
	# le quitan la fruta a medio deslizarse
	t.recarga = 0.0
	await _tap(3)
	j.repertorio.come("panal")
	await _espera(80)
	_comprueba("si pierde la fruta deslizandose, queda limpio", _limpio())
	_copia().recibe(100.0, Vector3.BACK)
	await _come("tinta")
	await _espera(260)
	_comprueba("todo limpio al final", _limpio() and _restos().is_empty() and j._pinturas[0].get_shader_parameter("tinte") == Color.WHITE)
