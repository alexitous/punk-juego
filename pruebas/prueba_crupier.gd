extends "res://pruebas/duelo_comun.gd"
## La pelea con el crupier de Cubilete: lo comun a todos los duenos y lo suyo, el envite (TecnicaEnvite, Envite, LluviaDeMonedas): si nadie toca el dado, seis y llueven
## monedas; de un golpe, uno y se queda vendido; el rojo revienta. PARTES=basico,avisos,envite,deja,pista,gana,pierde,embarca,fotos. ISLA=cubilete: en la suya; sin ella, en Albada.

const FICHA := {"dueno": {"es": "crupier", "quien": "El crupier", "fruta": "azar", "nivel": 34}, "pista": Vector3(0.0, 0.0, 4.0)}

var el: Crupier
var tec: TecnicaEnvite


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["envite", _el_envite], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 34


## Lo que grita cuando sale un seis lleva el color del envite, pero no anuncia ningun ataque suyo: lo que viene se ve en el suelo
func _escucha() -> void:
	super()
	duelo.dueno.canta.connect(func(que: String, _c: Color, _s: float) -> void:
		if que.begins_with("¡Seis!"):
			oidos.pop_back())


func _de_nuevo(fase := 0, metros := 7.0) -> void:
	el._recoge()
	el.fase = fase
	el.vida = el.vida_maxima
	el.cabeza.olvida()
	el._aturdido = 0.0
	el.a_salvo = 0.0
	el.global_position = duelo.global_position
	el.empuje = Vector3.ZERO
	el.rapidez = 0.0
	el.reset_physics_interpolation()
	j.vida = j.vida_maxima
	j._aturdido = 0.0
	j.entrada.vector = Vector2.ZERO
	_a(metros)
	await _espera(3)
	el.cabeza._pausa = 90.0


## Echa uno y espera a que baile
func _echa() -> Envite:
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return is_instance_valid(tec.envite) and tec.envite.fase == Envite.Fase.BAILA, 200)
	el.cabeza._pausa = 90.0
	return tec.envite


func _pega(n: Envite.Dado) -> void:
	n.recibe(5.0, Vector3.FORWARD, 1.0)


func _rojo(e: Envite) -> Envite.Dado:
	for n in e.dados:
		if n.cargado:
			return n
	return null


