extends "res://pruebas/duelo_comun.gd"
## La pelea con la capitana de los cables: lo comun a todos los duenos y lo suyo. La carga (TecnicaArria, Bulto) persigue a quien juega: si se queda quieto le cae encima, y si se aparta
## con ella al lado, le cae a ella. Los cables del suelo (TecnicaTensa) y el garfio (TecnicaGarfio).
## PARTES=basico,avisos,carga,cables,garfio,deja,pista,gana,pierde,embarca,fotos. ISLA=sirga: en la suya; sin ella, en Albada.

const FICHA := {"dueno": {"es": "capitana", "quien": "La capitana de los cables", "nivel": 50}, "pista": Vector3(0.0, 0.0, 4.0)}

var ella: Capitana


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["carga", _la_carga], ["cables", _los_cables], ["garfio", _el_garfio], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 50


func _distintos(_f: int) -> int:
	return 3


func _callado(t: Tecnica) -> bool:
	return t is TecnicaSable


## Lo que grita entre una carga y la siguiente, o entre dos tandas de cables, lleva su color, pero no anuncia otro ataque
func _escucha() -> void:
	super()
	duelo.dueno.canta.connect(func(que: String, _c: Color, _s: float) -> void:
		if que in ["¡Otra!", "¡El piano!", "¡Suelta!"] or que == "¡Tensa!" and (duelo.dueno as Capitana).tensa().activa:
			oidos.pop_back())


func _de_nuevo(fase := 0, donde := Vector3(0.0, 0.0, 1.3)) -> void:
	ella._recoge()
	ella.fase = fase
	ella.vida = ella.vida_maxima
	ella.cabeza.olvida()
	ella._aturdido = 0.0
	ella.a_salvo = 0.0
	ella.global_position = duelo.global_position
	ella.empuje = Vector3.ZERO
	ella.rapidez = 0.0
	ella.reset_physics_interpolation()
	j.vida = j.vida_maxima
	j._aturdido = 0.0
	j.empuje = Vector3.ZERO
	j.entrada.vector = Vector2.ZERO
	_lo_pongo(duelo.global_position + donde)
	await _espera(3)
	ella.cabeza._pausa = 90.0


func _lo_pongo(p: Vector3) -> void:
	j.global_position = Vector3(p.x, 0.0, p.z)
	j.empuje = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()


## Que ni ande ni pegue: solo la carga
func _quieta(_k: int) -> void:
	ella.cabeza._pausa = 90.0
	ella.velocity = Vector3.ZERO
	ella.global_position = Vector3(duelo.global_position.x, ella.global_position.y, duelo.global_position.z)


## Le echa las cargas que toquen y espera a que acaben. `hace` se llama en cada paso. Lo que ha pasado
func _echa(hace := Callable(), quieta := true) -> Dictionary:
	var t := ella.arria()
	var antes := ella.chafadas
	var vida := j.vida
	ella.cabeza.manda(t, j)
	await _hasta(func() -> bool: return t.activa, 200)
	var k := 0
	var dan := 0
	var ultima: Bulto = null
	while t.en_ello() and k < 1200:
		if quieta:
			_quieta(k)
		if is_instance_valid(t.bulto) and t.bulto != ultima and not t.bulto.en_el_aire():
			ultima = t.bulto
			dan += int(ultima.dio)
		if hace.is_valid():
			hace.call(k)
		await get_tree().physics_frame
		k += 1
	if is_instance_valid(t.bulto) and t.bulto != ultima:
		dan += int(t.bulto.dio)
	var r := {"van": t.van, "dan": dan, "chafa": ella.chafadas - antes, "quita": (vida - j.vida) / j.vida_maxima, "dura": k / 60.0}
	ella.cabeza._pausa = 90.0
	return r


## Al lado de ella hasta que la carga se para, y entonces a un lado
func _se_aparta(_k: int) -> void:
	var b := ella.arria().bulto
	if not is_instance_valid(b) or b.fase != Bulto.Fase.SIGUE:
		if is_instance_valid(b) and b.en_el_aire():
			_lo_pongo(ella.global_position + Vector3(0.0, 0.0, 4.2))
		return
	_lo_pongo(ella.global_position + Vector3(0.0, 0.0, 1.0))


