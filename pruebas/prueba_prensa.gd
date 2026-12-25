extends "res://pruebas/base_prueba.gd"
## Seleccion de enemigo y domo aplastante: a quien coge, lo que dura, lo que le hace al preso y lo que no deja hacer.

const BOTON := 3

var j: Jugador
var b: Botonera
var s: Seleccion
var peg: Enemigo
var lan: Enemigo


func _prensas() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return n is Prensa and not n.is_queued_for_deletion())


func _prensa() -> Prensa:
	for p: Prensa in _prensas():
		if p.bloquea():
			return p
	return null


func _tecnica() -> TecnicaPrensa:
	return j.repertorio.fruta[BOTON]


## Coloca a un enemigo respecto a la camara: metros a la derecha y hacia el fondo desde el jugador
func _pon(e: Enemigo, lado: float, fondo: float) -> void:
	e.global_position = j.global_position + Vector3(lado, 0.0, -fondo).rotated(Vector3.UP, juego.camara.guinada)
	e.empuje = Vector3.ZERO
	e.reset_physics_interpolation()


func _en_pantalla(e: Luchador, alto := 1.0) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(e.global_position + Vector3.UP * alto)


## Toque corto. El juego lo mide con el reloj de verdad: si el servidor se atasca a medias ya no es corto, y se repite
func _toque(p: Vector2, dedo := 3) -> void:
	for intento in 6:
		_toca(dedo, p, true)
		await get_tree().process_frame
		var ms := Time.get_ticks_msec()
		await get_tree().process_frame
		_toca(dedo, p, false)
		await get_tree().process_frame
		ms = Time.get_ticks_msec() - ms
		await get_tree().process_frame
		if ms < 280:
			return
		print("ATASCO: un toque de %d ms, se repite" % ms)


func _tecla(k: Key) -> void:
	for baja in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = baja
		Input.parse_input_event(e)
		await _espera(2)


func _quietos(si: bool) -> void:
	for e: Enemigo in juego.enemigos:
		e.set_physics_process(not si)


func _sana(e: Enemigo) -> void:
	e.vida = e.vida_maxima
	e._hace = Enemigo.Hace.ESPERA
	e._pausa = 0.0


## Calculado aparte: el que forma menos angulo con la direccion de la camara
func _mas_centrado() -> Enemigo:
	var cam := get_viewport().get_camera_3d()
	var mejor: Enemigo
	var menos := 9.0
	for e: Enemigo in juego.enemigos:
		var d := cam.global_transform.affine_inverse() * (e.global_position + Vector3.UP)
		if absf(atan2(d.x, -d.z)) < menos:
			menos = absf(atan2(d.x, -d.z))
			mejor = e
	return mejor


func _corre() -> void:
	j = juego.jugador
	b = juego.botonera
	s = juego.seleccion
	peg = juego.enemigos[0]
	lan = juego.enemigos[1]
	await _espera(40)
	await _foto("01_automatico")
	await _prueba_seleccion()
	await _prueba_sin_objetivo()
	await _prueba_prensa()
	await _prueba_despues()
	await _prueba_lanzador()
	await _prueba_antes_de_tiempo()
	await _secuencia()


## Fotos seguidas de un lanzamiento normal, con el enemigo a unos metros y nada por medio
func _secuencia() -> void:
	_tecnica().recarga = 0.0
	juego.camara.guinada = j.rumbo + PI - 0.12
	_sana(peg)
	_sana(lan)
	lan.despierto = false
	_pon(lan, -2.4, 11.0)
	_pon(peg, 1.0, 5.2)
	s.elige(peg)
	await _espera(25)
	await _foto("20_marca")
	await _toque(b.centro(BOTON), 1)
	var p := _prensa()
	var fotos := {10: "21_brota", 40: "22_formado", 105: "23_aprieta", 135: "24_de_rodillas", 162: "25_se_cierra"}
	while is_instance_valid(p) and p.bloquea():
		var c := roundi(p._t * 60.0)
		if fotos.has(c):
			await _foto(fotos[c])
			fotos.erase(c)
		await get_tree().process_frame
	for k in 5:
		await _foto(["26_aplasta", "27_destello", "28_trozos", "29_grietas", "30_se_levanta"][k])
		await _espera([2, 5, 8, 22, 0][k])
	_comprueba("la secuencia acaba con el golpe dado", is_equal_approx(peg.vida, peg.vida_maxima - Prensa.DANO))


