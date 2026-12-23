extends "res://pruebas/base_prueba.gd"
## Jaque mate: tablero de 10 m bajo el rival, que se mueve al 40 %; alfil 10, torre 10 y dama 36, una tras otra sobre su casilla.


func _cuantas(clase: String) -> int:
	return juego.find_children("*", clase, true, false).size()


func _nada() -> bool:
	return _cuantas("GambitoJaque") == 0 and _cuantas("GambitoPieza") == 0 and _cuantas("GambitoCasillas") == 0 and _cuantas("GambitoTrozos") == 0


func _corre() -> void:
	var j: Jugador = juego.jugador
	await _come("gambito")
	await _espera(20)
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(0, 0, 60)
	var t: TecnicaJaque = j.repertorio.actuales()[4]
	var boton: Vector2 = juego.botonera.centro(4)
	juego.camara.guinada = 0.0
	juego.camara.cabeceo = 0.32
	var p0 := j.global_position
	var a := _enemigo(Enemigo.Tipo.PEGADOR, p0 + Vector3(0.0, 0, -7.0), false)
	var fuera := _enemigo(Enemigo.Tipo.LANZADOR, p0 + Vector3(-7.4, 0, -7.0), false)
	a.vida_maxima = 200.0
	a.vida = 200.0
	await _espera(15)
	_toca(1, boton, true)
	await _espera(1)
	_toca(1, boton, false)
	_comprueba("en marcha, y soltar enseguida no lo corta", j.repertorio.en_marcha() == t)
	_toca(2, juego.botonera.centro(0), true)
	await _espera(2)
	_toca(2, juego.botonera.centro(0), false)
	_comprueba("no se lanza otra a la vez", j.repertorio.en_marcha() == t)
	await _espera(20)
	await _foto("1_se_abre")
	await _espera(10)
	var g: GambitoJaque = juego.find_children("*", "GambitoJaque", true, false)[0]
	_comprueba("tablero de %d casillas y %.0f m" % [g._casillas.multimesh.instance_count, GambitoJaque.LADO * GambitoJaque.FILAS], g._casillas.multimesh.instance_count == 64 and is_equal_approx(GambitoJaque.LADO * GambitoJaque.FILAS, 10.0))
	_comprueba("frena al que esta dentro (%.2f) y no al de fuera (%.2f)" % [a.freno(), fuera.freno()], is_equal_approx(a.freno(), 0.4) and fuera.freno() == 1.0)
	var vidas := []
	var cuando := []
	var ultima := a.vida
	var fotos := {"2_alfil_viene": 0.68, "3_alfil": 0.84, "4_torre_viene": 1.28, "5_torre": 1.44, "6_dama_viene": 2.12, "7_dama": 2.26, "8_mate": 2.75, "9_se_hunde": 3.22}
	var libre := -1.0
	for k in 260:
		await _espera(1)
		if not is_instance_valid(g):
			break
		if j.repertorio.en_marcha() == null and libre < 0.0:
			libre = g._t
		for f: String in fotos.keys():
			if g._t >= fotos[f]:
				fotos.erase(f)
				await _foto(f)
		if a.vida < ultima - 0.5:
			vidas.append(roundi(ultima - a.vida))
			cuando.append(snappedf(g._t, 0.01))
			ultima = a.vida
	_comprueba("caen tres: %s a los %s s" % [vidas, cuando], vidas == [10, 10, 36])
	_comprueba("el queda libre mientras tanto (a los %.2f s)" % libre, libre > 0.0 and libre < 0.7 and is_nan(j.apunta))
	_comprueba("fuera del tablero nada (%.0f)" % fuera.vida, is_equal_approx(fuera.vida, 80.0))
	_comprueba("recarga 16 s (%.1f)" % t.recarga, t.recarga > 11.0 and t.recarga < 14.0)
	await _espera(60)
	_comprueba("no queda nada, ni freno, ni la camara apartada", _nada() and a.freno() == 1.0 and j.camara.aleja == 0.0 and j.camara.lado == 0.0)
	# si anda, lo siguen: va de lado al 40 %
	t.recarga = 0.0
	a.vida = 200.0
	a.global_position = p0 + Vector3(0.0, 0, -7.0)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	for k in 190:
		await _espera(1)
		if a._hace != Enemigo.Hace.AGUANTA:
			a.global_position.x += 4.6 * a.freno() / 60.0
	_comprueba("a uno que anda de lado tambien le dan las tres (%.0f)" % (200.0 - a.vida), is_equal_approx(a.vida, 144.0))
	# con el tablero abierto se lanza otra: la camara queda para la otra y al acabar vuelve a su sitio
	await _espera(80)
	t.recarga = 0.0
	a.global_position = p0 + Vector3(0.0, 0, -4.0)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(45)
	_comprueba("mientras caen, la camara se aparta (%.2f)" % j.camara.lado, j.camara.lado > 0.5 and j.repertorio.en_marcha() == null)
	_toca(1, juego.botonera.centro(1), true)
	await _espera(2)
	_toca(1, juego.botonera.centro(1), false)
	await _espera(3)
	_comprueba("y la suelta si lanza otra (%.2f, %.1f)" % [j.camara.lado, j.camara.aleja], j.camara.lado == 0.0 and j.camara.aleja == TecnicaAlfil.ALEJA)
	await _espera(200)
	j.global_position = p0
	j.reset_physics_interpolation()
	# barrera
	t.recarga = 0.0
	a.vida = 200.0
	a.global_position = p0 + Vector3(0.0, 0, -7.0)
	var d := Domo.new()
	d.duenno = a
	juego.add_child(d)
	await _espera(20)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(190)
	_comprueba("un domo para las tres (%.0f, paradas %d)" % [a.vida, d.paradas], is_equal_approx(a.vida, 200.0) and d.paradas >= 3)
	d.deshace()
	await _espera(100)
	_comprueba("no queda nada", _nada())
	# el rival desaparece a medias, y cambiar de fruta con el tablero abierto
	t.recarga = 0.0
	await _espera(5)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(60)
	juego.enemigos.erase(a)
	a.queue_free()
	await _come("panal")
	await _espera(240)
	_comprueba("sin rival y con otra fruta, acaba igual y se borra", _nada() and is_nan(j.apunta) and j.camara.aleja == 0.0)
	# sin nadie: al frente
	await _come("gambito")
	await _espera(5)
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	await _espera(40)
	var gs := juego.find_children("*", "GambitoJaque", true, false)
	_comprueba("sin nadie se abre delante", gs.size() == 1 and gs[0].global_position.z < j.global_position.z - 4.0)
	await _espera(240)
	_comprueba("y se borra", _nada())
