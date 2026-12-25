extends "res://pruebas/duelo_comun.gd"
## La pelea con la herrera de Yunque: lo comun a todos los duenos y lo suyo, el calor. Fria, los golpes le rebotan; atacando se pone al rojo y va a templarse a una pila (Pila,
## TecnicaAlAgua); si llega, el vapor quema; si le dan antes lo bastante, se dobla. PARTES=basico,avisos,calor,deja,pista,gana,pierde,embarca,fotos. ISLA=yunque: en la suya;
## sin ella, en Albada.

const FICHA := {"dueno": {"es": "herrera", "quien": "La herrera", "fruta": "forja", "nivel": 36}, "pista": Vector3(0.0, 0.0, 4.0)}

var ella: Herrera
var tec: TecnicaAlAgua


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["calor", _el_calor], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 36


## Que el golpe que la cambia de fase le llegue entero
func _sin_guardia() -> void:
	(duelo.dueno as Herrera).calor = 0.0
	duelo.dueno.vida -= duelo.dueno.vida_maxima * 0.02


## Sin nada a medias, en el centro, a esa temperatura y sin hacer nada mas que lo que se le mande
func _de_nuevo(calor: float, fase := 0, metros := 6.0) -> void:
	ella._recoge()
	ella.fase = fase
	ella.vida = ella.vida_maxima
	ella.cabeza.olvida()
	ella._aturdido = 0.0
	ella.a_salvo = 0.0
	for p in ella.pilas:
		p.agua = 1.0
	ella.global_position = duelo.global_position
	ella.empuje = Vector3.ZERO
	ella.rapidez = 0.0
	ella.reset_physics_interpolation()
	j.vida = j.vida_maxima
	j._aturdido = 0.0
	j.entrada.vector = Vector2.ZERO
	_a(metros)
	ella.cabeza._pausa = 90.0
	await _espera(3)
	ella.calor = calor


## Hasta que llegue al agua, se doble o pase ese rato. Cuantos segundos ha tardado
func _hasta_el_agua(hace := Callable()) -> float:
	var antes := [ella.templadas, ella.dobladas]
	var k := 0
	while ella.templadas == antes[0] and ella.dobladas == antes[1] and k < 900:
		if hace.is_valid():
			hace.call(k)
		await get_tree().physics_frame
		k += 1
	return k / 60.0


func _golpe(parte: float) -> float:
	var antes := ella.vida
	if ella.dotes != null:
		ella.dotes._cascara = 0.0
	ella.recibe(ella.vida_maxima * parte, Vector3.FORWARD, 0.0)
	return (antes - ella.vida) / ella.vida_maxima


