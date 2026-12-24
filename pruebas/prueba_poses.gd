extends "res://pruebas/base_prueba.gd"
## Fotos de las posturas de los marines con cada arma, desde cuatro lados. QUE=fusil|sable

var _cam: Camera3D


func _mira(c: Vector3, azimut: float, alto: float, sube := 0.10) -> void:
	_cam.fov = 24.0
	var r := alto * 0.5 / tan(deg_to_rad(12.0))
	var a := deg_to_rad(azimut)
	_cam.global_position = c + Vector3(sin(a) * r, r * sube, cos(a) * r)
	_cam.look_at(c)
	_cam.current = true


func _avanza(m: Marine, n: int) -> void:
	for k in n:
		m._anima(1.0 / 60.0)
		await get_tree().process_frame


func _lados(nombre: String) -> void:
	for a: Array in [["a", 15.0], ["b", 75.0], ["c", -60.0], ["d", 200.0]]:
		_mira(Vector3(0, 1.08, 0), a[1], 2.05)
		await _foto("%s_%s" % [nombre, a[0]])


func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	juego.jugador.global_position = Vector3(0, 0, 60)
	juego.camara.set_process(false)
	juego.entrada.get_parent().visible = false
	_cam = Camera3D.new()
	juego.add_child(_cam)
	var que := OS.get_environment("QUE") if OS.get_environment("QUE") != "" else "fusil"
	var m: Marine = juego._marine(que, Vector3.ZERO)
	m.pelea = false
	await _espera(50)
	m.set_physics_process(false)
	m.rotation.y = 0.0
	await _avanza(m, 40)
	if que == "fusil":
		await _lados("porta")
		m.encarado = true
		await _avanza(m, 40)
		await _lados("apunta")
		m.encarado = false
		m.gesto("fusil_cerrojo")
		await _avanza(m, 10)
		await _lados("cerrojo1")
		await _avanza(m, 20)
		await _lados("cerrojo2")
		await _avanza(m, 80)
		m.gesto("fusil_culatazo")
		await _avanza(m, 9)
		await _lados("culatazo1")
		await _avanza(m, 9)
		await _lados("culatazo2")
	else:
		await _lados("lleva")
		m.postura(true, 0.0, "sable/sable_guardia")
		await _avanza(m, 40)
		await _lados("guardia")
		m.postura(false)
		await _avanza(m, 40)
		for par: Array in [["tajo1", 12], ["tajo1", 22], ["tajo2", 20], ["tajo3", 30], ["tajo3", 36], ["carga", 10], ["carga", 25], ["carga", 40]]:
			m.gesto(par[0])
			await _avanza(m, par[1])
			await _lados("%s_%d" % [par[0], par[1]])
			m.deja_gesto(par[0])
			await _avanza(m, 60)
