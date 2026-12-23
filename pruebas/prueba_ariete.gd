extends "res://pruebas/base_prueba.gd"
## Muro lanzado: un toque, dos segundos de carga pegado al personaje, vuelo de 14 m, un solo golpe por enemigo y a romperse.

var _antes := {}
var _cruces := 0
var _bolas := 0


func _ariete() -> Ariete:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		if n is Ariete and n.bloquea():
			return n
	return null


## Cuenta cada cruce del muro, visto desde el propio muro, que se mueve. Cuentas propias, sin usar las suyas
func _vigila(m: Muro) -> void:
	for n in juego.get_children():
		if not (n is Enemigo or n is Proyectil):
			continue
		var q: Vector3 = m.sitio.affine_inverse() * n.global_position
		var h := Vector2(q.x, q.z + Muro.CURVA).length() - Muro.CURVA
		if absf(atan2(q.x, q.z + Muro.CURVA)) < Muro.ABRE and q.y < Muro.ALTO and _antes.has(n) and _antes[n] * h < 0.0:
			if n is Enemigo:
				_cruces += 1
			else:
				_bolas += 1
		_antes[n] = h


func _bola(de: Luchador, desde: Vector3, v: Vector3) -> void:
	var p := Proyectil.new()
	p.de = de
	juego.add_child(p)
	p.global_position = desde
	p.reset_physics_interpolation()
	p.velocidad = v


func _frente(j: Jugador) -> Vector3:
	return Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))


