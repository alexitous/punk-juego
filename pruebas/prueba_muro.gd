extends "res://pruebas/base_prueba.gd"
## Muro: cuadrado, se queda donde nace, dura lo que dura el dedo, no lo cruza nadie en ningun sentido salvo su duenno, y al soltar se rompe.

var _antes := {}          ## personaje o bola -> [hondo, lado, altura] en el cuadro anterior
var _cruces := 0
var _bolas := 0           ## bolas que han cruzado
var _cerca := 99.0        ## lo mas cerca que ha estado un enemigo de la superficie media


func _muro() -> Muro:
	for n in get_tree().get_nodes_in_group(Barrera.GRUPO):
		if n is Muro and n.bloquea():
			return n
	return null


## Donde esta algo visto desde el muro: metros hacia fuera, hacia un lado y altura. Cuentas propias, sin usar las del muro
func _visto(m: Muro, p: Vector3) -> Array:
	var q := m.global_transform.affine_inverse() * p
	return [q.z, q.x, q.y]


## Apunta cada cruce del muro por enemigos y bolas, y el peor caso de acercamiento
func _vigila(m: Muro) -> void:
	for n in juego.get_children():
		if not (n is Enemigo or n is Proyectil):
			continue
		var v := _visto(m, n.global_position)
		if absf(v[1]) < Muro.LADO * 0.5 and v[2] < Muro.LADO:
			if n is Enemigo:
				_cerca = minf(_cerca, absf(v[0]))
			if _antes.has(n) and _antes[n][0] * v[0] < 0.0:
				if n is Enemigo:
					_cruces += 1
				else:
					_bolas += 1
		_antes[n] = v


func _bola(de: Luchador, desde: Vector3, v: Vector3) -> Proyectil:
	var p := Proyectil.new()
	p.de = de
	juego.add_child(p)
	p.global_position = desde
	p.reset_physics_interpolation()
	p.velocidad = v
	return p


