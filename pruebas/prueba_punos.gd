extends "res://pruebas/base_prueba.gd"
## Puños: guanteletes con el primer toque, tres golpes encadenados, el tercero eleva y saca puas; se rompen solos y una barrera los para.


func _pulsa_corto(cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(0), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(0), false)


func _guantes(j: Jugador) -> int:
	return int(j.transforma.arma("hand_l") != null) + int(j.transforma.arma("hand_r") != null)


## La mano que va mas adelantada
func _delante(j: Jugador) -> String:
	var esq := j.transforma.get_skeleton()
	var x := {}
	for h in ["hand_l", "hand_r"]:
		x[h] = (esq.get_bone_global_pose(esq.find_bone(h)).origin).z
	return "hand_l" if x["hand_l"] > x["hand_r"] else "hand_r"


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("geoda")
	await _espera(30)
	for e: Enemigo in juego.enemigos:
		e.despierto = true     # si no, el primer toque despertaria tambien a los de la prueba
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	_comprueba("cinco habilidades, la primera Puños", j.repertorio.actuales().size() == 5 and j.repertorio.actuales()[0].nombre == "Puños")
	var t: TecnicaPunos = j.repertorio.actuales()[0]
	var frente := Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + frente * 2.1, false)
	var atras := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position - frente * 2.6, false)
	juego.camara.guinada = j.rumbo + PI * 0.5 + 0.45
	juego.camara.cabeceo = 0.12
	await _espera(20)
	# primer golpe
	await _pulsa_corto()
	await _espera(3)
	await _foto("1_guanteletes")
	_comprueba("las dos manos llevan guantelete", _guantes(j) == 2)
	_comprueba("mientras pega no se lanza otra", j.repertorio.en_marcha() == t)
	await _espera(7)
	await _foto("2_golpe1")
	_comprueba("el primero hace 10 (%.0f)" % a.vida, is_equal_approx(a.vida, 70.0))
	_comprueba("pega la mano que se adelanta", _delante(j) == "hand_l")
	# encadena
	await _pulsa_corto()
	await _espera(23)
	await _foto("3_golpe2")
	_comprueba("el segundo hace 10 (%.0f)" % a.vida, is_equal_approx(a.vida, 60.0))
	_comprueba("y la otra en el segundo", _delante(j) == "hand_r")
	juego.camara.guinada = j.rumbo + PI + 0.35
	juego.camara.cabeceo = 0.22
	await _pulsa_corto()
	var alto := 0.0
	var salio := false
	for k in 60:
		await _espera(1)
		alto = maxf(alto, a.global_position.y)
		if a.vida < 50.0 and not salio:
			salio = true
			await _espera(2)
			await _foto("4_gancho")
			await _espera(6)
			await _foto("5_puas")
	_comprueba("el tercero hace 20 y eleva (%.0f, sube %.2f m)" % [a.vida, alto], is_equal_approx(a.vida, 40.0) and alto > 0.4)
	_comprueba("al de detras no le toca", is_equal_approx(atras.vida, 80.0))
	_comprueba("entre golpes se queda libre", j.repertorio.en_marcha() == null)
	# se rompen a 1,5 s del ultimo toque
	_comprueba("los guanteletes siguen puestos", _guantes(j) == 2)
	await _espera(24)
	var roto := -1
	for k in 60:
		await _espera(1)
		if _guantes(j) == 0 or not (j.transforma.arma("hand_l") as Node3D).visible:
			roto = k
			break
	await _espera(5)
	await _foto("6_se_rompen")
	_comprueba("se rompen solos", roto >= 0)
	await _espera(80)
	_comprueba("no queda nada puesto", _guantes(j) == 0 and juego.find_children("*", "GeodaTrozos", true, false).is_empty() and juego.find_children("*", "GeodaPuas", true, false).is_empty() and juego.find_children("*", "GeodaRamillete", true, false).is_empty() and juego.find_children("*", "GeodaGuantes", true, false).is_empty())
	# alcance: a 4 m no llega
	a.vida = 80.0
	a.global_position = j.global_position + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * 4.2
	atras.global_position = Vector3(0, 0, 60)
	atras.tempo = 0.0
	await _espera(60)
	await _pulsa_corto()
	await _espera(40)
	_comprueba("a 4 m no llega (%.0f)" % a.vida, is_equal_approx(a.vida, 80.0))
	# una barrera lo para
	await _espera(60)
	var d := Domo.new()
	d.duenno = a
	a.global_position = j.global_position + Vector3(sin(j.rumbo), 0.0, cos(j.rumbo)) * 3.0
	juego.add_child(d)
	await _espera(20)
	for k in 3:
		await _pulsa_corto()
		await _espera(24)
	await _foto("7_barrera")
	_comprueba("una barrera los para (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 80.0) and d.paradas >= 2)
	d.deshace()
	await _espera(40)
	# cambiar de fruta con los guanteletes puestos no los deja pegados
	await _pulsa_corto(1)
	await _espera(45)
	_comprueba("puede cambiar de fruta", j.come("panal"))
	await _espera(130)
	_comprueba("y los guanteletes se van", _guantes(j) == 0)
