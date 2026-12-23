extends "res://pruebas/base_prueba.gd"
## Plegaria: las manos se cierran y no entra nada (golpes, disparos, cosas del cielo) mientras se mantiene, tres segundos como mucho; al abrirse, 18 en 5 m.

const PULSA := 2


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _libre(j: Jugador) -> bool:
	return j.repertorio.en_marcha() == null and j._aire_meta == 0.0 and j._postura_meta == 0.0 and juego.camara.aleja == 0.0 and _cuantas("IdoloCapilla") == 0 and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty()


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("idolo")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaPlegaria = j.repertorio.actuales()[PULSA]
	var boton: Vector2 = juego.botonera.centro(PULSA)
	juego.camara.guinada = 0.0
	# un pegador y un lanzador de verdad, que atacan sin parar
	var a := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0.6, 0, -2.4))
	var b := _enemigo(Enemigo.Tipo.LANZADOR, Vector3(-2.6, 0, -7.0))
	_toca(1, boton, true)
	await _espera(5)
	await _foto("1_se_cierran")
	_comprueba("protege desde el primer momento", t.activa and _cuantas("IdoloCapilla") == 1 and t.capilla.bloquea())
	await _espera(15)
	await _foto("2_cerradas")
	var v0 := j.vida
	var cerca := INF
	var p0 := j.global_position
	_toca(0, Vector2(210.0, juego.botonera.size.y - 200.0), true)
	await _mueve(0, Vector2(210.0, juego.botonera.size.y - 200.0), Vector2(210.0, juego.botonera.size.y - 320.0), 4)
	for k in 110:
		await _espera(1)
		cerca = minf(cerca, a.global_position.distance_to(j.global_position))
	await _foto("2_aguanta")
	_comprueba("en dos segundos no le hacen nada (pierde %.0f, paradas %d) ni se le acercan (%.2f m)" % [v0 - j.vida, t.capilla.paradas, cerca], j.vida >= v0 and t.capilla.paradas >= 2 and cerca > 2.0)
	_comprueba("rezando no se mueve del sitio", j.global_position.distance_to(p0) < 0.05)
	_toca(0, Vector2(210.0, juego.botonera.size.y - 320.0), false)
	_comprueba("lo que cae del cielo tampoco entra", Barrera.detiene(get_tree(), j.global_position + Vector3.UP * 4.4, j.global_position + Vector3.UP * 3.2, 0.3, a) == t.capilla)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("y no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	a.despierto = false
	b.despierto = false
	a.global_position = j.global_position + Vector3(1.5, 0, -2.6)
	b.global_position = j.global_position + Vector3(-2.4, 0, -4.0)
	var c := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0.0, 0, -6.2), false)
	a.vida = 80.0
	b.vida = 80.0
	await _espera(5)
	_toca(1, boton, false)
	await _espera(7)
	await _foto("3_se_abren")
	await _espera(5)
	await _foto("3_onda")
	await _espera(6)
	await _foto("3_se_deshacen")
	_comprueba("la onda hace 18 en 5 m (%.0f y %.0f)" % [a.vida, b.vida], is_equal_approx(a.vida, 62.0) and is_equal_approx(b.vida, 62.0))
	_comprueba("al que esta a 6 m, no (%.0f)" % c.vida, is_equal_approx(c.vida, 80.0))
	_comprueba("recarga en proporcion (%.1f s)" % t.recarga, t.recarga > 5.5 and t.recarga < 10.0)
	await _espera(20)
	_comprueba("los empuja (%.1f m)" % a.global_position.distance_to(j.global_position), a.global_position.distance_to(j.global_position) > 4.2)
	await _espera(60)
	_comprueba("y no queda nada", _libre(j) and _cuantas("IdoloMano") == 0)
	# se abre sola a los tres segundos
	t.recarga = 0.0
	_toca(1, boton, true)
	var dura := 0
	for k in 260:
		await _espera(1)
		if t._abre >= 0.0:
			dura = k + 1
			break
	_comprueba("se abre sola a los %.2f s y la recarga es entera (%.1f)" % [dura / 60.0, t.recarga], absi(dura - 180) <= 3 and t.recarga > 9.9)
	_toca(1, boton, false)
	await _espera(90)
	_comprueba("y todo vuelve a su sitio", _libre(j))
	# soltar nada mas pulsar: llegan a cerrarse y se abren
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	await _espera(10)
	_comprueba("soltar enseguida: aun asi se cierran", is_instance_valid(t.capilla) and t.capilla.bloquea())
	await _espera(100)
	_comprueba("y luego se abren y no dejan nada (recarga %.1f)" % t.recarga, _libre(j))
	# perder el foco
	t.recarga = 0.0
	_toca(1, boton, true)
	await _espera(40)
	juego.botonera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(90)
	_comprueba("si la aplicacion pierde el foco se abre", _libre(j))
	_comprueba("cambia de fruta y no queda ninguna barrera", j.come("panal") and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
