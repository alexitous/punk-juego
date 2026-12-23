extends "res://pruebas/base_prueba.gd"
## Bombarda: brota el mortero, el aro marca donde cae, la bola cae ahi, el dano baja hacia el borde y una barrera la para.

const BOTON := 2

var _aparte := Camera3D.new()


## Foto con otra camara, sin controles: gira `az` alrededor de `centro` (0 delante del personaje, PI detras)
func _cerca(nombre: String, centro: Vector3, az: float, alto: float, lejos: float, lente := 32.0) -> void:
	var a: float = juego.jugador.rumbo + az
	_aparte.fov = lente
	_aparte.global_position = centro + Vector3(sin(a) * lejos, alto, cos(a) * lejos)
	_aparte.look_at(centro)
	_aparte.current = true
	juego.entrada.get_parent().visible = false
	await _foto(nombre)
	juego.entrada.get_parent().visible = true
	juego.camara.lente.current = true


func _hay(clase: Variant) -> Node:
	for n in juego.get_children():
		if is_instance_of(n, clase) and not n.is_queued_for_deletion():
			return n
	return null


func _restos() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n is Obus or n is Obus.Aro or n is Explosion or n is Explosion.Nube or n is Remaches)


func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _recargada(t: Tecnica) -> void:
	while t.recarga > 0.0 or t.activa:
		await get_tree().process_frame


func _pon(e: Enemigo, donde: Vector3) -> void:
	e.global_position = donde
	e.vida = e.vida_maxima
	e.empuje = Vector3.ZERO
	e.velocity = Vector3.ZERO
	e.reset_physics_interpolation()


