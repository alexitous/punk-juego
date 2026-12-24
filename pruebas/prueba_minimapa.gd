extends "res://pruebas/base_prueba.gd"
## El minimapa: los rivales salen donde estan, los lejanos en el borde, se abre y se cierra con un toque sin mover la camara, no tapa ningun boton y no se repinta al andar

var m: Minimapa
var j: Jugador


func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	await _espera(3)
	m = juego.minimapa
	j = juego.jugador
	_comprueba("en el plano vacio no hay minimapa", not m.visible)
	juego.pon_villa()
	await _espera(4)
	_comprueba("con el pueblo, si", m.visible and m._redondo.visible)
	j.set_physics_process(false)
	juego.camara.set_process(false)
	await _puntos()
	await _barrios()
	await _toques()
	await _sitio()
	await _gasto()
	for v: Array in [["plaza", Vector3(0, 0, 4), 0.0], ["calle", Vector3(0, 0, -40), 0.6], ["arboleda", Vector3(3, 0, 34), 2.6]]:
		j.global_position = v[1]
		j.reset_physics_interpolation()
		juego.camara.guinada = v[2]
		juego.camara.coloca()
		await _espera(4)
		await _foto(v[0])
	m.abre(true)
	await _espera(2)
	await _foto("abierto")


func _puntos() -> void:
	var cerca := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -10), false)
	var lejos := _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -50), false)
	j.global_position = Vector3.ZERO
	var c := m.centro()
	var r := m.radio()
	var bien := true
	for g: Array in [[0.0, Vector2(0, -1)], [PI * 0.5, Vector2(1, 0)], [PI, Vector2(0, 1)], [-PI * 0.5, Vector2(-1, 0)]]:
		juego.camara.guinada = g[0]
		await _espera(2)
		# con la camara mirando a -z, el que esta en z -10 sale arriba; si gira a la izquierda, a la derecha
		var a := m._puntos[0].position - c
		var b := m._puntos[1].position - c
		bien = bien and a.distance_to(g[1] * r * Minimapa.LLENO * 10.0 / Minimapa.ALCANCE) < 1.0 and b.normalized().distance_to(g[1]) < 0.02 and b.length() < r and b.length() > r * 0.8
		# y coincide con el lado de la pantalla por el que se le veria
		var der: float = Vector3(0, 0, -10).dot(Basis(Vector3.UP, g[0]) * Vector3.RIGHT)
		bien = bien and absf(der / 10.0 - a.normalized().x) < 0.02
	_comprueba("el rival cercano sale donde esta y el lejano en el borde, gire como gire la camara", bien)
	juego.camara.guinada = 0.0
	j.rotation.y = PI      # de espaldas a la camara
	await _espera(2)
	_comprueba("la flecha mira hacia donde mira el jugador", Vector2(0, -1).rotated(m._flecha.rotation).distance_to(Vector2(0, -1)) < 0.01 and m._flecha.position.distance_to(c) < 0.5)
	j.rotation.y = PI * 0.5    # hacia +x, a la derecha de la pantalla
	await _espera(2)
	_comprueba("tambien de lado", Vector2(0, -1).rotated(m._flecha.rotation).distance_to(Vector2(1, 0)) < 0.01)
	lejos.queue_free()
	juego.enemigos.erase(lejos)
	await _espera(3)
	_comprueba("el que desaparece deja de salir", m._puntos[0].visible and not m._puntos[1].visible)
	cerca.oculto = true
	await _espera(2)
	_comprueba("el que se esconde, tampoco sale", not m._puntos[0].visible)
	cerca.oculto = false


func _barrios() -> void:
	var mal := []
	for b: String in VillaDatos.BARRIOS:
		var d: Array = VillaDatos.BARRIOS[b]
		j.global_position = Vector3((d[1] + d[3]) * 0.5, 0.0, (d[2] + d[4]) * 0.5)
		await _espera(2)
		if m._barrio != b:
			mal.append(b)
	_comprueba("dice en que barrio se esta %s" % [mal], mal.is_empty())
	j.global_position = Vector3.ZERO
	await _espera(2)


