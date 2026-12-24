extends "res://pruebas/base_prueba.gd"
## Los efectos se dibujan una vez, diminutos y delante de la camara, para compilar sus sombreadores (`_calienta`). No se tienen que ver:
## se prepara cada fruta en plena partida y se mira cuadro a cuadro si algo aparece grande. Hay que pasarla con --fixed-fps 37 y con 100:
## a 60 los cuadros van al compas de la fisica y la interpolacion no se nota. Aqui se fuerza cambiando `Engine.physics_ticks_per_second`

const PASOS := [23, 41, 97]       ## fisicas por segundo, para que cada cuadro caiga en un punto distinto entre dos pasos
const CUADROS := 7


func _mira() -> Image:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var f := get_viewport().get_texture().get_image()
	f.convert(Image.FORMAT_RGB8)
	return f


## Parte de la pantalla que cambia mucho entre dos fotos
func _cambia(a: Image, b: Image) -> float:
	var x := a.get_data()
	var y := b.get_data()
	var n := 0
	var t := 0
	for i in range(0, x.size() - 2, 3 * 7):
		t += 1
		if absi(x[i] - y[i]) + absi(x[i + 1] - y[i + 1]) + absi(x[i + 2] - y[i + 2]) > 60:
			n += 1
	return float(n) / t


func _corre() -> void:
	if DisplayServer.get_name() == "headless":
		_comprueba("solo vale con dibujo: pruebas/corre.sh tibia", false)
		return
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	juego.jugador.visible = false
	juego.jugador.global_position = Vector3(6.0, 0.0, 9.0)       # lejos del origen del mundo, donde aparece lo que esta mal puesto
	await _espera(60)
	var malas := []
	var peor := 0.0
	for id: String in _frutas():
		for p: int in PASOS:
			Engine.physics_ticks_per_second = p
			juego._tibias.erase(id)
			var r := Repertorio.new()
			r.come(id)
			var antes := await _mira()
			juego._calienta(id, r.fruta)
			for k in CUADROS:
				var foto := await _mira()
				var c := _cambia(antes, foto)
				peor = maxf(peor, c)
				if c > 0.002:
					malas.append("%s a %d, cuadro %d: %.1f %%" % [id, p, k, c * 100.0])
					foto.save_png("%s/%s_%d_%d.png" % [_dir, id, p, k])
			RenderingServer.render_loop_enabled = false
			Engine.physics_ticks_per_second = 60
			await _espera(12)
	for m: String in malas:
		print("SE VE ", m)
	_comprueba("%d preparaciones y no se ve nada (la peor, el %.2f %% de la pantalla)" % [_frutas().size() * PASOS.size(), peor * 100.0], malas.is_empty())
	# y se dibuja de verdad: si no, los sombreadores se compilarian en plena pelea. Tambien con la camara recortada por una pared
	var secas := []
	var otras := 0
	var sol := juego.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
	get_viewport().scaling_3d_scale = 0.6
	for id: String in _frutas():
		juego.camara.lente.near = 2.1
		juego._tibias.erase(id)
		var r := Repertorio.new()
		r.come(id)
		var ya := juego.get_children()
		juego._calienta(id, r.fruta)
		var dibujos := 0
		for n in juego.get_children():
			if n is SubViewport and n not in ya:
				otras += int(is_equal_approx((n as SubViewport).scaling_3d_scale, 1.0) != is_equal_approx(get_viewport().scaling_3d_scale, 1.0) or sol.layers & (n as SubViewport).get_camera_3d().cull_mask == 0)
				RenderingServer.render_loop_enabled = true
				for k in 2:
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
					if is_instance_valid(n):
						dibujos = maxi(dibujos, RenderingServer.viewport_get_render_info((n as SubViewport).get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				RenderingServer.render_loop_enabled = false
		if dibujos < 5:
			secas.append("%s %d" % [id, dibujos])
		await _espera(8)
	_comprueba("y todas se dibujan en su hueco, aunque la camara este metida en una pared (sin dibujar: %s)" % [secas], secas.is_empty())
	_comprueba("en las mismas condiciones que el juego, que si no prepara otra variante de cada sombreador (%d mal)" % otras, otras == 0)
	get_viewport().scaling_3d_scale = 1.0