## Lo que se aparta el muro de su sitio delante del personaje
func _desvio(m: Muro, j: Jugador) -> float:
	return m.sitio.origin.distance_to(j.global_position + _frente(j) * Muro.LEJOS)


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var peg: Enemigo = juego.enemigos[0]
	var lan: Enemigo = juego.enemigos[1]
	var tec: Tecnica = j.repertorio.actuales()[2]
	var boton := b.centro(2)
	await _espera(40)
	_comprueba("el tercer hueco es el muro lanzado y esta libre", tec.id == "ariete" and tec.lista)
	# se vuelve hacia los enemigos
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -50), 4)
	await _espera(22)
	_toca(0, joy + Vector2(0, -50), false)
	await _espera(20)
	# un toque: sin mantener
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	var m := _ariete()
	_comprueba("un toque levanta el muro", m != null and tec.activa)
	if m == null:
		return
	var cero := Engine.get_physics_frames() - 2   # nace en el primero de los dos cuadros esperados
	await _espera(2)
	_comprueba("y al levantar el dedo sigue cargando", _ariete() == m and tec.activa)
	# con el joystick quieto se apunta con la camara: el personaje se vuelve hacia donde mira
	var libre := Vector2(b.size.x * 0.62, b.size.y * 0.30)
	_toca(3, libre, true)
	await _mueve(3, libre, libre + Vector2(-46, 0), 6)
	_toca(3, libre + Vector2(-46, 0), false)
	var fotos := {0.30: "01_carga_30", 0.65: "02_carga_65", 0.97: "03_carga_97"}
	var peor := 0.0
	var temblores := []
	var p0 := 0
	var t := 0
	var paso := 0
	while not m.volando and t < 200:
		await get_tree().process_frame
		t = Engine.get_physics_frames() - cero
		if m.volando:
			break
		_vigila(m)
		peor = maxf(peor, _desvio(m, j))
		if t >= 40 and paso == 0:
			paso = 1
			_comprueba("arrastrando la camara se apunta con ella", absf(wrapf(j.rumbo - juego.camara.guinada - PI, -PI, PI)) < 0.03)
			p0 = m.paradas
			_bola(lan, m.sitio * Vector3(-1.2, 1.4, 1.5), -m.sitio.basis.z * 11.0)
		if t >= 60 and paso == 1:
			paso = 2
			_comprueba("mientras se carga para una bola", m.paradas > p0 and _bolas == 0)
			_toca(2, b.centro(0), true)
		if t >= 64 and paso == 2:
			paso = 3
			_toca(2, b.centro(0), false)
			_comprueba("mientras se carga no deja lanzar otra", j.repertorio.en_marcha() == tec and get_tree().get_nodes_in_group(Barrera.GRUPO).size() == 1)
		if t == 100:
			_comprueba("parado, lo que se ve coincide con lo que protege (%.3f m)" % m.global_position.distance_to(m.sitio.origin), m.global_position.distance_to(m.sitio.origin) < 0.001)
		if t >= 108 and paso == 3:   # los dos enemigos, en su camino
			paso = 4
			peg.global_position = m.sitio * Vector3(-0.7, 0.0, 4.2)
			lan.global_position = m.sitio * Vector3(1.1, 0.0, 7.2)
			_antes.clear()
			peg.vida = peg.vida_maxima
			lan.vida = lan.vida_maxima
		for c: float in fotos.keys():
			if m.carga >= c:
				temblores.append(m._caras[0].get_shader_parameter("temblor"))
				await _foto(fotos[c])
				fotos.erase(c)
				break
	_comprueba("sale a los %.2f s" % (t / 60.0), absf(t / 60.0 - 2.0) < 0.04)
	_comprueba("va delante del personaje (se desvia %.2f m como mucho)" % peor, peor < 0.30)
	_comprueba("el temblor crece: %s" % [temblores], temblores.size() == 3 and temblores[0] < temblores[1] and temblores[1] < temblores[2])
	_comprueba("lanzado, el jugador queda libre y empieza la recarga de %.1f s" % tec.recarga, not tec.activa and j.repertorio.en_marcha() == null and tec.recarga > 4.8)
	# vuelo
	var hacia := m.sitio.basis.z
	var sale := m.sitio.origin - hacia * m.recorrido   # ya ha dado el primer paso
	var vidas := {peg: peg.vida, lan: lan.vida}
	var golpes := {peg: 0, lan: 0}
	var quitada := {peg: 0.0, lan: 0.0}
	var desde := {peg: peg.global_position, lan: lan.global_position}
	var punta := 0.0
	var antes := m.sitio.origin
	var ultimo := m.sitio.origin
	var cuando := Engine.get_physics_frames()
	var arranca := cuando
	p0 = m.paradas
	var hechas := 0
	_bola(lan, m.sitio * Vector3(1.6, 1.3, 9.0), -hacia * 11.0)
	_bola(lan, m.sitio * Vector3(-1.7, 1.3, 12.0), -hacia * 60.0)
	while _ariete() == m and cuando - arranca < 200:
		await get_tree().process_frame
		_vigila(m)
		var ahora := Engine.get_physics_frames()
		if ahora > cuando:
			punta = maxf(punta, m.sitio.origin.distance_to(antes) * 60.0 / (ahora - cuando))
		cuando = ahora
		antes = m.sitio.origin
		ultimo = antes
		for e: Enemigo in vidas:
			if e.vida < vidas[e] - 0.01:
				golpes[e] += 1
				quitada[e] += vidas[e] - e.vida
			vidas[e] = e.vida
		if hechas == 0 and m.recorrido > 1.6:
			hechas = 1
			await _foto("04_sale")
		elif hechas == 1 and golpes[peg] > 0:
			hechas = 2
			await _foto("05_golpea")
		elif hechas == 2 and golpes[lan] > 0 and m.recorrido > 9.0:
			hechas = 3
			await _foto("06_arrastra")
	_comprueba("recorre %.2f m en %.2f s" % [sale.distance_to(ultimo), (cuando - arranca + 1) / 60.0], absf(sale.distance_to(ultimo) - 14.0) < 0.05)
	_comprueba("en linea recta hacia donde miraba", (ultimo - sale).normalized().dot(hacia) > 0.9999)
	_comprueba("acelera hasta %.1f m/s" % punta, punta > 16.0 and punta < 17.5)
	_comprueba("un solo golpe de 28 a cada uno: %s, %s" % [golpes.values(), quitada.values()], golpes[peg] == 1 and golpes[lan] == 1 and absf(quitada[peg] - 28.0) < 0.1 and absf(quitada[lan] - 28.0) < 0.1)
	_comprueba("volando para las dos bolas: %d" % (m.paradas - p0), m.paradas - p0 >= 2 and _bolas == 0)
	_comprueba("nadie lo cruza: %d" % _cruces, _cruces == 0)
	await _espera(7)
	_comprueba("se rompe donde se paro (%.3f m)" % m.global_position.distance_to(ultimo), m.global_position.distance_to(ultimo) < 0.001)
	await _foto("07_se_rompe")
	await _espera(50)
	for e: Enemigo in desde:
		var d: Vector3 = e.global_position - desde[e]
		_comprueba("arrastra al enemigo %.1f m hacia delante (%.1f de lado)" % [d.dot(hacia), absf(d.dot(hacia.cross(Vector3.UP)))], d.dot(hacia) > 5.0)
	_comprueba("al final desaparece", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	# recarga
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	_comprueba("en recarga (%.1f s) no sale otro" % tec.recarga, _ariete() == null and not tec.activa)
	var r := 0
	while tec.recarga > 0.0 and r < 400:
		await get_tree().process_frame
		r += 1
	# segundo: se apunta andando y, con el muro en el aire, se levanta el domo
	peg.global_position = j.global_position + _frente(j) * 1.5
	_antes.clear()
	_toca(1, boton, true)
	await _espera(2)
	_toca(1, boton, false)
	m = _ariete()
	_comprueba("tras la recarga sale otro", m != null)
	if m == null:
		return
	var r0 := j.rumbo
	var pos0 := j.global_position
	peor = 0.0
	_cruces = 0
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(90, -20), 5)
	for k in 90:
		await get_tree().process_frame
		if k % 30 == 0:   # cambios de rumbo bruscos: el muro barre de lado a los que tiene cerca
			_toca(0, joy, false)
			_toca(0, joy, true)
			await _mueve(0, joy, joy + Vector2(90.0 * (1.0 if k % 60 else -1.0), -30.0), 3)
		if m.volando:
			break
		_vigila(m)
		peor = maxf(peor, _desvio(m, j))
		if k == 50:
			await _foto("08_apunta_andando")
	_comprueba("andando el muro le acompanna (giro %.1f, %.1f m, desvio %.2f)" % [absf(wrapf(j.rumbo - r0, -PI, PI)), pos0.distance_to(j.global_position), peor], pos0.distance_to(j.global_position) > 1.0 and peor < 0.30)
	_comprueba("girando de golpe tampoco lo cruza nadie: %d" % _cruces, _cruces == 0)
	_toca(0, joy, false)
	while is_instance_valid(m) and not m.volando:
		await get_tree().process_frame
	await _espera(12)
	_toca(1, b.centro(0), true)
	await _espera(3)
	_comprueba("con el muro volando ya puede levantar el domo", j.repertorio.en_marcha() != null and j.repertorio.en_marcha().id == "domo" and _ariete() == m)
	await _espera(10)
	await _foto("09_domo_y_muro")
	await _espera(80)
	_comprueba("y la camara sigue lejos con el domo puesto", juego.camara.aleja > 2.0)
	_toca(1, b.centro(0), false)
	await _espera(40)
	_comprueba("no queda ninguna barrera", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty() and juego.camara.aleja == 0.0)
