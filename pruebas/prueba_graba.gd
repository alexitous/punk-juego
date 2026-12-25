extends "res://pruebas/base_prueba.gd"
## Una pelea, un duelo o un paseo en barco de verdad, jugados solos a 60 cuadros por segundo, y todo lo que se le va mandando a quien mezcla el sonido, con su segundo, en
## <carpeta>/cinta.json. Luego `node pruebas/mezcla.mjs` lo mezcla con web_sonido.js y con los sonidos de verdad: asi se oye y se mide como sonaria en el movil, que aqui
## va a trompicones. QUE=pelea|duelo|mar SEGUNDOS=60; con PIDE="bots=2&marines=2" salen esos.

var j: Jugador


func _corre() -> void:
	_con_marines()
	j = juego.jugador
	var que := OS.get_environment("QUE") if OS.get_environment("QUE") != "" else "pelea"
	var segundos := int(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 60
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_graba_%d.json" % OS.get_process_id()
	Partida.borra()
	var isla := "cascabel" if que == "duelo" else Islas.PRIMERA
	juego.viaje.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	j.progreso.talentos.pon_nivel(14)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	await _espera(5)
	if que != "mar":
		juego.puebla()
	await _espera(30)
	if que == "duelo":
		var d: Duelo = juego.duelo
		j.global_position = juego.escenario.sitio_libre(d.dueno.global_position + d.dueno.global_basis.z * 9.0, j.radio + 0.1)
		j.reset_physics_interpolation()
	if que == "mar":
		juego.viaje.rumbo = "socaire"
		juego.viaje.embarca()
		for k in 900:
			if juego.viaje.mar != null and not juego.viaje.ocupado:
				break
			await _espera(1)
		juego.viaje.prisa = 1.0
	else:
		j.piloto.pulsa()
	Sonido.apuntes.clear()
	Sonido.apunta = true
	Sonido.cinta = []
	var t0 := Sonido.uno._reloj
	Sonido.uno._director._volumen.clear()      # que vuelva a decir lo que suena de continuo, y la musica
	Sonido.uno._director.puesta = ""
	var voces := 0
	var llenas := 0
	for k in segundos * 60:
		j.vida = j.vida_maxima
		await _espera(1)
		var van := 0
		for i in Sonido.VOCES:
			van += 1 if Sonido.uno._fin[i] > Sonido.uno._reloj else 0
		voces = maxi(voces, van)
		llenas += 1 if van >= 12 else 0
	var l: Array = (Sonido.cinta as Array).map(func(q: Array) -> Array: return [snappedf(q[0] - t0, 0.001), q[1]])
	var f := FileAccess.open(_dir + "/cinta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"que": que, "segundos": segundos, "cinta": l}))
	f.close()
	var cuenta := {}
	for q: Array in Sonido.apuntes:
		if not str(q[1]).begins_with("#"):
			cuenta[q[1]] = int(cuenta.get(q[1], 0)) + 1
	var nombres := cuenta.keys()
	nombres.sort_custom(func(a: String, b: String) -> bool: return cuenta[a] > cuenta[b])
	print("COSTE ", que, ": ", ", ".join(nombres.slice(0, 60).map(func(n: String) -> String: return "%s %d" % [n, cuenta[n]])))
	_comprueba("%d segundos: %d mensajes en %d cuadros, %d voces a la vez como mucho y mas de doce el %.1f %% del rato; tirados %d de %d" % [segundos, l.size(), segundos * 60, voces, 100.0 * llenas / (segundos * 60), Sonido.uno.tirados, Sonido.uno.pedidos + Sonido.uno.tirados], l.size() > (10 if que == "mar" else 30) and voces <= Sonido.VOCES)
	Partida.borra()
