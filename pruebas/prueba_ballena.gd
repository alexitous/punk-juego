extends "res://pruebas/abismo_comun.gd"
## Ballena: la sombra crece bajo el rival, sale en vertical (20 y lo levanta) y cae de costado (46 en 5 m). Tiene que caber en la pantalla.


## Parte de la ballena que se ve: puntos de su contorno por encima del suelo que caen dentro de la pantalla
func _cabe(w: AbismoBallena) -> float:
	if not w._cuerpo.visible or w._q.get_shader_parameter("puntos") == null:
		return 1.0
	var cam := get_viewport().get_camera_3d()
	var v := get_viewport().get_visible_rect().size
	var p: PackedVector3Array = w._q.get_shader_parameter("puntos")
	var fuera := 0
	var hay := 0
	for i in p.size():
		var gordo := 1.15 * sin(PI * pow((i + 0.6) / 12.6, 0.6))
		for d: Vector3 in [Vector3.ZERO, cam.global_basis.x * gordo, -cam.global_basis.x * gordo, Vector3.UP * gordo]:
			var m := w.global_position + p[i] + d
			if m.y < 0.0:
				continue
			hay += 1
			var s := cam.unproject_position(m)
			if cam.is_position_behind(m) or s.x < 0.0 or s.y < 0.0 or s.x > v.x or s.y > v.y:
				fuera += 1
	return 1.0 if hay == 0 else 1.0 - float(fuera) / hay