## Espera a que la bola explote. Devuelve [donde, cuanto ha volado, cuantas explosiones]
func _vuela(foto := "") -> Array:
	while _hay(Obus) == null:
		await get_tree().process_frame
	var pasos := 0
	while _hay(Obus) != null:
		await get_tree().process_frame
		pasos += 1
		if foto != "" and pasos == 14:
			await _foto(foto)
	var x: Explosion = _hay(Explosion)
	return [x.global_position if x else Vector3.INF, pasos / 60.0, x]


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	juego.add_child(_aparte)
	await _come("forja")
	var t: TecnicaBombarda = j.repertorio.fruta[BOTON]
	juego._enemigo(Enemigo.Tipo.PEGADOR, Vector3(0.0, 0.0, -40.0))
	var malos: Array[Enemigo] = juego.enemigos
	for e in malos:
		e.set_physics_process(false)
	_pon(malos[0], Vector3(-1.0, 0.0, -10.0))
	_pon(malos[1], Vector3(1.0, 0.0, -10.0))
	_pon(malos[2], Vector3(-1.0, 0.0, -13.6))
	juego.seleccion.elige(malos[0])
	await _espera(40)
	_comprueba("el hueco de Bombarda sale desbloqueado", t.lista and t.puede())

	# apuntar a un blanco quieto
	_toca(1, b.centro(BOTON), true)
	await _espera(5)
	await _foto("01_brota")
	await _espera(30)
	var aro := t.aro
	_comprueba("el aro se pone sobre el blanco (a %.2f m)" % _plano(aro.global_position, malos[0].global_position), _plano(aro.global_position, malos[0].global_position) < 0.1)
	_comprueba("el mortero esta puesto y el personaje agachado", j.transforma.lista(TecnicaBombarda.HUESO) and j._aire_meta == 1.0)
	await _foto("02_apunta")
	await _cerca("03_mortero", j.global_position + Vector3(0.0, 0.95, 0.2), -PI * 0.62, 0.55, 3.6)
	await _cerca("04_mortero_delante", j.global_position + Vector3(0.0, 0.95, 0.2), 0.55, 0.45, 3.6)
	# no se mueve, y no deja lanzar otra
	var joy := Vector2(210.0, b.size.y - 260.0)
	var p0 := j.global_position
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(95, 0), 5)
	_toca(2, b.centro(1), true)
	await _espera(40)
	_comprueba("apuntando no anda (%.2f m)" % _plano(p0, j.global_position), _plano(p0, j.global_position) < 0.02)
	_comprueba("apuntando no se puede lanzar otra", j.repertorio.en_marcha() == t and not j.repertorio.fruta[1].activa)
	_toca(2, b.centro(1), false)
	_toca(0, joy + Vector2(95, 0), false)
	await _espera(2)
	# disparo: cae donde el aro, y dana una vez segun la distancia
	var marca := aro.global_position
	var vida := j.vida
	_toca(1, b.centro(BOTON), false)
	await _espera(2)
	await _foto("05_disparo")
	var r: Array = await _vuela("06_vuelo")
	_comprueba("cae donde marca el aro (a %.2f m) tras %.2f s" % [_plano(r[0], marca), r[1]], _plano(r[0], marca) < 0.4 and absf(r[1] - 0.9) < 0.12)
	_comprueba("la recarga es de 7 s", is_equal_approx(t.espera, 7.0))
	var x: Explosion = r[2]
	await _espera(1)
	await _foto("07_explosion_a")
	await _espera(6)
	await _foto("07_explosion_b")
	await _espera(13)
	await _foto("07_explosion_c")
	await _espera(18)
	await _foto("07_explosion_d")
	var q0 := malos[0].vida_maxima - malos[0].vida
	var q1 := malos[1].vida_maxima - malos[1].vida
	_comprueba("36 en el centro (%.1f), menos a 2 m (%.1f) y nada fuera (%.1f)" % [q0, q1, malos[2].vida_maxima - malos[2].vida], absf(q0 - 36.0) < 1.5 and absf(q1 - 21.3) < 1.5 and malos[2].vida == malos[2].vida_maxima)
	_comprueba("empuja hacia fuera, menos cuanto mas lejos (%.1f)" % malos[1].empuje.x, malos[1].empuje.x > 4.0 and malos[1].empuje.x < 9.0)
	_comprueba("a quien la lanza no le hace nada", j.vida >= vida and is_instance_valid(x) and not x.alcanzados.has(j))
	_comprueba("el culatazo lo echa atras (%.2f m)" % _plano(p0, j.global_position), _plano(p0, j.global_position) > 0.2)
	await _recargada(t)
	_comprueba("no queda mortero, ni aro, ni bola, ni humo", j.transforma.arma(TecnicaBombarda.HUESO) == null and _restos().is_empty())

	# tocar y soltar enseguida: dispara igual, cuando ha brotado
	_pon(malos[0], Vector3(0.0, 0.0, -1.6))
	_pon(malos[1], Vector3(0.0, 0.0, -40.0))
	j.global_position = Vector3.ZERO
	vida = j.vida
	_toca(1, b.centro(BOTON), true)
	await _espera(1)
	_toca(1, b.centro(BOTON), false)
	var pasos := 0
	while _hay(Obus) == null and pasos < 60:
		await get_tree().process_frame
		pasos += 1
	_comprueba("tocar y soltar dispara a los %.2f s" % ((pasos + 1) / 60.0), absf((pasos + 1) / 60.0 - TecnicaBombarda.MINIMO) < 0.06)
	r = await _vuela()
	_comprueba("pegado a la explosion, tampoco se hace dano (%.1f -> %.1f)" % [vida, j.vida], j.vida >= vida and malos[0].vida < malos[0].vida_maxima)
	await _recargada(t)

	# blanco en marcha: el aro se adelanta un poco
	_pon(malos[0], Vector3(-4.0, 0.0, -11.0))
	_toca(1, b.centro(BOTON), true)
	for k in 45:
		malos[0].velocity = Vector3(3.0, 0.0, 0.0)
		malos[0].global_position.x += 3.0 / 60.0
		await get_tree().process_frame
	var delante := t.aro.global_position.x - malos[0].global_position.x
	_comprueba("el aro se adelanta a quien se mueve (%.2f m)" % delante, delante > 0.5 and delante < 2.0)
	# perder el foco: dispara y termina
	malos[0].velocity = Vector3.ZERO
	b._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _espera(40)
	_comprueba("al perder el foco no se queda apuntando", not t.activa and t.aro == null)
	_toca(1, b.centro(BOTON), false)
	await _recargada(t)

	# sin nadie: de 5 a 15 m
	for e in malos:
		_pon(e, Vector3(0.0, 0.0, 40.0))
	_toca(1, b.centro(BOTON), true)
	await _espera(2)
	var cerca := _plano(t.aro.global_position, j.global_position)
	await _espera(110)
	var lejos := _plano(t.aro.global_position, j.global_position)
	_comprueba("sin blanco el aro va de %.1f a %.1f m" % [cerca, lejos], absf(cerca - 5.0) < 0.5 and absf(lejos - 15.0) < 0.2)
	await _foto("08_sin_blanco")
	# barrera enemiga en medio: la bola explota contra ella
	_pon(malos[1], t.aro.global_position * Vector3(1, 0, 1))
	var domo := Domo.new()
	domo.duenno = malos[1]
	juego.add_child(domo)
	await _espera(20)
	_toca(1, b.centro(BOTON), false)
	r = await _vuela()
	await _espera(1)
	await _foto("09_barrera")
	var a_domo: float = (r[0] as Vector3).distance_to(domo.centro())
	_comprueba("la bola explota contra la barrera (a %.2f m del centro)" % a_domo, a_domo > Domo.RADIO and a_domo < Domo.RADIO + 0.6 and domo.paradas >= 1)
	_comprueba("y protege al de dentro", malos[1].vida == malos[1].vida_maxima)
	domo.deshace()
	await _espera(150)
	_comprueba("al final no queda nada", j.transforma.arma(TecnicaBombarda.HUESO) == null and _restos().is_empty() and j.repertorio.en_marcha() == null)
	_comprueba("el personaje queda libre", is_nan(j.apunta) and j._aire_meta == 0.0 and j.vuelco == 0.0 and juego.camara.aleja == 0.0 and juego.camara.lado == 0.0)