func _limpio() -> bool:
	return not ella.arria().en_ello() and not ella.tensa().activa and not ella.garfio().activa and Bulto.cuelgan.is_empty() and not is_instance_valid(ella.tensa()._rayas) and ella.garfio()._garfio == null


func _empezada() -> void:
	await _otra_visita()
	ella = duelo.dueno
	juego.entrada.set_process(false)
	_a(6.0)
	await _espera(100)
	j.intocable = false
	j.dotes = null
	j.regenera = 0.0


func _la_carga() -> void:
	await _empezada()
	for f in 3:
		await _de_nuevo(f)
		var r := await _echa(func(_k: int) -> void: _lo_pongo(duelo.global_position + Vector3(0.0, 0.0, 1.3)))
		_comprueba("fase %d: quieto, bajan %d, le dan %d y quitan el %.0f %%, en %.1f s; a ella, ninguna" % [f, r["van"], r["dan"], r["quita"] * 100.0, r["dura"]], r["van"] == TecnicaArria.VECES[f] and r["dan"] == r["van"] and r["chafa"] == 0 and r["quita"] > 0.1 and r["quita"] < 0.85)
		await _espera(roundi(Bulto.QUEDA * 60.0) + 6)
		_comprueba("   y luego nada a medias", _limpio() and ella.arria().recarga > 5.0 and is_equal_approx(ella.encaja, 1.0))
	for f in 3:
		await _de_nuevo(f)
		var r := await _echa(_se_aparta)
		_comprueba("fase %d: al lado de ella y apartandose, le cae a la primera: %s" % [f, r], r["van"] == 1 and r["chafa"] == 1 and r["dan"] == 0 and j.vida >= j.vida_maxima * 0.99)
		_comprueba("   se queda vendida %.1f s, hecha una oblea, y recibe por %.2f" % [ella._tonto, ella.encaja], ella._tonto > 2.5 and is_equal_approx(ella.encaja, Capitana.TIERNA))
		await _espera(10)
		_comprueba("   (%.2f de alta)" % ella._modelo.scale.y, ella._modelo.scale.y < 0.5 or DisplayServer.get_name() == "headless" and ella._plana_t < INF)
		ella.cabeza._pausa = 90.0
		await _espera(roundi(Capitana.CHAFADA * 60.0))
		_comprueba("   se repone, y no bajan mas", ella._tonto <= 0.0 and is_equal_approx(ella.encaja, 1.0) and _limpio() and is_equal_approx(ella._modelo.scale.y, 1.0))
	# lejos de ella: lo sigue y, si no se queda debajo, no le da a nadie
	await _de_nuevo(0, Vector3(0.0, 0.0, 8.0))
	var peor := [0.0]
	var r := await _echa(func(k: int) -> void:
		var b := ella.arria().bulto
		if not is_instance_valid(b):
			return
		if b.fase == Bulto.Fase.SIGUE:
			var a := k * 0.012
			_lo_pongo(duelo.global_position + Vector3(sin(a), 0.0, cos(a)) * 8.0)
			if b._t > 1.0:
				peor[0] = maxf(peor[0], b.global_position.distance_to(j.global_position))
		elif b.en_el_aire():
			_lo_pongo(duelo.global_position + Vector3(0.0, 0.0, -8.0)))
	_comprueba("lejos de ella, lo sigue de cerca (a %.1f m como mucho) y al apartarse no le da a nadie: %s" % [peor[0], r], peor[0] < 1.6 and r["dan"] == 0 and r["chafa"] == 0)
	# la cortan
	await _de_nuevo(2)
	ella.cabeza.manda(ella.arria(), j)
	await _hasta(func() -> bool: return is_instance_valid(ella.arria().bulto), 300)
	await _espera(5)
	ella.aturde(0.6)
	await _espera(4)
	_comprueba("si la aturden con el brazo aun en alto, la grua recoge", not ella.arria().en_ello() and Bulto.cuelgan.is_empty())
	await _de_nuevo(2)
	ella.cabeza.manda(ella.arria(), j)
	await _hasta(func() -> bool: return is_instance_valid(ella.arria().bulto) and not ella.arria().activa, 300)
	ella.aturde(0.6)
	await _espera(4)
	_comprueba("   y despues, la carga sigue", ella.arria().en_ello() and Bulto.cuelgan.size() == 1)
	await _de_nuevo(0)
	_comprueba("   y al recoger, no queda ninguna que pueda caer", Bulto.cuelgan.is_empty())
	# con Auto
	var cuenta := [0, 0, 0, 0]
	for k in 10:
		await _de_nuevo(0, Vector3(1.2 * (k % 4 - 1.5), 0.0, 3.0))
		j.piloto.pulsa()
		await _espera(20)
		r = await _echa(Callable(), false)
		j.piloto.suelta()
		if r["dura"] < 1.5:      # la ha aturdido con el brazo en alto
			cuenta[3] += 1
			continue
		cuenta[0] += 1
		cuenta[1] += r["chafa"]
		cuenta[2] += r["dan"]
		if cuenta[0] == 5:
			break
	_comprueba("con Auto puesto, de %d cargas le caen a ella %d y a el %d; otras %d no llegan a bajar" % cuenta, cuenta[0] >= 4 and cuenta[1] >= cuenta[0] - 1 and cuenta[2] == 0)
	# de repente
	await _de_nuevo(1)
	ella.cabeza.manda(ella.arria(), j)
	await _hasta(func() -> bool: return is_instance_valid(ella.arria().bulto), 300)
	_a(31.0)
	await _espera(4)
	_comprueba("si quien juega se va a mitad, vuelve a su sitio y la grua recoge", duelo.fase == Duelo.Fase.ESPERA and Bulto.cuelgan.is_empty() and not ella.arria().en_ello())
	_a(6.0)
	await _espera(100)
	await _de_nuevo(1)
	ella.cabeza.manda(ella.arria(), j)
	await _hasta(func() -> bool: return is_instance_valid(ella.arria().bulto), 300)
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(6)
	_comprueba("y si la tumban, tambien", Bulto.cuelgan.is_empty())
	juego.entrada.set_process(true)