func _corre() -> void:
	await _prepara()
	var t: TecnicaBallena = j.repertorio.fruta[4]
	_comprueba("el hueco esta abierto", t.lista and t.id == "ballena")
	var a := _planton(7.0)
	var borde := _planton(10.6, 8.0, Enemigo.Tipo.LANZADOR)
	var fuera := _planton(16.0, 28.0)
	await _espera(10)
	var cab0: float = juego.camara.cabeceo
	await _pulsa(4)
	_toca(2, b.centro(0), true)
	await _espera(2)
	_toca(2, b.centro(0), false)
	_comprueba("mientras la llama no se lanza otra", j.repertorio.en_marcha() == t)
	var w: AbismoBallena = t.ballena
	var k := 5
	var alto := 0.0
	var danos := []
	var vida := a.vida
	var peor := 1.0
	var cuando := []
	var tamano := 0.0
	var fotos := {24: "1_sombra", 50: "2_sombra", 60: "3_asoma", 66: "3_asoma_b", 74: "4_sale", 82: "4_arriba", 90: "5_se_vence", 99: "5_se_vence_b", 107: "5_se_vence_c", 113: "6_antes", 116: "6_cae", 122: "6_cae_b", 130: "6_corona", 142: "7_yace", 160: "8_se_hunde", 184: "8_se_hunde_b"}
	while k < 200:
		await _espera(1)
		k += 1
		alto = maxf(alto, a.global_position.y)
		if a.vida < vida:
			danos.append(vida - a.vida)
			cuando.append(k)
			vida = a.vida
		if is_instance_valid(w):
			peor = minf(peor, _cabe(w))
			if w._cuerpo.visible:
				var p: PackedVector3Array = w._q.get_shader_parameter("puntos")
				tamano = maxf(tamano, p[0].y)
		if fotos.has(k):
			await _foto(fotos[k])
			k += 1
	_comprueba("20 al salir y 46 al caer: %s, a los %s cuadros" % [danos, cuando], danos == [20.0, 46.0])
	_comprueba("lo levanta %.1f m" % alto, alto > 1.2 and alto < 3.5)
	_comprueba("al del borde solo le da la caida (%.0f), y al de fuera nada" % (borde.vida_maxima - borde.vida), is_equal_approx(borde.vida, 34.0) and fuera.vida == fuera.vida_maxima)
	_comprueba("asoma %.1f m y cabe siempre en la pantalla (%.0f %%)" % [tamano, peor * 100.0], tamano > 6.0 and peor > 0.99)
	await _espera(60)
	_comprueba("la camara vuelve a su sitio (%.2f, aleja %.1f)" % [juego.camara.cabeceo, juego.camara.aleja], absf(juego.camara.cabeceo - cab0) < 0.02 and _suelto())
	_comprueba("no queda nada", _restos().is_empty() and _libre(j) and _libre(a) and not t.activa and t.recarga > 12.0)
	# se puede esquivar corriendo
	for e: Enemigo in [borde, fuera]:
		_aparta(e)
	t.recarga = 0.0
	_repone(a, 7.0)
	await _espera(200)
	await _pulsa(4)
	for q in 130:
		a.global_position.x += 6.6 / 60.0
		await _espera(1)
	_comprueba("corriendo se esquiva", a.vida == a.vida_maxima)
	await _espera(100)
	# una barrera
	t.recarga = 0.0
	_repone(a, 6.0)
	var m := _domo_de(a)
	await _espera(10)
	await _pulsa(4)
	await _espera(140)
	_comprueba("una barrera la para (%d)" % m.paradas, a.vida == a.vida_maxima and m.paradas >= 2)
	m.deshace()
	await _espera(80)
	# de cerca y de lejos tambien cabe
	for lejos: float in [2.5, 12.5]:
		t.recarga = 0.0
		_repone(a, lejos)
		await _espera(10)
		await _pulsa(4)
		w = t.ballena
		peor = 1.0
		for q in 190:
			await _espera(1)
			if is_instance_valid(w):
				peor = minf(peor, _cabe(w))
			if q == 78:
				await _foto("9_a_%d_m" % roundi(lejos))
			if q == 112:
				await _foto("9_a_%d_m_cae" % roundi(lejos))
		_comprueba("a %.1f m tambien cabe (%.0f %%)" % [lejos, peor * 100.0], peor > 0.9)
		await _espera(40)
	# un bot se la lanza a quien juega: tambien se tiene que ver entera, y la camara vuelve
	a.global_position = Vector3(0, 0, 60)
	j.vida = j.vida_maxima
	var bot: Bot = juego._bot("abismo", Vector3(1.0, 0, -9.0))
	bot.humano = null
	bot.pelea = false
	await _espera(40)
	bot.presa = j
	bot.camara.guinada = PI
	bot.seleccion.elegido = j
	bot.repertorio.lanza(bot.repertorio.fruta[4], bot)
	w = bot.repertorio.fruta[4].ballena
	peor = 1.0
	alto = 0.0
	for q in 190:
		await _espera(1)
		alto = maxf(alto, j.global_position.y)
		if is_instance_valid(w):
			peor = minf(peor, _cabe(w))
		if q == 80:
			await _foto("9_de_un_bot")
		if q == 116:
			await _foto("9_de_un_bot_cae")
	_comprueba("la de un bot levanta a quien juega %.1f m, le quita %.0f y cabe (%.0f %%)" % [alto, j.vida_maxima - j.vida, peor * 100.0], alto > 1.2 and j.vida <= 50.0 and peor > 0.85)
	await _espera(60)
	_comprueba("y la camara vuelve a su sitio (%.2f, aleja %.1f)" % [juego.camara.cabeceo, juego.camara.aleja], absf(juego.camara.cabeceo - cab0) < 0.02 and _suelto())
	# y si le sale encima de la camara, contra otro que tiene detras, no le tapa la pantalla
	a.global_position = j.global_position + Vector3(0, 0, 3.4)
	a.reset_physics_interpolation()
	bot.repertorio.fruta[4].recarga = 0.0
	bot.presa = a
	bot.bando = 77
	bot.seleccion.elegido = a
	bot.global_position = j.global_position + Vector3(0, 0, -6.0)
	bot.camara.guinada = PI
	await _espera(10)
	bot.repertorio.lanza(bot.repertorio.fruta[4], bot)
	w = bot.repertorio.fruta[4].ballena
	var negro := 0.0
	for q in 170:
		await _espera(1)
		if DisplayServer.get_name() != "headless" and q in [70, 84, 100, 116, 130]:
			await _foto("9_encima_%d" % q)
			var im := get_viewport().get_texture().get_image()
			im.resize(64, 64)
			var oscuros := 0
			for x in 64:
				for y in 64:
					oscuros += int(im.get_pixel(x, y).get_luminance() < 0.09)
			negro = maxf(negro, oscuros / 4096.0)
	_comprueba("encima de la camara no tapa la pantalla (%.0f %% de negro) ni se la mueve (aleja %.1f)" % [negro * 100.0, juego.camara.aleja], negro < 0.35 and juego.camara.aleja == 0.0)
	await _espera(40)
	juego.bots.erase(bot)
	bot.queue_free()
	await _espera(20)
	# sin nadie, sale delante; y cambiar de fruta a medias
	a.global_position = Vector3(0, 0, 60)
	t.recarga = 0.0
	await _pulsa(4)
	await _espera(52)
	_comprueba("sin nadie sale a 7 m", _pieza("AbismoBallena") != null and absf(_lejos(_pieza("AbismoBallena"), j.global_position) - 7.0) < 0.3)
	_comprueba("puede cambiar de fruta con ella fuera", j.come("panal"))
	await _espera(200)
	_comprueba("y acaba sola", _restos().is_empty() and _suelto() and absf(juego.camara.cabeceo - cab0) < 0.02)
