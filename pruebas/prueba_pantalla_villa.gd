extends "res://pruebas/base_prueba.gd"
## Los talentos dentro del pueblo, como los ve quien juega: el boton y las barras con su puntuacion, el aviso de subir de nivel en plena pelea, el selector
## con cuatro posturas, el sable y el fusil en la mano y la pantalla encima. pruebas/corre.sh pantalla_villa <carpeta> 780x1688 (o 1600x720)

var j: Jugador


func _corre() -> void:
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_villa_%d.json" % OS.get_process_id()
	Partida.borra()
	juego.empieza_carrera()
	j = juego.jugador
	j.progreso.guarda = false
	j.global_position = Vector3(0.0, 0.0, -10.0)
	j.rumbo = PI
	j.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	await _espera(20)
	for i in 3:
		var m: Marine = juego._marine(["sable", "fusil", "sable"][i], Vector3(1.9 * (i - 1), 0, -15.5 - 0.8 * (i % 2)))
		m.pelea = false
		m.rumbo = 0.0
	await _espera(50)
	await _foto("1_pueblo")
	# sube de nivel pegandose con ellos
	for m: Marine in juego.bots:
		m.pelea = true
	await _espera(70)
	j.progreso.suma(Experiencia.pide(1) + 3.0)
	await _espera(26)
	var b: BotonTalentos = juego.talentos_boton
	_comprueba("sube al nivel %d peleando y sale el aviso" % j.progreso.talentos.nivel, j.progreso.talentos.nivel == 2 and b._aviso.visible and not get_tree().paused)
	await _foto("2_nivel")
	for m: Marine in juego.bots:
		m.pelea = false
	await _espera(200)
	# a media partida, con las dos armas
	var t := j.progreso.talentos
	t.nivel = 45
	t.rehace()
	t.sigue_plan(["sable", "fusil", "pulso", "hueso", "embestida", "afilar", "muneca", "ligera", "compas", "quite", "puntilla", "remolino", "nudillos"], 40)
	j.vida = j.vida_maxima
	await _espera(5)
	for par: Array in [["espada", "3_espada"], ["fusil", "4_fusil"]]:
		for i in j.repertorio.modos():
			j.repertorio.cambia(i)
			if j.repertorio.postura() == par[0]:
				break
		await _espera(25)
		if par[0] == "fusil":
			juego.botonera._pulsa(0)
			await _espera(22)
			juego.botonera._suelta(0)
		await _foto(par[1])
		await _espera(120)
	_comprueba("con las dos armas el selector tiene cuatro posturas", j.repertorio.modos().size() == 4)
	# la pantalla, encima del pueblo y con el juego parado
	juego.talentos_pantalla.abre()
	await _espera(4)
	juego.talentos_pantalla._toca(["rama", Ramas.TODAS.find(RamaEspadas)])
	await _espera(3)
	_comprueba("la pantalla se abre y el juego se para", get_tree().paused)
	await _foto("5_pantalla")
	juego.talentos_pantalla.cierra()
	Partida.borra()
	Partida.archivo = "user://partida.json"
