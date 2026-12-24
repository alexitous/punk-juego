extends "res://pruebas/base_prueba.gd"
## Como queda el pueblo despues de una pelea: el jugador contra tres marines rasos, con habilidades al azar, y una foto cada poco desde su camara.
## FRUTA=<una>  PUNTOS=<puntuacion del jugador>  SEGUNDOS=<lo que dura>  CADA=<segundos entre fotos>  SITIO=x,z
## Al final, una foto de lo mas roto que haya y la cuenta de lo que ha pasado


func _corre() -> void:
	juego.pon_villa()
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	var casa: Escenario = juego.escenario
	var des := casa.destrozos
	var j: Jugador = juego.jugador
	await _espera(4)
	if OS.get_environment("FRUTA") != "":
		await _come(OS.get_environment("FRUTA"))
	j.puntos_fijos = int(OS.get_environment("PUNTOS"))
	var s := (OS.get_environment("SITIO") if OS.get_environment("SITIO") != "" else "11,14").split_floats(",")      # si no se dice, junto a los puestos: en la plaza no hay nada que romper
	j.global_position = casa.sitio_libre(Vector3(s[0], 0.0, s[1]), 0.4)
	j.reset_physics_interpolation()
	for i in 3:
		var b: Bot = juego._marine("", casa.sitio_libre(j.global_position + Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 3.0), 0.4))
		b.pelea = true
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	var dura := 60 * (int(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 45)
	var cada := 60 * (int(OS.get_environment("CADA")) if OS.get_environment("CADA") != "" else 9)
	var i := -1
	var suelta := 0
	var fotos := 0
	var peor := 0
	var mas_paredes := 0
	var mas_crateres := 0
	for k in dura:
		await _espera(1)
		j.vida = j.vida_maxima
		if i >= 0 and k >= suelta:
			juego.botonera._suelta(i)
			i = -1
		if i < 0 and k % 40 == 0 and j.repertorio.en_marcha() == null:
			var cerca: Bot = null
			for b in juego.bots:
				if is_instance_valid(b) and b.en_pie() and (cerca == null or b.global_position.distance_to(j.global_position) < cerca.global_position.distance_to(j.global_position)):
					cerca = b
			if cerca != null:
				juego.seleccion.elige(cerca)
				var d := cerca.global_position - j.global_position
				j.rumbo = atan2(d.x, d.z)
				juego.camara.guinada = j.rumbo + PI
			for t: Tecnica in j.repertorio.fruta:
				t.recarga = minf(t.recarga, 0.4)
			i = randi() % j.repertorio.fruta.size()
			juego.botonera._pulsa(i)
			suelta = k + randi_range(4, 45)
		peor = maxi(peor, des.rotos.size())
		mas_paredes = maxi(mas_paredes, casa.heridas.paredes.size())
		mas_crateres = maxi(mas_crateres, casa.heridas.crateres.size())
		if k % cada == cada - 1:
			fotos += 1
			await _foto("pelea_%d" % fotos)
			print("-- a los %d s: %d cosas rotas, %d paredes heridas, %d crateres" % [(k + 1) / 60, des.rotos.size(), casa.heridas.paredes.size(), casa.heridas.crateres.size()])
	if i >= 0:
		juego.botonera._suelta(i)
	for o in des.rotos:
		print("--   roto: %s en %s, hace %.1f s, estado %d, %d piezas" % [des.nombre(o), des.centro(o).snapped(Vector3.ONE * 0.1), des._reloj - des._cuando[o], des._estado[o], int(des._d[o * des._n + Destrozos.PIEZAS])])
	if OS.get_environment("VUELTA") != "":      # el sitio visto desde fuera, por los cuatro lados
		var ojo := Camera3D.new()
		juego.add_child(ojo)
		ojo.current = true
		for v in 4:
			var d := Vector3(sin(TAU * v / 4.0), 0.0, cos(TAU * v / 4.0))
			ojo.look_at_from_position(j.global_position + d * 5.0 + Vector3.UP * 2.6, j.global_position + Vector3.UP * 0.6)
			await _foto("vuelta_%d" % v)
		ojo.queue_free()
	print("-- jugador en ", j.global_position)
	print("-- en total: %d cosas; a la vez, como mucho, %d rotas, %d paredes y %d crateres" % [des.cuenta, peor, mas_paredes, mas_crateres])
	_comprueba("se pelea y algo se rompe", des.cuenta > 0)
