extends "res://pruebas/base_prueba.gd"
## Las figuras de Pliego de cerca, desde varios lados y a medio plegar. Solo para mirarlas: pruebas/corre.sh pliego_estudio <carpeta>

var _aparte := Camera3D.new()


func _mira(nombre: String, centro: Vector3, az: float, alto: float, lejos: float, lente := 32.0) -> void:
	_aparte.fov = lente
	var a := deg_to_rad(az)
	_aparte.global_position = centro + Vector3(sin(a) * lejos, alto, cos(a) * lejos)
	_aparte.look_at(centro)
	_aparte.current = true
	await _foto(nombre)


func _corre() -> void:
	juego.add_child(_aparte)
	juego.entrada.get_parent().visible = false
	for e: Enemigo in juego.enemigos:
		e.global_position = Vector3(0, 0, 90)
	juego.jugador.global_position = Vector3(3.2, 0, 0)
	await _espera(5)
	var solo := OS.get_environment("SOLO")
	for f: Array in [["tigre", PliegoFiguras.tigre(), {"partes": 13, "ejes": PliegoFiguras.EJES_TIGRE, "giros": _quietas(13)}, Vector3(0, 1.4, 0.2), 9.5],
			["grulla", PliegoFiguras.grulla(), {"partes": 6, "ejes": PliegoFiguras.EJES_GRULLA, "giros": _quietas(6), "usa_reves": 1.0}, Vector3(0, 1.4, 0), 7.0],
			["caja", PliegoFiguras.caja(), {}, Vector3(0, 0.6, 0), 5.0],
			["abanico", PliegoFiguras.abanico(), {"abre": Vector2(-PI * 0.5, PI * 0.5), "usa_reves": 1.0}, Vector3(0, 1.4, 0.8), 8.0],
			["avion", PliegoFiguras.avion(), {"usa_reves": 1.0}, Vector3(0, 1.4, 0), 3.0],
			["bola", PliegoFiguras.bola(), {}, Vector3(0, 1.4, 0), 6.0],
			["pliego", PliegoFiguras.pliego(), {}, Vector3(0, 0.1, 0), 3.0]]:
		if solo != "" and f[0] != solo:
			continue
		var q := PliegoPapel.pintura(f[2])
		var m := PliegoPapel.pieza(f[1], q)
		m.position = Vector3(0, 1.2 if f[0] in ["grulla", "abanico", "avion", "bola"] else 0.0, 0)
		juego.add_child(m)
		for az: int in [35, 90, 160, -120]:
			await _mira("%s_%d" % [f[0], az], f[3], az, 1.2 if f[0] != "abanico" else 2.4, f[4])
		if f[0] != "abanico":
			for k: int in [0, 25, 50, 75]:
				q.set_shader_parameter("pliega", k / 100.0)
				await _mira("%s_pliega%d" % [f[0], k], f[3], 50, 2.6, f[4])
		if f[0] == "tigre":
			q.set_shader_parameter("pliega", 1.0)
			for k: int in [30, 60, 100]:
				q.set_shader_parameter("desinfla", k / 100.0)
				await _mira("%s_desinfla%d" % [f[0], k], f[3], 50, 2.6, f[4])
		m.queue_free()


func _quietas(n: int) -> Array:
	var g := []
	for i in n:
		g.append(Vector4(0, 0, 0, 1))
	return g