func _el_envite() -> void:
	await _otra_visita()
	el = duelo.dueno
	tec = el.envite()
	juego.entrada.set_process(false)
	_a(7.0)
	await _espera(100)
	j.intocable = false
	j.dotes = null
	j.regenera = 0.0
	var con := []
	j.golpeado.connect(func(_c: float, _d: Vector3) -> void: con.append(Autoria.id))
	# un golpe
	for f in 3:
		await _de_nuevo(f)
		var antes := [el.unos, el.seises]
		var e := await _echa()
		_comprueba("fase %d: echa %d y se puede ir a por el (a %.1f m de quien juega y %.1f del centro)" % [f, e.dados.size(), _entre(e.bueno, j), _a_cuanto(e.bueno)], e.dados.size() == (1 if f == 0 else 2) and e.dados.all(func(n: Envite.Dado) -> bool: return not n.intocable and _a_cuanto(n) < 12.0 and _entre(n, j) < 6.5))
		await _espera(50)
		_pega(e.bueno)
		await _hasta(func() -> bool: return el.unos > antes[0] or el.seises > antes[1], 120)
		await _espera(2)
		_comprueba("   de un golpe sale un uno: vendido %.1f s y lo que recibe, por %.2f" % [el._tonto, el.encaja], el.unos == antes[0] + 1 and el.seises == antes[1] and el._tonto > 2.5 and is_equal_approx(el.encaja, Crupier.TIERNO) and not el.puede_actuar())
		await _espera(roundi(Crupier.SIN_BLANCA * 60.0) + 8)
		_comprueba("   se repone, y no queda ningun dado", el._tonto <= 0.0 and is_equal_approx(el.encaja, 1.0) and tec.envite == null and _dados() == 0)
		_comprueba("   y tarda en echar otro (%.1f s)" % tec.recarga, tec.recarga > 3.0 and tec.recarga < 12.0)
	# nadie lo toca
	for quieto: bool in [true, false]:
		await _de_nuevo(0)
		var antes := el.seises
		var e := await _echa()
		j.vida = j.vida_maxima
		con.clear()
		var k := 0
		while el.seises == antes and k < 500:
			await get_tree().physics_frame
			k += 1
		_comprueba("si nadie le da cae en seis a los %.1f s" % (k / 60.0), el.seises == antes + 1 and k > 180 and k < 330)
		if not quieto:
			j.entrada.vector = Vector2(1.0, 0.0)
		await _hasta(func() -> bool: return not is_instance_valid(el.lluvia), 400)
		j.entrada.vector = Vector2.ZERO
		var quita := 1.0 - j.vida / j.vida_maxima
		var dan := con.count("monedas")
		_comprueba("   y llueven monedas: %s le dan %d y le quitan el %.0f %%" % ["quieto" if quieto else "corriendo", dan, quita * 100.0], (dan >= 2 and quita < 0.75) if quieto else dan <= 1)
	# el rojo
	await _de_nuevo(1)
	var antes := [el.unos, el.seises, el.reventados]
	var e := await _echa()
	var rojo := _rojo(e)
	j.global_position = rojo.global_position + Vector3(1.3, 0.0, 0.0)
	j.reset_physics_interpolation()
	j.vida = j.vida_maxima
	con.clear()
	await _espera(2)
	_pega(rojo)
	await _espera(3)
	_comprueba("el rojo revienta: quita el %.0f %% %s" % [100.0 - 100.0 * j.vida / j.vida_maxima, con], el.reventados == antes[2] + 1 and "cargado" in con and j.vida < j.vida_maxima and j.en_pie())
	await _hasta(func() -> bool: return el.seises > antes[1], 90)
	_comprueba("   y el otro cae en seis", el.seises == antes[1] + 1 and el.unos == antes[0])
	# en la tercera se cambian de sitio
	await _de_nuevo(2)
	e = await _echa()
	var veces := 0
	var era := e.bueno.sitio
	var cerca := INF
	for k in 200:
		await get_tree().physics_frame
		if not is_instance_valid(e) or e.fase != Envite.Fase.BAILA:
			break
		cerca = minf(cerca, _entre(e.dados[0], e.dados[1]))
		if e.bueno.sitio != era:
			era = e.bueno.sitio
			veces += 1
	_comprueba("en la tercera se cambian de sitio %d veces, sin tropezar (%.1f m)" % [veces, cerca], veces >= 2 and cerca > 0.9)
	# un golpe de verdad, con Auto
	await _de_nuevo(0, 6.0)
	antes = [el.unos, el.seises]
	e = await _echa()
	j.piloto.pulsa()
	var paso := await _hasta(func() -> bool: return el.unos > antes[0] or el.seises > antes[1], 420)
	j.piloto.suelta()
	_comprueba("con Auto puesto el envite se resuelve solo (%d unos, %d seises)" % [el.unos - antes[0], el.seises - antes[1]], paso)
	# de repente
	await _de_nuevo(1)
	e = await _echa()
	_a(31.0)
	await _espera(4)
	_comprueba("si quien juega se va, se lleva los dados", duelo.fase == Duelo.Fase.ESPERA and tec.envite == null and _dados() == 0)
	_a(7.0)
	await _espera(100)
	await _de_nuevo(1)
	e = await _echa()
	await _espera(20)
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(6)
	_comprueba("y si lo tumban, tambien", tec.envite == null and _dados() == 0)
	await _espera(280)
	_comprueba("y no queda nada por ahi", get_tree().get_nodes_in_group(Luchador.GRUPO).filter(func(n: Node) -> bool: return n is Envite.Dado).is_empty())
	juego.entrada.set_process(true)


## Los que se ven
func _dados() -> int:
	return get_tree().get_nodes_in_group(Luchador.GRUPO).filter(func(n: Node) -> bool: return n is Envite.Dado and (n as Envite.Dado).pieza.visible).size()


func _entre(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


func _a_cuanto(a: Node3D) -> float:
	return Vector2(a.global_position.x - duelo.global_position.x, a.global_position.z - duelo.global_position.z).length()


# ---------------------------------------------------------------- fotos

func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false
	juego.entrada.set_process(false)
	await _otra_visita()
	for b: Bot in _demas():
		b.pelea = false
	el = duelo.dueno
	tec = el.envite()
	_a(11.0)
	el.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(7.0)
	await _espera(100)
	j.dotes = null
	j.intocable = true
	await _de_nuevo(0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return el.cabeza._cantada == tec, 60)
	await _espera(20)
	await _foto("2_hagan_juego")
	await _hasta(func() -> bool: return is_instance_valid(tec.envite) and tec.envite._t > Envite.VUELA * 0.5, 200)
	await _foto("3_vuela")
	await _hasta(func() -> bool: return tec.envite.fase == Envite.Fase.BAILA and tec.envite._t > 0.9, 200)
	el.cabeza._pausa = 90.0
	await _foto("4_baila")
	_pega(tec.envite.bueno)
	await _espera(14)
	await _foto("5_salta")
	await _espera(24)
	await _foto("6_uno")
	await _de_nuevo(0)
	var e := await _echa()
	await _hasta(func() -> bool: return el.seises > 0, 400)
	await _espera(10)
	await _foto("7_seis")
	await _espera(58)
	await _foto("8_llueven")
	await _de_nuevo(2)
	e = await _echa()
	await _espera(60)
	await _foto("9_el_rojo")
	_pega(_rojo(e))
	await _espera(8)
	await _foto("10_revienta")
	await _espera(200)
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	await _foto("11_caido")
	juego.entrada.set_process(true)
