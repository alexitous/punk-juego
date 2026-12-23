extends "res://pruebas/base_prueba.gd"
## Palma: se apunta, cae una mano de 5 m: 40 en 3,4 m; su huella quema 4 cada medio segundo durante 4 s; una barrera la para y no deja nada.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _libre(j: Jugador) -> bool:
	return j.repertorio.en_marcha() == null and is_nan(j.apunta) and juego.camara.aleja == 0.0 and juego.camara.lado == 0.0 and _cuantas("Apunte") == 0


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("idolo")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaPalma = j.repertorio.actuales()[1]
	var boton: Vector2 = juego.botonera.centro(1)
	juego.camara.guinada = 0.0
	var a := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0.0, 0, -7.0), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(2.6, 0, -7.6), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(-4.6, 0, -7.0), false)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(40)
	await _foto("1_apunta")
	_comprueba("apunta con el aro", t.activa and _cuantas("Apunte") == 1)
	_toca(1, boton, false)
	await _espera(18)
	await _foto("2_sombra")
	_comprueba("mientras cae no se lanza otra", j.repertorio.en_marcha() == t and _cuantas("IdoloPalma") == 1 and is_equal_approx(a.vida, 80.0))
	await _espera(11)
	await _foto("2_baja")
	await _espera(4)
	await _foto("2_llega")
	var antes := a.vida
	for k in 20:
		if a.vida < antes:
			break
		await _espera(1)
	_comprueba("40 al de debajo y al de al lado (%.0f y %.0f)" % [a.vida, b.vida], is_equal_approx(a.vida, 40.0) and is_equal_approx(b.vida, 40.0))
	_comprueba("al que esta a 4,6 m, no (%.0f)" % c.vida, is_equal_approx(c.vida, 80.0))
	await _espera(3)
	await _foto("3_aplasta")
	await _espera(10)
	_comprueba("recarga de 8 s (%.1f)" % t.recarga, t.recarga > 6.0 and t.recarga <= 8.0)
	await _espera(20)
	await _foto("3_se_deshace")
	# la huella: 4 cada medio segundo
	b.global_position = Vector3(6.0, 0, -7.6)
	b.empuje = Vector3.ZERO
	a.vida = 80.0
	await _espera(30)
	await _foto("4_huella")
	var v0 := a.vida
	await _espera(60)
	_comprueba("la huella quema 8 por segundo (%.0f)" % (v0 - a.vida), is_equal_approx(v0 - a.vida, 8.0))
	_comprueba("fuera de ella, no (%.0f)" % c.vida, is_equal_approx(c.vida, 80.0))
	await _espera(70)
	await _foto("4_huella_fria")
	await _espera(85)
	_comprueba("a los 4 s se cierra y no queda nada", _cuantas("IdoloHuella") == 0 and _cuantas("IdoloPalma") == 0 and _cuantas("IdoloMano") == 0 and _cuantas("IdoloCascotes") == 0 and _cuantas("GeodaRaja") == 0 and _libre(j))
	# un toque corto va derecho al blanco
	t.recarga = 0.0
	a.vida = 80.0
	a.empuje = Vector3.ZERO
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(60)
	_comprueba("un toque corto va derecho al blanco (%.0f)" % a.vida, a.vida <= 40.0)
	await _espera(330)
	# una barrera la para
	t.recarga = 0.0
	a.vida = 80.0
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(10)
	_toca(1, boton, true)
	await _espera(30)
	_toca(1, boton, false)
	await _espera(42)
	await _foto("5_barrera")
	await _espera(40)
	_comprueba("una barrera la rompe (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 1 and _cuantas("IdoloHuella") == 0)
	d.deshace()
	await _espera(90)
	_comprueba("y todo vuelve a su sitio", _libre(j) and _cuantas("IdoloPalma") == 0)
	# perder el foco mientras apunta
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(20)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(60)
	_comprueba("si la aplicacion pierde el foco no se queda apuntando", _cuantas("Apunte") == 0 and j.repertorio.en_marcha() == null)
	_comprueba("cambia de fruta con la huella puesta, y la camara vuelve en el acto", juego.camara.aleja > 0.0 and j.come("panal") and _libre(j))
	await _espera(330)
	_comprueba("y la huella se borra sola", _cuantas("IdoloHuella") == 0)
