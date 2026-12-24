extends "res://pruebas/base_prueba.gd"
## La camara con una pared detras. Dentro del cuerpo del jugador solo se ve su contorno de tinta y la pantalla queda en negro, asi que no se
## acerca mas que hasta CERCA: entra en la casa y no dibuja lo que hay hasta la pared. Aqui se mira que asi se le siga viendo desde todas partes

const GUINADAS := 12
const CABECEOS := [-0.16, 0.2, 0.6, 1.05]
const FOTOS := 26          ## tarda unos tres minutos, casi todo en comparar pixeles

var e: Escenario
var j: Jugador
var c: CamaraTercera
var _hud: Array[Node] = []


func _mira() -> PackedByteArray:
	RenderingServer.render_loop_enabled = true
	for k in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var f := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	f.convert(Image.FORMAT_RGB8)
	return f.get_data()


## Parte de la pantalla en negro
func _negro(d: PackedByteArray) -> float:
	var si := 0
	var n := 0
	for i in range(0, d.size() - 2, 3 * 5):
		n += 1
		si += int(d[i] < 22 and d[i + 1] < 22 and d[i + 2] < 22)
	return float(si) / n


## Pixeles en los que se ve a alguien: los que cambian si no se le dibuja
func _se_ve(u: Luchador, con: PackedByteArray) -> int:
	u.visible = false
	var sin_el := await _mira()
	u.visible = true
	var n := 0
	for i in range(0, con.size() - 2, 3):
		n += int(absi(con[i] - sin_el[i]) + absi(con[i + 1] - sin_el[i + 1]) + absi(con[i + 2] - sin_el[i + 2]) > 30)
	return n


func _asienta(p: Vector3, guinada: float, cabeceo: float) -> void:
	j.global_position = p
	j.velocity = Vector3.ZERO
	j.rumbo = guinada + PI
	j.rotation.y = j.rumbo
	j.reset_physics_interpolation()
	c.guinada = guinada
	c.cabeceo = cabeceo
	c._sin_tocar = 0.0
	c.coloca()