func _los_cables() -> void:
	await _empezada()
	var t := ella.tensa()
	for f in 3:
		for hueco: bool in [false, true]:
			await _de_nuevo(f, Vector3(0.0, 0.0, 5.0))
			var antes := ella.azotes
			ella.cabeza.manda(t, j)
			await _hasta(func() -> bool: return is_instance_valid(t._rayas) and t._rayas.visible, 60)
			var visto := 0
			var k := 0
			var vistas := [0.0]
			while (t.activa or k < 60) and k < 900:
				_quieta(k)
				if t._salto == INF and is_instance_valid(t._rayas):
					visto = maxi(visto, t._van + 1)
					vistas[0] += 1.0 / 60.0
					_lo_pongo(t._centro + t._eje.cross(Vector3.UP) * (TecnicaTensa.ENTRE * 0.5 if hueco else 0.0))
				await get_tree().physics_frame
				k += 1
			var dan := ella.azotes - antes
			_comprueba("fase %d, %s: %d tandas, le dan %d (%.1f s a la vista)" % [f, "entre dos rayas" if hueco else "encima de una", visto, dan, vistas[0]], visto == TecnicaTensa.TANDAS[f] and dan == (0 if hueco else visto))
			await _espera(4)
			_comprueba("   y no queda nada por el suelo", _limpio())
	await _de_nuevo(1, Vector3(0.0, 0.0, 5.0))
	ella.cabeza.manda(t, j)
	await _hasta(func() -> bool: return is_instance_valid(t._rayas), 60)
	ella.aturde(0.6)
	await _espera(4)
	_comprueba("aturdida mientras lo canta, se borran", not is_instance_valid(t._rayas) and not t.activa)
	juego.entrada.set_process(true)


