extends SceneTree
## Pelea libre larga, sin pantalla: tres bots y un jugador que lanza al azar y cambia de fruta. Busca caidas y errores que solo salen con el tiempo.
## godot --headless --path . --fixed-fps 60 -s pruebas/aguante.gd -- [minutos de juego] [semilla]

var juego: Node


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[1]) if a.size() > 1 else 1)
	_corre.call_deferred(float(a[0]) if a.size() > 0 else 10.0)


func _corre(minutos: float) -> void:
	juego = load("res://escenas/principal.tscn").instantiate()
	root.add_child(juego)
	current_scene = juego
	RenderingServer.render_loop_enabled = false
	while juego.bots.size() < 3:
		await process_frame
	juego._empezado = true
	for b: Bot in juego.bots:
		b.pelea = true
	var j: Jugador = juego.jugador
	var cuenta := {"choques": 0, "mios": 0, "empates": 0}
	juego.choque.chocan.connect(func(p: Choque.Ataque, q: Choque.Ataque, gana: Choque.Ataque, _d: Vector3) -> void:
		cuenta["choques"] += 1
		cuenta["mios"] += int(p.quien == j or q.quien == j)
		cuenta["empates"] += int(gana == null))
	var usa: Tecnica
	var falta := 0
	for t in int(minutos * 3600.0):
		await process_frame
		j.vida = j.vida_maxima
		falta -= 1
		if falta <= 0:
			if usa != null:
				usa.suelta(j)
				usa = null
				falta = randi_range(15, 60)
				if randf() < 0.06:
					j.come(Frutas.TODAS.pick_random())
			elif j.puede_actuar():
				var cerca: Bot = juego.bots.reduce(func(x: Bot, y: Bot) -> Bot: return x if x.global_position.distance_to(j.global_position) < y.global_position.distance_to(j.global_position) else y)
				var d := cerca.global_position - j.global_position
				juego.camara.guinada = atan2(-d.x, -d.z)
				var q: Tecnica = j.repertorio.fruta.pick_random()
				if j.repertorio.lanza(q, j):
					usa = q
				falta = randi_range(3, 80)
	var pasos := minutos * 60.0
	print("AGUANTE %.0f min bien. choques %.1f por minuto, del jugador %.1f, empates %.0f%%. muertes %s" % [minutos, cuenta["choques"] * 60.0 / pasos, cuenta["mios"] * 60.0 / pasos, 100.0 * cuenta["empates"] / maxf(1.0, cuenta["choques"]), juego.bots.map(func(b: Bot) -> int: return b.muertes)])
	quit()
