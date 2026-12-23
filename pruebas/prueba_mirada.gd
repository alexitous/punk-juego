extends "res://pruebas/base_prueba.gd"
## Mirada: la mascara abre los ojos y dos chorros barren el suelo hacia donde se mira: 6 por toque, 60 como mucho; una barrera los para; 2,5 s como mucho.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _libre(j: Jugador) -> bool:
	return j.repertorio.en_marcha() == null and is_nan(j.apunta) and j._postura_meta == 0.0 and juego.camara.aleja == 0.0 and juego.camara.lado == 0.0 and _cuantas("IdoloMirada") == 0 and _cuantas("IdoloMascara") == 0


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("idolo")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaMirada = j.repertorio.actuales()[3]
	var boton: Vector2 = juego.botonera.centro(3)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.20
	# sin nadie: mira a mitad de la pantalla
	_toca(1, boton, true)
	await _espera(14)
	await _foto("1_asoma")
	_comprueba("esta en marcha y todavia no quema", j.repertorio.en_marcha() == t and _cuantas("IdoloMirada") == 1 and t.mirada._sitios.is_empty())
	await _espera(14)
	await _foto("1_abre_los_ojos")
	await _espera(28)
	await _foto("2_barre")
	var d := t.mirada.punto - j.global_position
	_comprueba("sin nadie barre al frente, a %.1f m" % d.length(), d.length() > 3.0 and d.length() < 14.0 and d.normalized().dot(Vector3(0, 0, -1)) > 0.97)
	# gira la camara con el mismo dedo: la mancha va detras
	juego.camara.guinada = 0.7
	await _espera(30)
	await _foto("2_gira")
	d = t.mirada.punto - j.global_position
	_comprueba("sigue a la camara (%.2f)" % atan2(-d.x, -d.z), absf(wrapf(atan2(-d.x, -d.z) - 0.7, -PI, PI)) < 0.08)
	_toca(1, boton, false)
	await _espera(4)
	await _foto("3_se_deshace")
	_comprueba("recarga en proporcion (%.1f s)" % t.recarga, t.recarga >= 3.0 and t.recarga < 12.0)
	await _espera(110)
	_comprueba("al soltar no queda nada", _libre(j))
	# a uno: 6 por toque hasta 60
	juego.camara.guinada = 0.0
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0.0, 0, -6.5), false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + Vector3(3.6, 0, -6.5), false)
	juego.seleccion.elige(a)
	await _espera(20)
	t.recarga = 0.0
	_toca(1, boton, true)
	var minimo := 0.0
	var vio := a.vida
	var ticos := 0
	for k in 175:
		await _espera(1)
		if a.vida < vio - 0.01:
			ticos += 1
			minimo = maxf(minimo, vio - a.vida)
			vio = a.vida
		if k == 70:
			await _foto("4_quema")
	_comprueba("6 por toque y 60 como mucho (%d toques de %.0f, le quedan %.0f)" % [ticos, minimo, a.vida], is_equal_approx(minimo, 6.0) and a.vida >= 20.0 - 0.01 and a.vida <= 38.0)
	_comprueba("al que esta a 3,6 m de la mancha no (%.0f)" % b.vida, is_equal_approx(b.vida, 80.0))
	_comprueba("se corta sola y la recarga es entera (%.1f)" % t.recarga, not t.activa and t.recarga > 11.0)
	_toca(1, boton, false)
	await _espera(110)
	_comprueba("y todo vuelve a su sitio", _libre(j))
	# una barrera la para
	t.recarga = 0.0
	a.vida = 80.0
	a.empuje = Vector3.ZERO
	a.global_position = j.global_position + Vector3(0, 0, -7.0)
	var domo := Domo.new()
	domo.duenno = a
	juego.add_child(domo)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(100)
	await _foto("5_barrera")
	_comprueba("una barrera la para (%.0f, paradas %d)" % [a.vida, domo.paradas], is_equal_approx(a.vida, 80.0) and domo.paradas >= 3)
	_toca(1, boton, false)
	domo.deshace()
	await _espera(120)
	# soltar nada mas pulsar y perder el foco
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	await _espera(110)
	_comprueba("soltar nada mas pulsar no rompe nada", _libre(j))
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(50)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(110)
	_comprueba("si la aplicacion pierde el foco se apaga", _libre(j))
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(50)
	_toca(1, boton, false)
	await _espera(2)
	_comprueba("cambia de fruta nada mas soltar", j.come("panal"))
	await _espera(110)
	_comprueba("y la mascara se va", _libre(j))