func _el_garfio() -> void:
	await _empezada()
	var t := ella.garfio()
	await _de_nuevo(0, Vector3(0.0, 0.0, 8.0))
	ella.cabeza.manda(t, j)
	await _hasta(func() -> bool: return ella.enganches > 0, 300)
	ella.cabeza._pausa = 90.0
	await _hasta(func() -> bool: return j.empuje.length() < 0.2, 200)
	_comprueba("a quien engancha a 8 m se lo trae a %.1f" % j.global_position.distance_to(ella.global_position), ella.enganches == 1 and j.global_position.distance_to(ella.global_position) < 2.9)
	await _espera(30)
	_comprueba("   y lo recoge", _limpio() and not ella.carril.visible)
	await _de_nuevo(0, Vector3(0.0, 0.0, 8.0))
	ella.cabeza.manda(t, j)
	await _hasta(func() -> bool: return t.activa, 300)
	_lo_pongo(duelo.global_position + Vector3(6.0, 0.0, 5.0))
	await _hasta(func() -> bool: return t.clavado, 200)
	await _espera(3)
	_comprueba("si se aparta, se clava en el suelo y ella recibe por %.2f mientras lo arranca" % ella.encaja, t.clavado and is_equal_approx(ella.encaja, Capitana.ABIERTA) and ella.enganches == 1)
	await _espera(roundi(TecnicaGarfio.CLAVADO * 60.0) + 6)
	_comprueba("   y luego como siempre", _limpio() and is_equal_approx(ella.encaja, 1.0))
	await _de_nuevo(0, Vector3(0.0, 0.0, 8.0))
	ella.cabeza.manda(t, j)
	await _hasta(func() -> bool: return t.activa and t._ido > 1.0, 300)
	ella.aturde(0.6)
	await _espera(4)
	_comprueba("aturdida con el en el aire, no lo deja colgado", _limpio() and is_equal_approx(ella.encaja, 1.0))
	juego.entrada.set_process(true)


# ---------------------------------------------------------------- fotos

func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false
	juego.entrada.set_process(false)
	await _otra_visita()
	for b: Bot in _demas():
		b.pelea = false
	ella = duelo.dueno
	_a(11.0)
	ella.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(7.0)
	await _espera(100)
	j.dotes = null
	j.intocable = true
	await _de_nuevo(0, Vector3(0.0, 0.0, 5.0))
	ella.cabeza.manda(ella.arria(), j)
	await _hasta(func() -> bool: return is_instance_valid(ella.arria().bulto), 300)
	for k in 70:
		_quieta(k)
		await get_tree().physics_frame
	await _foto("2_la_carga")
	await _de_nuevo(1, Vector3(0.0, 0.0, 1.2))
	ella.cabeza.manda(ella.arria(), j)
	await _hasta(func() -> bool: return ella.arria().van == 2, 900)
	for k in 80:
		_quieta(k)
		await get_tree().physics_frame
	await _foto("3_el_piano")
	await _de_nuevo(0)
	ella.cabeza.manda(ella.arria(), j)
	for k in 700:
		_quieta(k)
		_se_aparta(k)
		if ella._tonto > 0.0:
			break
		await get_tree().physics_frame
	await _espera(9)
	await _foto("4_chafada")
	await _espera(50)
	await _foto("5_estrellas")
	await _espera(140)
	await _de_nuevo(0, Vector3(0.0, 0.0, 5.0))
	ella.cabeza.manda(ella.tensa(), j)
	await _espera(40)
	await _foto("6_rayas")
	await _hasta(func() -> bool: return ella.tensa()._salto < INF, 200)
	await _espera(5)
	await _foto("7_se_tensan")
	await _espera(60)
	await _de_nuevo(0, Vector3(0.0, 0.0, 8.0))
	ella.cabeza.manda(ella.garfio(), j)
	await _espera(40)
	await _foto("8_apunta")
	await _hasta(func() -> bool: return ella.garfio()._ido > 5.0, 200)
	await _foto("8_garfio")
	await _espera(90)
	await _de_nuevo(0, Vector3(0.0, 0.0, 4.0))
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(100)
	await _foto("9_vencida")
	juego.entrada.set_process(true)