func _corre() -> void:
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	juego.pon_villa()
	e = Escenario.actual
	j = juego.jugador
	c = juego.camara
	seed(8)
	await _espera(10)
	# --- pegado a las casas, mirando a todas partes
	var sitios: Array[Vector3] = []
	for i in 9000:
		var p := Vector3(randf_range(-16.0, 25.0), 0.0, randf_range(-51.0, 54.0))
		if e.libre(p, 0.34) and not e.libre(p, 0.42):
			sitios.append(p)
	sitios = sitios.slice(0, 120)
	c.set_process(false)
	j.set_physics_process(false)
	j.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # interpolada, su posicion solo cambia una vez por paso de fisica
	var malos := []
	var hondos := []
	var veces := 0
	var cerca := INF
	var torcida := 0.0
	var cortado := INF
	for p in sitios:
		for g in GUINADAS:
			for h: float in CABECEOS:
				var gg := TAU * g / GUINADAS + p.x
				_asienta(p, gg, h)
				veces += 1
				var ojo := c.lente.global_position
				var f := -c.lente.global_basis.z
				var pecho := p + Vector3.UP * 1.2
				cerca = minf(cerca, ojo.distance_to(pecho))
				torcida = maxf(torcida, f.angle_to(Basis(Vector3.UP, gg) * Basis(Vector3.RIGHT, -h) * Vector3.FORWARD))
				cortado = minf(cortado, (pecho - ojo).dot(f) - c.lente.near)
				var pega := e.corta(ojo + f * c.lente.near, pecho, 0.02)
				if not pega.is_empty() and (pega["punto"] as Vector3).distance_to(pecho) > CamaraTercera.ESPALDA + 0.03:      # lo que le roza la espalda no se puede quitar
					malos.append([p, gg, h])
				elif c._sobra > 1.2:
					hondos.append([p, gg, h])
	_comprueba("pegado a %d paredes y mirando a todas partes (%d veces), la camara no se acerca a menos de %.2f m" % [sitios.size(), veces, cerca], cerca > 2.0 and sitios.size() > 60)
	_comprueba("casi nunca queda algo entre lo que dibuja y el jugador (%d) ni lo corta a el (%.2f m)" % [malos.size(), cortado], malos.size() < veces / 50 and cortado > 0.45)      # en vertical y mirando desde abajo, el suelo no deja quitarlo todo
	_comprueba("sigue apuntando hacia el mismo sitio (se tuerce %.1f grados)" % rad_to_deg(torcida), rad_to_deg(torcida) < 1.5)
	print("con la lente metida mas de 1,2 m: %d" % hondos.size())
	if DisplayServer.get_name() == "headless":
		return
	# --- en imagen: que parte del jugador se ve, comparado con el mismo sitio sin villa
	for n in juego.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for n in juego.find_children("*", "DirectionalLight3D", true, false):
		(n as DirectionalLight3D).shadow_enabled = false
	Engine.time_scale = 0.0
	var oscuro := 0.0
	var peor := 1.0
	var suma := 0.0
	var tapados := []
	seed(4)
	hondos.shuffle()
	hondos = malos.slice(0, 10) + hondos
	for i in mini(FOTOS, hondos.size()):
		_asienta(hondos[i][0], hondos[i][1], hondos[i][2])
		var con := await _mira()
		var foto := get_viewport().get_texture().get_image()
		oscuro = maxf(oscuro, _negro(con))
		var ve := await _se_ve(j, con)
		e.visible = false
		var solo := await _mira()
		var entero := await _se_ve(j, solo)
		e.visible = true
		var parte := minf(1.0, float(ve) / maxf(1.0, entero))
		suma += parte
		peor = minf(peor, parte)
		foto.save_png("%s/%02d_se_ve_%03d.png" % [_dir, i, roundi(parte * 100.0)])
		if parte < 0.5:
			tapados.append(i)
	_comprueba("en %d fotos desde dentro de una casa se ve al jugador: el %.0f %% de media y el %.0f %% en la peor (tapado en %s)" % [mini(FOTOS, hondos.size()), suma / FOTOS * 100.0, peor * 100.0, tapados], tapados.size() <= 1 and suma / FOTOS > 0.88)      # alguna maceta puede quedar justo en medio
	_comprueba("y la pantalla no queda en negro (la peor, el %.0f %%)" % (oscuro * 100.0), oscuro < 0.12)
	# --- un rival que se cruza: donde esta la lente, y entre el jugador y la pared
	var b: Bot = juego._bot("geoda", Vector3(0.0, 0.0, 4.0))
	b.pelea = false
	Engine.time_scale = 1.0
	await _espera(40)
	b.set_physics_process(false)
	Engine.time_scale = 0.0
	_asienta(Vector3(0.0, 0.0, 6.0), 0.0, 0.2)
	b.global_position = Vector3(c.lente.global_position.x, 0.0, c.lente.global_position.z)
	b.reset_physics_interpolation()
	c.coloca()
	var con := await _mira()
	get_viewport().get_texture().get_image().save_png("%s/rival_en_la_lente.png" % _dir)
	_comprueba("con un rival en el sitio de la camara no queda en negro (%.0f %%) y no se le dibuja" % (_negro(con) * 100.0), _negro(con) < 0.05 and c._ocultos.has(b))
	b.global_position = Vector3(0.0, 0.0, -30.0)
	c.coloca()
	_comprueba("y al apartarse se le vuelve a dibujar", c._ocultos.is_empty())
	# de espaldas a una pared recta, con el rival en medio
	oscuro = 0.0
	var medios := 0
	for s: Array in hondos:
		if medios >= 6 or s[2] != 0.2:
			continue
		var atras := Vector3(sin(s[1]), 0.0, cos(s[1]))
		var de := e.corta(s[0] + Vector3.UP, s[0] + Vector3.UP + atras * 1.2, 0.0)
		if de.is_empty() or (de["normal"] as Vector3).dot(atras) > -0.95:
			continue
		var pared: Vector3 = de["punto"]
		var suyo := Vector3(pared.x, 0.0, pared.z) - atras * 0.40
		var mio := suyo - atras * 0.8
		if not e.libre(suyo, 0.34) or not e.libre(mio, 0.34):
			continue
		_asienta(mio, s[1], 0.2)
		b.global_position = suyo
		b.reset_physics_interpolation()
		c.coloca()
		con = await _mira()
		get_viewport().get_texture().get_image().save_png("%s/rival_en_medio_%d_negro_%02d.png" % [_dir, medios, roundi(_negro(con) * 100.0)])
		oscuro = maxf(oscuro, _negro(con))
		medios += 1
	_comprueba("con un rival entre el jugador y la pared tampoco (%d fotos; la peor, el %.0f %%)" % [medios, oscuro * 100.0], medios >= 3 and oscuro < 0.12)
	Engine.time_scale = 1.0