func _prueba_seleccion() -> void:
	_quietos(true)
	_comprueba("empieza sin nadie elegido", s.elegido == null)
	_pon(peg, -0.5, 8.0)
	_pon(lan, 1.7, 9.5)
	await _espera(3)
	_comprueba("sin eleccion coge al mas centrado (el pegador)", s.objetivo() == peg and _mas_centrado() == peg)
	_pon(peg, -1.7, 8.0)
	_pon(lan, 0.3, 9.5)
	await _espera(3)
	_comprueba("si cambian de sitio, al otro (el lanzador)", s.objetivo() == lan and _mas_centrado() == lan)
	_pon(peg, -1.6, 7.5)
	_pon(lan, 1.7, 10.0)
	await _espera(3)
	var vacio := Vector2(b.size.x * 0.56, b.size.y * 0.18)
	for e: Enemigo in [peg, lan]:
		var p := _en_pantalla(e)
		await _toque(p)
		_comprueba("tocar al enemigo %d en (%.0f, %.0f) lo elige%s" % [juego.enemigos.find(e), p.x, p.y, ", tambien en la zona del joystick" if p.x < b.size.x * 0.45 else ""], s.elegido == e and s.objetivo() == e)
		await _espera(20)
		await _foto("02_elegido_%d" % juego.enemigos.find(e))
		await _toque(p)
		_comprueba("tocarlo otra vez lo suelta", s.elegido == null)
	# un dedo que se queda puesto no es un toque, ni en la zona de la camara ni en la del joystick
	for e: Enemigo in [peg, lan]:
		_toca(3, _en_pantalla(e), true)
		await _espera(2)
		OS.delay_msec(400)
		_toca(3, _en_pantalla(e), false)
		await _espera(2)
		_comprueba("dejar el dedo puesto sobre el enemigo %d no lo elige" % juego.enemigos.find(e), s.elegido == null)
	# pasar de uno a otro sin soltar
	await _toque(_en_pantalla(peg))
	await _toque(_en_pantalla(lan))
	_comprueba("tocar a otro cambia la eleccion", s.elegido == lan)
	await _toque(vacio)
	_comprueba("tocar el vacio lo suelta", s.elegido == null)
	# el pulgar no acierta: a un lado y por encima de la cabeza
	await _toque(_en_pantalla(lan) + Vector2(58.0, 0.0))
	_comprueba("un toque a 58 unidades del cuerpo tambien vale", s.elegido == lan)
	await _toque(Vector2(b.size.x * 0.1, b.size.y * 0.86))
	_comprueba("un toque en el joystick no suelta al elegido", s.elegido == lan)
	_toca(3, vacio, true)
	await _mueve(3, vacio, vacio + Vector2(40, 0), 4)
	_toca(3, vacio + Vector2(40, 0), false)
	await _espera(2)
	_comprueba("arrastrar la camara no suelta al elegido", s.elegido == lan)
	await _toque(vacio)
	# teclado
	await _tecla(KEY_F)
	var uno := s.elegido
	await _tecla(KEY_T)
	_comprueba("F y T pasan de un enemigo al siguiente", uno != null and s.elegido != null and s.elegido != uno)
	# en modo fisico solo se marca lo que se elige a mano
	await _toque(b.caja_selector().position + Vector2(40, 38))
	await _espera(2)
	var elegida := s._aro.visible
	s.elige(null)
	await _espera(2)
	_comprueba("en modo fisico se ve la marca del elegido y no la automatica", elegida and not s._aro.visible and s.objetivo() != null)
	await _toque(b.caja_selector().position + Vector2(200, 38))
	_comprueba("y al volver a fruta reaparece", s._aro.visible and j.repertorio.modo == Repertorio.Modo.FRUTA)
	# lejos y caido
	s.elige(lan)
	_pon(lan, 0.4, 20.0)
	await _espera(12)
	await _foto("03_lejos")
	_comprueba("a 20 m sigue elegido, pero no es objetivo ni se cambia por otro", s.elegido == lan and s.objetivo(16.0) == null)
	await _toque(b.centro(BOTON))
	_comprueba("lanzarlo asi avisa y no gasta recarga", j.repertorio.en_marcha() == null and _tecnica().recarga == 0.0 and _aviso("DEMASIADO LEJOS"))
	_pon(lan, 0.4, 26.0)
	await _espera(3)
	_comprueba("a 26 m se suelta solo", s.elegido == null)
	_pon(lan, 1.7, 9.0)
	_pon(peg, -1.0, 8.0)
	s.elige(lan)
	lan.vida = 0.0
	await _espera(3)
	_comprueba("si cae se suelta solo", s.elegido == null and s.objetivo() == peg)
	_sana(lan)
	_quietos(false)


