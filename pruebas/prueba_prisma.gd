extends "res://pruebas/base_prueba.gd"
## Prisma: rayo mantenido que sigue al blanco, se abre en tres, lo para una barrera, dura 3,5 s y recarga en proporcion.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _libre(j: Jugador) -> bool:
	return j.repertorio.en_marcha() == null and is_nan(j.apunta) and _cuantas("GeodaPrisma") == 0


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("geoda")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaPrisma = j.repertorio.actuales()[3]
	var boton: Vector2 = juego.botonera.centro(3)
	juego.camara.guinada = 0.35
	juego.camara.cabeceo = 0.20
	# sin nadie: rayo recto de 15 m
	_toca(1, boton, true)
	await _espera(7)
	await _foto("1_nace")
	_comprueba("esta en marcha", j.repertorio.en_marcha() == t and _cuantas("GeodaPrisma") == 1)
	await _espera(30)
	await _foto("2_solo")
	_comprueba("sin nadie llega a 15 m (%.1f)" % t.prisma.alcance, is_equal_approx(t.prisma.alcance, 15.0) and t.prisma.golpeados == 0)
	_toca(2, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(1), false)
	_comprueba("y no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	_toca(1, boton, false)
	await _espera(2)
	_comprueba("recarga en proporcion (%.2f s)" % t.recarga, t.recarga > 1.0 and t.recarga < 2.0)
	await _espera(100)
	_comprueba("al soltar no queda nada", _libre(j) and _cuantas("GeodaTrozos") == 0)
	# uno solo: 3 cada 0,2 s y abanico
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -6.0), false)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(30)
	await _foto("3_abanico")
	_comprueba("alcanza a uno y se abre en abanico", t.prisma.golpeados == 1 and t.prisma._tramos.size() == 4)
	var v0 := a.vida
	await _espera(60)
	_comprueba("3 cada 0,2 s: %.1f en un segundo" % (v0 - a.vida), absf(v0 - a.vida - 15.0) < 0.1)
	# lo sigue si se mueve
	for k in 40:
		a.global_position += Vector3(0.07, 0, 0)
		await _espera(1)
	await _espera(6)
	_comprueba("sigue al blanco cuando se mueve", t.prisma.golpeados == 1 and t.prisma.blanco == a)
	_toca(1, boton, false)
	await _espera(200)
	# tres mas cerca: los rayos finos van a ellos
	t.recarga = 0.0
	a.vida = 80.0
	a.global_position = p0 + Vector3(0, 0, -5.0)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(-3.4, 0, -8.5), false)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(3.2, 0, -9.0), false)
	var d := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(0.6, 0, -10.8), false)
	var e := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -13.5), false)
	juego.seleccion.elige(a)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(36)
	await _foto("4_reparte")
	_comprueba("llega a cuatro", t.prisma.golpeados == 4)
	var vs := [a.vida, b.vida, c.vida, d.vida]
	await _espera(60)
	_comprueba("15 al primero y 7,5 a los otros (%.1f %.1f %.1f %.1f)" % [vs[0] - a.vida, vs[1] - b.vida, vs[2] - c.vida, vs[3] - d.vida], absf(vs[0] - a.vida - 15.0) < 0.1 and absf(vs[1] - b.vida - 7.5) < 0.1 and absf(vs[2] - c.vida - 7.5) < 0.1 and absf(vs[3] - d.vida - 7.5) < 0.1)
	_comprueba("al que esta a mas de 7 m no (%.0f)" % e.vida, is_equal_approx(e.vida, 80.0))
	# anda despacio y gira la camara con el mismo dedo
	var joy := Vector2(210.0, juego.botonera.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(98, 0), 4)
	await _espera(24)
	juego.camara.guinada = 1.2
	await _espera(2)
	await _foto("5_de_lado")
	juego.camara.guinada = 0.2
	_comprueba("anda a paso 0,4 (%.2f m/s)" % j.rapidez, absf(j.rapidez - Jugador.TROTA * 0.4) < 0.15)
	_toca(0, joy + Vector2(98, 0), false)
	var dura := 0
	for k in 160:
		await _espera(1)
		if not t.activa:
			dura = k
			break
	_comprueba("se corta solo a los 3,5 s y la recarga es entera (%.1f)" % t.recarga, dura > 10 and t.recarga > 6.8)
	await _espera(4)
	await _foto("6_acaba")
	_toca(1, boton, false)
	await _espera(60)
	_comprueba("y todo vuelve a su sitio", _libre(j))
	# barrera delante del blanco
	t.recarga = 0.0
	for q: Enemigo in [b, c, d, e]:
		q.global_position = Vector3(0, 0, 60)
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(0, 0, -7.0)
	juego.camara.guinada = 0.35
	var domo := Domo.new()
	domo.duenno = a
	juego.add_child(domo)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(70)
	await _foto("7_barrera")
	_comprueba("una barrera lo para (%.0f, paradas %d)" % [a.vida, domo.paradas], is_equal_approx(a.vida, 80.0) and domo.paradas >= 3)
	_toca(1, boton, false)
	domo.deshace()
	# soltar nada mas pulsar
	await _espera(60)
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	await _espera(100)
	_comprueba("soltar nada mas pulsar no rompe nada", _libre(j) and _cuantas("GeodaTrozos") == 0)
	# perder el foco lo suelta
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(20)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(20)
	_comprueba("si la aplicacion pierde el foco se apaga", _libre(j))
