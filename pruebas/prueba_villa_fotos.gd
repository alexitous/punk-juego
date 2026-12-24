extends "res://pruebas/base_prueba.gd"
## Camaras fijas por el pueblo, sin controles en pantalla, y lo que cuesta dibujarlo desde ellas. Las vistas son las de cada barrio en /root/punk-escenario
## SOLO=puerto,villa_calle elige barrios enteros o vistas sueltas


func _corre() -> void:
	juego.pon_villa()
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	for n in juego.get_children():
		if n is CanvasLayer:
			n.visible = false
	var ojo := Camera3D.new()
	ojo.near = 0.08
	ojo.far = juego.jugador.camara.lente.far
	juego.add_child(ojo)
	ojo.current = true
	juego.jugador.global_position = Vector3(1.6, 0.0, -19.5)
	juego.jugador.reset_physics_interpolation()
	var solo := OS.get_environment("SOLO").split(",", false)
	var vistas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pruebas/vistas.json"))
	for b: String in vistas:
		for n: String in vistas[b]:
			var nombre := "%s_%s" % [b, n]
			if not solo.is_empty() and not b in solo and not nombre in solo:
				continue
			var v: Array = vistas[b][n]
			juego.jugador.visible = false
			ojo.fov = v[2]
			ojo.look_at_from_position(Vector3(v[0][0], v[0][1], v[0][2]), Vector3(v[1][0], v[1][1], v[1][2]))
			await _espera(3)
			await _foto(nombre)
			print("VISTA %s: %d triangulos, %d dibujos" % [nombre, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	_comprueba("las vistas salen", true)