func _aviso(que: String) -> bool:
	return juego.marcador._textos.any(func(t: Dictionary) -> bool: return t["que"] == que)


func _prueba_sin_objetivo() -> void:
	_quietos(true)
	_pon(peg, 3.0, 40.0)
	_pon(lan, -2.0, -6.0)   # detras de la camara
	await _espera(50)
	await _toque(b.centro(BOTON))
	_comprueba("sin objetivo no hay domo ni recarga, y avisa", _prensas().is_empty() and j.repertorio.en_marcha() == null and _tecnica().recarga == 0.0 and _aviso("SIN OBJETIVO"))
	await _espera(8)
	await _foto("04_sin_objetivo")
	_quietos(false)


func _bola(de: Luchador, desde: Vector3, hacia: Vector3) -> Proyectil:
	var q := Proyectil.new()
	q.de = de
	juego.add_child(q)
	q.global_position = desde
	q.reset_physics_interpolation()
	q.velocidad = (hacia - desde).normalized() * 11.0
	return q


## Coge al pegador en pleno golpe, pegado al jugador
func _prueba_prensa() -> void:
	lan.despierto = false
	_pon(lan, 2.2, 9.0)
	_pon(peg, 0.25, 1.6)
	_sana(peg)
	_sana(lan)
	j.vida = j.vida_maxima
	s.elige(peg)
	for k in 300:
		await get_tree().process_frame
		if peg._hace == Enemigo.Hace.ATACA and not peg._dado and peg._t > 0.12:
			break
	_comprueba("el pegador esta en mitad de un golpe", peg._hace == Enemigo.Hace.ATACA and not peg._dado)
	j.vida = j.vida_maxima
	var sitio := peg.global_position
	_toca(1, b.centro(BOTON), true)
	await _espera(1)
	_toca(1, b.centro(BOTON), false)
	await _espera(1)
	var p := _prensa()
	_comprueba("un toque lanza el domo sobre el elegido", p != null and p.cautivo == peg and peg.preso)
	if p == null:
		return
	var vida := peg.vida
	var radios: Array[float] = [p.radio_ahora()]
	var movido := 0.0
	var suelto := 0
	var dentro := 0.0
	var rapido := 0.0
	var baja := true
	var golpes := 0
	var otra := false
	var jug := 0.0
	var fotos := {14: "05_brota", 48: "06_formado", 118: "07_medio", 150: "08_aprieta", 170: "09_casi"}
	var joy := Vector2(210.0, b.size.y - 200.0)
	var cuadros := 0
	while is_instance_valid(p) and p.bloquea() and cuadros < 400:
		var c := roundi(p._t * 60.0)
		if fotos.has(c):
			await _foto(fotos[c])
			fotos.erase(c)
			if not is_instance_valid(p) or not p.bloquea():
				break
		# mientras dura: otro boton, el selector, y otra vez el mismo
		if c == 20:
			_toca(2, b.centro(0), true)
		elif c == 24:
			otra = otra or j.repertorio.en_marcha() != _tecnica() or get_tree().get_nodes_in_group(Barrera.GRUPO).size() != 1
			_toca(2, b.centro(0), false)
			_toca(4, b.caja_selector().position + Vector2(40, 38), true)
		elif c == 28:
			_toca(4, b.caja_selector().position + Vector2(40, 38), false)
			_toca(2, b.centro(BOTON), true)
		elif c == 32:
			_toca(2, b.centro(BOTON), false)
			otra = otra or j.repertorio.modo != Repertorio.Modo.FRUTA or get_tree().get_nodes_in_group(Barrera.GRUPO).size() != 1
		# andar contra el domo
		elif c == 54:
			_toca(0, joy, true)
			_mueve(0, joy, joy + Vector2(0, -110), 4)
		elif c == 100:
			_toca(0, joy + Vector2(0, -110), false)
		# uno de fuera metido dentro a la fuerza, y una bola de cada bando
		elif c == 60:
			lan.global_position = peg.global_position + Vector3(0.5, 0.0, 0.3)
		# un empujon al preso, como el que daria otra barrera
		elif c == 80:
			peg.global_position += Vector3(0.6, 0.0, 0.0)
			peg.empuje = Vector3(6.0, 0.0, 0.0)
		elif c == 104:
			_bola(j, j.pecho(), peg.pecho())
			_bola(lan, peg.pecho() + Vector3(4.0, 0.3, -1.0), peg.pecho())
		await get_tree().process_frame
		if not is_instance_valid(p) or not p.bloquea():
			break
		cuadros += 1
		radios.append(p.radio_ahora())
		baja = baja and radios[-1] <= radios[-2]
		movido = maxf(movido, Vector2(peg.global_position.x - sitio.x, peg.global_position.z - sitio.z).length())
		if peg.vida != vida:
			golpes += 1
		if not peg.preso or peg._hace != Enemigo.Hace.PRESO:
			suelto += 1
		if c > 12:
			for e: Luchador in [j, lan]:
				dentro = maxf(dentro, p.radio_ahora() + e.radio - Vector2(e.global_position.x - p.global_position.x, e.global_position.z - p.global_position.z).length())
			for n in juego.get_children():
				if n is Proyectil and n.global_position.distance_to(p.centro()) < p.radio_ahora() * 0.9:
					dentro = maxf(dentro, 9.0)
		if c > 56 and c < 100:
			rapido = maxf(rapido, Vector2(j.velocity.x, j.velocity.z).length())
			jug = maxf(jug, j.rapidez)
	var paradas := p.paradas if is_instance_valid(p) else 0
	_comprueba("dura %.2f s" % p._t, is_instance_valid(p) and absf(p._t - 3.0) < 0.01 and p._aplastado)
	_comprueba("encoge sin parar (%.2f -> %.2f m)" % [radios[0], radios[-1]], baja and radios[0] > 1.8 and radios[-1] < 0.5)
	var n := radios.size()
	_comprueba("primero despacio y al final deprisa (%.2f m el primer segundo, %.2f el ultimo)" % [radios[0] - radios[n / 3], radios[n * 2 / 3] - radios[-1]], radios[0] - radios[n / 3] < 0.3 and radios[n * 2 / 3] - radios[-1] > 0.7)
	_comprueba("el preso no se mueve ni a empujones (%.3f m) ni deja de estarlo" % movido, movido < 0.02 and suelto == 0)
	_comprueba("ni remata el golpe que tenia a medias (vida %.0f)" % j.vida, j.vida == j.vida_maxima)
	_comprueba("nadie ni nada de fuera entra (como mucho %.3f m), y para %d bolas" % [dentro, paradas], dentro < 0.06 and paradas == 2)
	_comprueba("no se puede lanzar otra cosa ni cambiar de modo", not otra)
	_comprueba("se anda a paso lento (%.2f m/s)" % jug, jug > 1.0 and jug < Jugador.TROTA * 0.6 + 0.02)
	_comprueba("el dano llega una vez y al final (%.0f -> %.0f)" % [vida, peg.vida], golpes == 0 and is_equal_approx(vida - peg.vida, Prensa.DANO))
	_comprueba("y lo suelta", not peg.preso)
	await _foto("10_aplasta")
	var lente: Camera3D = juego.camara.lente
	var tiembla := 0.0
	for k in 8:
		tiembla = maxf(tiembla, Vector2(lente.h_offset, lente.v_offset).length())
		await get_tree().process_frame
	_comprueba("la camara da una sacudida (%.3f m)" % tiembla, tiembla > 0.01)
	await _espera(3)
	await _foto("11_trozos")
	await _espera(8)
	await _foto("12_grietas")