func _lejos(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var peg: Enemigo = juego.enemigos[0]
	var lan: Enemigo = juego.enemigos[1]
	var boton := b.centro(1)
	await _espera(40)
	_comprueba("el segundo hueco es el muro y esta libre", j.repertorio.actuales()[1].id == "muro" and j.repertorio.actuales()[1].lista)
	# se vuelve hacia los enemigos y espera al pegador
	var joy := Vector2(210.0, b.size.y - 200.0)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -50), 4)
	await _espera(22)
	_toca(0, joy + Vector2(0, -50), false)
	for k in 500:
		await get_tree().process_frame
		if _lejos(peg, j) < 1.3:
			break
	await _espera(8)
	# nace con el pegador entre los dos
	var d0 := _lejos(peg, j)
	var vida0 := j.vida
	_toca(1, boton, true)
	await _espera(2)
	var m := _muro()
	_comprueba("al pulsar aparece el muro", m != null)
	if m == null:
		return
	var frente := Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))
	var sitio := m.global_position
	_comprueba("a %.2f m por delante, hacia donde mira" % sitio.distance_to(j.global_position), sitio.distance_to(j.global_position + frente * Muro.LEJOS) < 0.12)
	var fuera: Array = _visto(m, peg.global_position)
	_comprueba("en su primer paso saca al pegador que estaba a %.2f m: ahora a %.2f m por fuera" % [d0, fuera[0]], d0 < 1.6 and fuera[0] > Muro.GROSOR * 0.5 + peg.radio - 0.01)
	await _espera(3)
	await _foto("01_nace")
	await _espera(22)
	await _foto("02_formado")
	# cuadrado: para lo que pasa justo por dentro de sus cuatro bordes y deja pasar lo que va justo por fuera
	var para := []
	for p: Vector2 in [Vector2(-1.6, 1.7), Vector2(1.6, 1.7), Vector2(0.0, 3.3), Vector2(1.6, 3.3), Vector2(-1.95, 1.7), Vector2(1.95, 1.7), Vector2(0.0, 3.65)]:
		para.append(not m.corta(m.sitio * Vector3(p.x, p.y, 1.0), m.sitio * Vector3(p.x, p.y, -1.0), 0.05).is_empty())
	_comprueba("es un cuadrado de %.1f x %.1f m: %s" % [Muro.LADO, Muro.LADO, para], para == [true, true, true, true, false, false, false])
	# impacto en una zona que no tapa el personaje
	_bola(lan, m.global_transform * Vector3(1.05, 1.95, 1.6), -m.global_basis.z * 11.0)
	for k in 30:
		await get_tree().process_frame
		if m._golpes.size() > 0 and m._fuerzas[0] > 0.9 and m._golpes[0].x > 0.7 and m._golpes[0].w > 0.045:
			break
	await _foto("03_impacto")
	# diez segundos con el dedo puesto
	for k in 600:
		await get_tree().process_frame
		if _muro() == null:
			break
		_vigila(m)
	_comprueba("diez segundos con el dedo puesto y el muro sigue", _muro() == m)
	_comprueba("clavado en el sitio (se ha movido %.3f m)" % sitio.distance_to(m.global_position), sitio.distance_to(m.global_position) < 0.001)
	_comprueba("ningun enemigo lo cruza: %d cruces, el mas cercano a %.3f m del centro del vidrio" % [_cruces, _cerca], _cruces == 0 and _cerca >= Muro.GROSOR * 0.5 + peg.radio - 0.01)
	_comprueba("ninguna bola lo cruza: %d" % _bolas, _bolas == 0)
	_comprueba("ataques parados: %d" % m.paradas, m.paradas >= 4)
	_comprueba("detras no pierde vida (%.1f -> %.1f)" % [vida0, j.vida], j.vida >= vida0)
	# lo peor: empujones que en un solo paso saltan mas que el grosor, desde fuera y desde dentro
	m._vistos.erase(peg)
	_antes.erase(peg)
	peg.global_position = m.global_transform * Vector3(0.0, 0.0, 0.9)
	await get_tree().process_frame
	for k in 12:
		peg.empuje = -m.global_basis.z.rotated(Vector3.UP, 0.05 * (k - 6)) * 48.0
		for q in 6:
			await get_tree().process_frame
			_vigila(m)
	var f1: Array = _visto(m, peg.global_position)
	_comprueba("doce empujones de 48 m/s desde fuera: %d cruces" % _cruces, _cruces == 0 and f1[0] > 0.0)
	m._vistos.erase(peg)
	_antes.erase(peg)
	peg.global_position = m.global_transform * Vector3(1.0, 0.0, -0.9)
	await get_tree().process_frame
	for k in 12:
		peg.empuje = m.global_basis.z.rotated(Vector3.UP, 0.05 * (k - 6)) * 48.0
		for q in 6:
			await get_tree().process_frame
			_vigila(m)
	f1 = _visto(m, peg.global_position)
	_comprueba("y doce desde dentro hacia fuera: %d cruces" % _cruces, _cruces == 0 and f1[0] < 0.0)
	peg.empuje = Vector3.ZERO
	await _foto("04_por_dentro")
	# bolas a tres velocidades, por los dos lados
	var p0 := m.paradas
	var echadas := 0
	for v: float in [11.0, 40.0, 120.0]:
		for lado: float in [1.0, -1.0]:
			for x: float in [-1.5, 0.9, 1.5]:
				_bola(lan if lado > 0.0 else peg, m.global_transform * Vector3(x, 1.3, 1.6 * lado - 0.25), -m.global_basis.z * v * lado)
				echadas += 1
	for k in 30:
		await get_tree().process_frame
		_vigila(m)
	_comprueba("bolas a 11, 40 y 120 m/s por los dos lados: %d paradas de %d, %d cruzan" % [m.paradas - p0, echadas, _bolas], _bolas == 0 and m.paradas - p0 >= echadas)
	# nada mas a la vez
	for i in [0, 2, 3, 4]:
		_toca(2, b.centro(i), true)
		await _espera(3)
		_toca(2, b.centro(i), false)
		await _espera(1)
	var otras := get_tree().get_nodes_in_group(Barrera.GRUPO).size()
	_comprueba("con el muro puesto no se lanza otra habilidad", j.repertorio.en_marcha().id == "muro" and otras == 1)
	_toca(2, b.caja_selector().position + Vector2(40, 38), true)
	await _espera(3)
	_toca(2, b.caja_selector().position + Vector2(40, 38), false)
	_comprueba("ni se cambia de modo", j.repertorio.modo == Repertorio.Modo.FRUTA)
	# su duenno si lo cruza, y casi a paso normal
	m._vistos.erase(peg)
	peg.global_position = m.global_transform * Vector3(-7.0, 0.0, 3.0)
	var h0: float = _visto(m, j.global_position)[0]
	var punta := 0.0
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, -100), 6)
	for k in 45:
		await get_tree().process_frame
		punta = maxf(punta, j.rapidez)
		if k == 16:
			await _foto("05_lo_cruza")
	_toca(0, joy + Vector2(0, -100), false)
	var h1: float = _visto(m, j.global_position)[0]
	_comprueba("su duenno lo cruza (de %.2f a %.2f m) a %.2f m/s" % [h0, h1, punta], h0 < -1.0 and h1 > 0.5 and absf(punta - Jugador.TROTA * 0.9) < 0.1)
	_comprueba("y el muro no le sigue", sitio.distance_to(m.global_position) < 0.001)
	# desde el lado, girando la camara con el dedo que lo mantiene
	await _mueve(1, boton, boton + Vector2(-260, 0), 14)
	await _espera(16)
	await _foto("06_de_lado")
	_comprueba("girar la camara con el dedo del boton no lo suelta", _muro() == m)
	# soltar
	_toca(1, boton + Vector2(-260, 0), false)
	await _espera(2)
	_comprueba("al soltar deja de parar cosas y queda libre", _muro() == null and j.repertorio.en_marcha() == null)
	await _espera(7)
	await _foto("07_se_rompe")
	_toca(1, boton, true)
	await _espera(3)
	_comprueba("recarga: no sale otro antes de 0,35 s", _muro() == null)
	_toca(1, boton, false)
	await _espera(40)
	_comprueba("y el roto desaparece", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	# otro, con el pegador justo donde nace
	frente = Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))
	peg.global_position = j.global_position + frente * (Muro.LEJOS + 0.02)
	_toca(1, boton, true)
	await _espera(2)
	m = _muro()
	_comprueba("se puede levantar otro", m != null)
	if m:
		fuera = _visto(m, peg.global_position)
		_comprueba("quien estaba justo encima acaba fuera (%.2f m)" % fuera[0], fuera[0] > Muro.GROSOR * 0.5 + peg.radio - 0.01)
	await _espera(50)
	_toca(1, boton, false)
	await _espera(11)
	await _foto("08_se_rompe_de_frente")
	await _espera(40)
	_comprueba("y tampoco deja nada puesto", get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty() and j.repertorio.en_marcha() == null)
