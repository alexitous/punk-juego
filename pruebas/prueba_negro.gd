extends "res://pruebas/base_prueba.gd"
## Pelea en la villa a pocos cuadros por segundo buscando manchas negras (CazaNegro). TRIO=a,b,c FRUTA=f SEGUNDOS=s


func _corre() -> void:
	var segundos := float(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 60.0
	var trio := Array(OS.get_environment("TRIO").split(",", false))
	var j: Jugador = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	juego.pon_villa()
	for i in 3:
		var b: Bot = juego._bot(trio[i] if trio.size() == 3 else "", juego._salida(i, 3))
		b.pelea = true
	if OS.get_environment("FRUTA") != "":
		await _come(OS.get_environment("FRUTA"))
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	RenderingServer.render_loop_enabled = true
	var caza := CazaNegro.new()
	caza.carpeta = _dir
	juego.add_child(caza)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var t := 0.0
	var toca := 0.0
	var i := 0
	while t < segundos:
		await get_tree().process_frame
		if caza._ocupado and get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		toca -= dt
		j.vida = maxf(j.vida, 40.0)
		for b: Bot in juego.bots:
			if trio.size() == 3 and b.vida < 40.0:
				b.vida = 100.0
		if toca <= 0.0:
			toca = randf_range(0.6, 1.6)
			juego.botonera._suelta(i % 5)
			i = randi() % 5
			juego.botonera._pulsa(i % 5)
			j.entrada.vector = Vector2.from_angle(randf() * TAU) if randf() < 0.5 else Vector2.ZERO
	print("CAZA fin: %d miradas, %d manchas" % [caza._miradas, caza._halladas])