func _toques() -> void:
	juego.camara.set_process(true)
	var antes: float = juego.camara.guinada
	var p := m.centro() + Vector2(20, 10)
	_toca(0, p, true)
	await _espera(2)
	await _mueve(0, p, p + Vector2(-60, 30), 4)
	_toca(0, p + Vector2(-60, 30), false)
	await _espera(3)
	_comprueba("un toque abre el mapa entero y no gira la camara", m.abierto and m._hoja.visible and not m._redondo.visible and absf(juego.camara.guinada - antes) < 0.02)
	var q := m.caja_abierta()
	_comprueba("cabe en la pantalla", Rect2(Vector2.ZERO, m.size).encloses(q.grow(9.0)))
	var esquina: Array = VillaDatos.SUELO
	_comprueba("y cada sitio cae donde toca", m.sitio(Vector3(esquina[0], 0, esquina[1])).distance_to(q.position) < 0.5 and m.sitio(Vector3(esquina[0] + esquina[2], 0, esquina[1] + esquina[3])).distance_to(q.end) < 0.5 and m._flecha.position.distance_to(m.sitio(j.global_position)) < 0.5)
	_toca(1, Vector2(m.size.x * 0.1, m.size.y - 150.0), true)
	await _espera(2)
	_comprueba("con el mapa abierto se puede seguir andando", juego.entrada._dedo == 1 and m.abierto)
	_toca(1, Vector2(m.size.x * 0.1, m.size.y - 150.0), false)
	_toca(0, q.get_center(), true)
	await _espera(2)
	_toca(0, q.get_center(), false)
	await _espera(2)
	_comprueba("y otro toque lo cierra", not m.abierto and not m._hoja.visible and m._redondo.visible)
	juego.camara.set_process(false)


func _sitio() -> void:
	var b: Botonera = juego.botonera
	await _come("nimbo")
	var q := m.caja()
	var pisa := [b.caja_selector().intersects(q), b.caja_fruta().intersects(q)]
	for i in Botonera.HUECOS:
		pisa.append(b.centro(i).distance_to(m.centro()) < b.radio(i) + m.radio())
	_comprueba("no tapa ningun boton ni la barra de vida", not pisa.has(true) and q.position.x > 28.0 + minf(330.0, m.size.x * 0.42))
	# un rival con ficha en el borde derecho
	var r: Bot = juego._bot("geoda", Vector3(14, 0, 3))
	r.set_physics_process(false)
	juego.camara.guinada = 0.0
	juego.camara.coloca()
	await _espera(4)
	var ficha: Node2D = juego.marcador._chapas.get(r)
	var cara: Array = juego.marcador._caras.get(r, [])
	var libre: bool = ficha != null and cara[0] == "ficha" and not Rect2(ficha.position, Vector2(cara[1], 42.0)).intersects(q)
	_comprueba("la ficha del rival que no se ve no cae encima", libre)
	await _foto("ficha")
	juego.bots.erase(r)
	r.queue_free()
	await _espera(2)


func _gasto() -> void:
	var veces := [0]
	for n: CanvasItem in m.get_children():
		n.draw.connect(func() -> void: veces[0] += 1)
	await _espera(5)
	veces[0] = 0
	for k in 240:
		j.global_position = Vector3(sin(k * 0.03) * 8.0, 0.0, cos(k * 0.02) * 8.0)
		juego.camara.guinada = k * 0.05
		await _espera(1)
	_comprueba("cuatro segundos andando y girando no repintan nada (%d)" % veces[0], veces[0] <= 2)
	var t := Time.get_ticks_usec()
	for k in 200:
		m._process(0.016)
	print("-- minimapa: %d microsegundos por cuadro" % ((Time.get_ticks_usec() - t) / 200))
