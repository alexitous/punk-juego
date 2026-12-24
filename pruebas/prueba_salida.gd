extends "res://pruebas/base_prueba.gd"
## Los bots de verdad, como al abrir el juego: salen todos a la vista, tambien en vertical, y los que quedan fuera se avisan en el borde.
## Y durante la pelea ningun efecto tapa la pantalla de negro. `NEGRO=<segundos>` alarga esa parte y `TURNO=<0 a 2>` elige un trio.
## Repitela con --fixed-fps 37: a 60 los cuadros van al compas de la fisica y hay fallos que no salen nunca.

const TURNOS := [["geoda", "panal", "forja"], ["tinta", "zarza", "pendulo"], ["nimbo", "geoda", "panal"]]


func _dentro(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam.is_position_behind(p):
		return false
	var q := cam.unproject_position(p)
	var v := get_viewport().get_visible_rect().size
	return q.x > 0.0 and q.x < v.x and q.y > 0.0 and q.y < v.y


func _corre() -> void:
	var j: Jugador = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	await juego._salen_los_bots()
	await _espera(40)
	var vistos: int = juego.bots.filter(func(b: Bot) -> bool: return _dentro(b.pecho())).size()
	await _foto("1_salen")
	var todos: int = juego.RIVALES + int(Islas.ficha(Islas.PRIMERA)["marines"])
	_comprueba("salen %d rivales y se ven %d" % [juego.bots.size(), vistos], juego.bots.size() == todos and vistos == todos)
	_comprueba("ninguno avisado en el borde (%d)" % juego.marcador.fuera, juego.marcador.fuera == 0)
	j.camara.guinada = PI
	await _espera(6)
	await _foto("2_de_espaldas")
	_comprueba("de espaldas a ellos, todos se avisan en el borde (%d)" % juego.marcador.fuera, juego.marcador.fuera == todos)
	j.camara.guinada = 0.7
	await _espera(6)
	await _foto("3_a_un_lado")
	j.camara.guinada = 0.0
	var cerca := 0
	for k in 40:
		var b: Bot = juego.bots[k % todos]
		b.global_position = b._sitio()
		await _espera(2)
		cerca += int(_dentro(b.pecho()))
	_comprueba("al volver aparecen casi siempre a la vista (%d de 40)" % cerca, cerca >= 24)
	await _negro(j)


## Mira la pantalla cada pocos cuadros y busca manchas negras grandes
func _negro(j: Jugador) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for b: Bot in juego.bots:      # los que tapan la pantalla son los efectos de las frutas: tres con fruta
		b.queue_free()
	juego.bots.clear()
	for i in 3:
		juego._bot()
	var segundos := int(OS.get_environment("NEGRO")) if OS.get_environment("NEGRO") != "" else 12
	var malas := 0
	var peor := 0.0
	var vistas := 0
	var turnos := TURNOS
	if OS.get_environment("TURNO") != "":
		turnos = [TURNOS[int(OS.get_environment("TURNO"))]]
	for t: Array in turnos:
		for i in 3:
			var b: Bot = juego.bots[i]
			b.vida_maxima = 100000.0
			b.vida = 100000.0
			b.pelea = false
			b._suelta_boton()
			b._limpia()
			b._estrena(t[i])
			b.global_position = Vector3(-2.0 + 2.0 * i, 0.0, -5.0 - i)
			b.pelea = true
		await _espera(20)
		for k in segundos * 60:
			await get_tree().process_frame
			for b: Bot in juego.bots:
				for h in b.repertorio.fruta:
					h.recarga = maxf(0.0, h.recarga - 2.0 / 60.0)
				if b.global_position.length() > 9.0:
					b.global_position = Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-7.0, -3.0))
			j.global_position = Vector3.ZERO
			if k % (7 if Engine.get_frames_per_second() > 50 else 3):
				continue
			RenderingServer.render_loop_enabled = true
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var foto := get_viewport().get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			vistas += 1
			var negro := _parte_negra(foto)
			peor = maxf(peor, negro)
			if negro > 0.05:
				malas += 1
				if malas <= 12:
					foto.save_png("%s/negro_%02d.png" % [_dir, malas])
					print("NEGRO %.0f %% " % (negro * 100.0), juego.bots.map(func(b: Bot) -> String: return "%s:%s (%.2f, %.2f)" % [b.repertorio.id_fruta, b._usa.id if b._usa else "-", b.global_position.x, b.global_position.z]))
	_comprueba("en %d imagenes de pelea, %d con manchas negras (la peor, el %.1f %% de la pantalla)" % [vistas, malas, peor * 100.0], malas == 0)


func _parte_negra(foto: Image) -> float:
	var si := 0
	var total := 0
	for y in range(0, foto.get_height() * 2 / 3, 9):   # abajo estan los botones
		for x in range(0, foto.get_width(), 9):
			var c := foto.get_pixel(x, y)
			total += 1
			si += int(c.r < 0.02 and c.g < 0.02 and c.b < 0.02)
	return float(si) / total
