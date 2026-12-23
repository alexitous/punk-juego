extends "res://pruebas/base_prueba.gd"
## Manotazo: derecha, izquierda y los dos punos; 14, 14 y 22; alcanza a 5 m y barre a varios, no a los de detras; una barrera lo para y no deja nada.


func _pulsa_corto(cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(0), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(0), false)


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("idolo")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true     # si no, el primer toque despertaria tambien a los de la prueba
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	_comprueba("cinco habilidades, la primera Manotazo", j.repertorio.actuales().size() == 5 and j.repertorio.actuales()[0].nombre == "Manotazo")
	var t: TecnicaManotazo = j.repertorio.actuales()[0]
	var frente := Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))
	var lado := frente.cross(Vector3.UP)
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + frente * 2.9, false)
	var b := _enemigo(Enemigo.Tipo.LANZADOR, j.global_position + frente * 3.4 + lado * 2.6, false)
	var atras := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position - frente * 2.4 - lado * 2.6, false)   # justo detras saldria en mitad de la pantalla y seria el blanco
	juego.camara.guinada = j.rumbo + PI
	await _espera(20)
	# mano derecha
	await _pulsa_corto()
	await _espera(4)
	await _foto("1_derecha_sale")
	_comprueba("mientras pega no se lanza otra", j.repertorio.en_marcha() == t and _cuantas("IdoloManotazo") == 1)
	await _espera(7)
	await _foto("1_derecha_barre")
	await _espera(2)
	await _foto("1_derecha_da")
	await _espera(6)
	await _foto("1_derecha_sigue")
	_comprueba("la derecha hace 14 a los dos que tiene delante (%.0f y %.0f)" % [a.vida, b.vida], is_equal_approx(a.vida, 66.0) and is_equal_approx(b.vida, 66.0))
	# mano izquierda, encadenada
	await _pulsa_corto()
	await _espera(18)
	await _foto("2_izquierda_da")
	await _espera(8)
	_comprueba("la izquierda, otros 14 (%.0f)" % a.vida, is_equal_approx(a.vida, 52.0))
	a.global_position = j.global_position + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * 3.0
	a.empuje = Vector3.ZERO
	a.reset_physics_interpolation()
	await _pulsa_corto()
	await _espera(8)
	await _foto("3_punos_suben")
	await _espera(11)
	await _foto("3_punos_altos")
	var alto := 0.0
	for k in 60:
		await _espera(1)
		alto = maxf(alto, a.global_position.y)
		if k == 6:
			await _foto("3_punos_caen")
		if k == 11:
			await _foto("3_punos_dan")
		if k == 24:
			await _foto("3_punos_se_rompen")
	_comprueba("los dos punos, 22 y lo levantan (%.0f, sube %.2f m)" % [a.vida, alto], is_equal_approx(a.vida, 30.0) and alto > 0.3)
	_comprueba("al de detras no le toca", is_equal_approx(atras.vida, 80.0))
	_comprueba("entre golpes se queda libre", j.repertorio.en_marcha() == null)
	await _espera(90)
	_comprueba("no queda nada puesto y la camara vuelve", _cuantas("IdoloManotazo") == 0 and _cuantas("IdoloCascotes") == 0 and _cuantas("GeodaRaja") == 0 and juego.camara.aleja == 0.0)
	# alcance
	b.global_position = Vector3(0, 0, 60)
	atras.global_position = Vector3(0, 0, 60)
	atras.tempo = 0.0
	b.tempo = 0.0
	for par: Array in [[4.9, true], [6.0, false]]:
		a.vida = 80.0
		a.empuje = Vector3.ZERO
		a.global_position = j.global_position + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * par[0]
		await _espera(50)
		await _pulsa_corto()
		await _espera(45)
		_comprueba("a %.1f m %s (%.0f)" % [par[0], "llega" if par[1] else "no llega", a.vida], (a.vida < 80.0) == par[1])
	# una barrera lo para
	a.vida = 80.0
	a.empuje = Vector3.ZERO
	a.global_position = j.global_position + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * 3.2
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(60)
	for k in 3:
		await _pulsa_corto()
		await _espera(14)
		if k == 0:
			await _foto("4_barrera")
		await _espera(28)
	_comprueba("una barrera lo para (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 2)
	d.deshace()
	await _espera(60)
	# cambiar de fruta con la camara aun retirada
	await _pulsa_corto(1)
	for k in 90:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	_comprueba("cambia de fruta nada mas acabar y la camara vuelve", j.come("panal") and juego.camara.aleja == 0.0)
	await _espera(90)
	_comprueba("y las manos se van", _cuantas("IdoloManotazo") == 0)