func _el_calor() -> void:
	await _otra_visita()
	ella = duelo.dueno
	tec = ella.repertorio.fruta[1]
	juego.entrada.set_process(false)
	_comprueba("tiene tres pilas de agua en su pista: a %s m del centro" % [ella.pilas.map(func(p: Pila) -> float: return snappedf(_lejos_de(p.global_position), 0.1))], ella.pilas.size() == 3 and ella.pilas.all(func(p: Pila) -> bool: return _lejos_de(p.global_position) < 11.0 and juego.escenario.libre(p.global_position, 0.8)))
	_a(6.0)
	await _espera(100)
	j.intocable = false
	j.dotes = null
	j.regenera = 0.0
	# fria
	await _de_nuevo(0.0)
	var fria := _golpe(0.02)
	_comprueba("fria, un golpe del 2 %% le quita %.2f %% y la calienta (%.2f)" % [fria * 100.0, ella.calor], fria < 0.012 and fria > 0.0 and ella.calor > 0.02 and ella.calor < 0.2 and ella.rebotes > 0)
	# trabajando
	for f in 3:
		await _de_nuevo(0.0, f)
		var veces := 0
		while not ella.al_rojo() and veces < 8:
			ella.ha_atacado(ella.repertorio.fruta[0])
			veces += 1
		_comprueba("fase %d: con %d ataques se pone al rojo" % [f, veces], veces == [3, 3, 2][f])
	# al rojo
	for f in 3:
		await _de_nuevo(1.0, f, 5.0)
		var caen := [0]
		var rojo := _golpe(0.02)
		_comprueba("fase %d: al rojo, el mismo golpe le quita %.2f %%" % [f, rojo * 100.0], rojo > fria * 2.0)
		var sonado := await _hasta(func() -> bool: return ella.cabeza._cantada == tec or tec.activa, 60)
		await _espera(2)
		var cual := tec.pila
		_comprueba("   lo canta, y ya se ve a cual va: a %.1f m" % (cual.global_position.distance_to(ella.global_position) if cual != null else -1.0), sonado and cual != null and cual.llama and ella._carril.visible and cual.global_position.distance_to(ella.global_position) >= TecnicaAlAgua.LEJOS)
		j.vida = j.vida_maxima
		var tarda := await _hasta_el_agua(func(_k: int) -> void: caen[0] = maxi(caen[0], get_tree().get_nodes_in_group(Ascua.GRUPO).size()))
		_comprueba("   llega en %.1f s, se templa y deja la pila seca (%.2f)" % [tarda, cual.agua], ella.templadas > 0 and ella.calor == 0.0 and cual.agua < 0.05 and tarda > 1.8 and tarda < 5.0 and not ella._carril.visible)
		_comprueba("   por el camino caen %d ascuas" % caen[0], (caen[0] == 0) == (f == 0) and caen[0] <= 9)
		await _espera(20)
		ella.calor = 1.0
		await _hasta(func() -> bool: return tec.pila != null, 60)
		_comprueba("   y la siguiente vez va a otra", tec.pila != null and tec.pila != cual)
	# el vapor
	var con := []
	j.golpeado.connect(func(_c: float, _d: Vector3) -> void: con.append(Autoria.id))
	for metros: float in [2.0, 5.0]:
		await _de_nuevo(1.0)
		await _hasta(func() -> bool: return tec.activa, 120)
		var p := tec.pila.global_position
		var lado := (p - duelo.global_position).normalized().rotated(Vector3.UP, PI * 0.5)
		j.global_position = p + lado * metros
		j.reset_physics_interpolation()
		j.vida = j.vida_maxima
		con.clear()
		await _hasta_el_agua()
		await _espera(2)
		var quita := 1.0 - j.vida / j.vida_maxima
		_comprueba("el vapor, a %.0f m, quita %.0f %% %s" % [metros, quita * 100.0, con], quita < 0.45 and ("alagua" in con) == (metros < 3.0))
	# que no llegue
	for f in 3:
		await _de_nuevo(1.0, f, 4.0)
		var dobla := ella.dobladas
		var tarda := await _hasta_el_agua(func(k: int) -> void:
			if k % 20 == 0:
				_golpe(0.012))
		_comprueba("fase %d: dandole se dobla a los %.1f s y se queda vendida %.1f s, con lo que recibe por %.2f" % [f, tarda, ella._tonto, ella.encaja], ella.dobladas == dobla + 1 and ella._tonto > 2.5 and is_equal_approx(ella.encaja, Herrera.TIERNA) and not ella.puede_actuar() and not tec.activa and not ella._carril.visible)
		await _espera(70)
		_comprueba("   se va enfriando (%.2f)" % ella.calor, ella.calor > 0.2 and ella.calor < 0.8)
		await _espera(roundi(Herrera.DOBLADA * 60.0) - 60)
		_comprueba("   y se repone, fria", ella._tonto <= 0.0 and is_equal_approx(ella.encaja, 1.0) and ella.calor == 0.0)
	# aturdida a medio camino
	await _de_nuevo(1.0)
	await _hasta(func() -> bool: return tec.activa, 120)
	await _espera(20)
	ella.aturde(0.6)
	await _espera(6)
	_comprueba("si la aturden se para, y sigue al rojo", not tec.activa and ella.al_rojo() and not ella._carril.visible)
	await _espera(60)
	_comprueba("y vuelve a intentarlo", tec.activa or ella.cabeza._cantada == tec)
	# las ascuas queman, y se acaban
	await _de_nuevo(0.0, 1, 3.0)
	Ascua.cae(ella, j.global_position)
	j.vida = j.vida_maxima
	await _espera(100)
	var quemado := 1.0 - j.vida / j.vida_maxima
	_comprueba("quedarse encima de un ascua quita %.0f %% en segundo y medio" % (quemado * 100.0), quemado > 0.03 and quemado < 0.35)
	await _espera(200)
	_comprueba("y se borran solas", get_tree().get_nodes_in_group(Ascua.GRUPO).is_empty())
	# de repente
	await _de_nuevo(1.0, 1)
	await _hasta(func() -> bool: return tec.activa, 120)
	await _espera(60)
	_a(31.0)
	await _espera(4)
	_comprueba("si quien juega se va, vuelve fria a su sitio", duelo.fase == Duelo.Fase.ESPERA and ella.calor == 0.0 and not tec.activa and not ella._carril.visible)
	await _espera(70)
	_comprueba("y no quedan ascuas", get_tree().get_nodes_in_group(Ascua.GRUPO).is_empty())
	_a(6.0)
	await _espera(100)
	await _de_nuevo(1.0, 1)
	await _hasta(func() -> bool: return tec.activa, 120)
	await _espera(50)
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(75)
	_comprueba("ni si la tumban", not tec.activa and ella.calor == 0.0 and get_tree().get_nodes_in_group(Ascua.GRUPO).is_empty())
	await _espera(200)
	_comprueba("y cuando se va, las pilas con ella", not is_instance_valid(ella) or ella.pilas.all(func(p: Pila) -> bool: return not p.visible))
	juego.entrada.set_process(true)


func _lejos_de(p: Vector3) -> float:
	return Vector2(p.x - duelo.global_position.x, p.z - duelo.global_position.z).length()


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
	tec = ella.repertorio.fruta[1]
	_a(11.0)
	ella.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(6.0)
	await _espera(100)
	j.dotes = null
	j.intocable = true
	await _de_nuevo(0.0)
	_golpe(0.01)
	await _espera(4)
	await _foto("2_fria")
	ella.calor = 0.68
	await _espera(30)
	await _foto("3_a_medias")
	ella.calor = 1.0
	await _hasta(func() -> bool: return ella.cabeza._cantada == tec, 60)
	await _espera(24)
	await _foto("4_lo_canta")
	await _hasta(func() -> bool: return tec.activa, 120)
	await _espera(70)
	await _foto("5_corre")
	await _hasta_el_agua()
	await _espera(10)
	await _foto("6_vapor")
	await _de_nuevo(1.0, 1)
	await _hasta(func() -> bool: return tec.activa, 120)
	await _espera(110)
	await _foto("7_ascuas")
	await _hasta_el_agua(func(_k: int) -> void: _golpe(0.02))
	await _espera(28)
	await _foto("8_doblada")
	await _espera(200)
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	await _foto("9_caida")
	juego.entrada.set_process(true)