func _prueba_despues() -> void:
	var t := _tecnica()
	_comprueba("empieza la recarga (%.1f s)" % t.recarga, t.recarga > 7.0 and t.recarga <= 8.0 and not t.activa)
	await _espera(40)
	_comprueba("no queda nada en escena", _prensas().is_empty() and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
	_comprueba("la camara vuelve a su sitio", juego.camara.lente.h_offset == 0.0 and juego.camara.lente.v_offset == 0.0 and juego.camara.aleja == 0.0)
	_comprueba("el enemigo recupera su forma", peg._modelo.scale.is_equal_approx(Vector3.ONE) and peg._modelo.position == Vector3.ZERO and is_zero_approx(peg._modelo.rotation.z))
	_comprueba("un golpe solo: conserva la vida que le quedaba (%.0f)" % peg.vida, is_equal_approx(peg.vida, peg.vida_maxima - Prensa.DANO))
	await _toque(b.centro(BOTON))
	_comprueba("en recarga no se lanza", _prensas().is_empty() and not t.activa)
	var ataca := 0
	var antes := 0
	var p0 := peg.global_position
	var lejos := 0.0
	for k in 420:
		await get_tree().process_frame
		lejos = maxf(lejos, p0.distance_to(peg.global_position))
		if peg._hace == Enemigo.Hace.ATACA and antes != Enemigo.Hace.ATACA:
			ataca += 1
		antes = peg._hace
	await _foto("13_despues")
	_comprueba("el enemigo vuelve a su vida: anda (%.1f m) y pega (%d veces)" % [lejos, ataca], lejos > 0.3 and ataca >= 2 and j.vida < j.vida_maxima)
	for k in 120:
		if t.recarga <= 0.0:
			break
		await get_tree().process_frame
	_comprueba("a los 8 s se puede lanzar otra vez", t.puede())


## Ahora al lanzador, con la bola a punto de salir, y con el pegador suelto por fuera. Este golpe lo tumba
func _prueba_lanzador() -> void:
	_sana(peg)
	_sana(lan)
	lan.despierto = true
	_pon(lan, 0.8, 7.0)
	_pon(peg, -3.0, 5.0)
	lan.vida = 40.0
	s.elige(null)
	await _toque(_en_pantalla(lan))
	_comprueba("se elige al lanzador tocandolo en marcha", s.elegido == lan)
	for k in 300:
		await get_tree().process_frame
		if lan._hace == Enemigo.Hace.ATACA and not lan._dado and lan._t > 0.35:
			break
	var bolas := juego.get_children().filter(func(q: Node) -> bool: return q is Proyectil).size()
	await _toque(b.centro(BOTON), 1)
	var p := _prensa()
	_comprueba("coge al lanzador con la bola en la mano", p != null and p.cautivo == lan)
	var nuevas := 0
	var ataca := 0
	while is_instance_valid(p) and p.bloquea():
		await get_tree().process_frame
		nuevas = maxi(nuevas, juego.get_children().filter(func(q: Node) -> bool: return q is Proyectil).size() - bolas)
		if peg._hace == Enemigo.Hace.ATACA:
			ataca += 1
		if is_instance_valid(p) and roundi(p._t * 60.0) == 100:
			await _foto("14_lanzador")
	_comprueba("la bola no llega a salir, y el otro sigue pegando", nuevas == 0 and ataca > 0)
	await _espera(1)
	_comprueba("con menos de 45 de vida, cae (%.0f)" % lan.vida, lan.vida == 0.0 and lan._hace == Enemigo.Hace.CAIDO and s.elegido == null)
	await _espera(30)
	await _foto("15_caido")
	await _espera(300)
	_comprueba("y se levanta como siempre, con la vida llena", lan.vida == lan.vida_maxima and lan.en_pie() and lan._modelo.scale.is_equal_approx(Vector3.ONE))


func _prueba_antes_de_tiempo() -> void:
	var t := _tecnica()
	t.recarga = 0.0
	_sana(lan)
	_pon(lan, 0.5, 6.0)
	s.elige(lan)
	await _espera(2)
	await _toque(b.centro(BOTON), 1)
	await _espera(60)
	var p := _prensa()
	_comprueba("otro domo en marcha", p != null and t.activa)
	lan.recibe(500.0, Vector3.FORWARD)
	await _espera(3)
	_comprueba("si el preso cae antes, el domo se rompe y la tecnica acaba", _prensa() == null and not t.activa and j.repertorio.en_marcha() == null and not lan.preso and j._postura_meta == 0.0)
	await _espera(5)
	await _foto("16_se_rompe")
	await _espera(40)
	_comprueba("sin dejar nada", _prensas().is_empty())
	# uno que desaparece
	t.recarga = 0.0
	var e := Enemigo.new()
	e.objetivo = j
	e.marcador = juego.marcador
	juego.add_child(e)
	_pon(e, 0.5, 5.0)
	s.elige(e)
	await _espera(2)
	await _toque(b.centro(BOTON), 1)
	_comprueba("coge al recien llegado", _prensa() != null and _prensa().cautivo == e)
	await _espera(50)
	e.queue_free()
	await _espera(4)
	_comprueba("si el preso desaparece, tambien acaba", _prensa() == null and not t.activa and s.elegido == null)
	await _espera(40)
	_comprueba("y no queda nada en escena", _prensas().is_empty() and get_tree().get_nodes_in_group(Barrera.GRUPO).is_empty())
