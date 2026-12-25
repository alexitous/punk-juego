extends "res://pruebas/prueba_duelo.gd"
## La pelea con la encuadernadora de Cuartilla: lo comun a todos los duenos, de prueba_duelo, y lo suyo: avisa con el dibujo y el color, nunca con palabras; el trile
## (Trile) no dice de ninguna manera donde esta, acertar la aturde y fallar saca un recorte (Recorte), que no es nadie.
## PARTES=basico,avisos,trile,deja,gana,pierde,embarca,fotos. ISLA=cuartilla: en la suya; sin ella, en la plaza de Albada.

const FICHA := {"dueno": {"es": "encuadernadora", "quien": "La encuadernadora", "fruta": "pliego", "nivel": 14}, "pista": Vector3(0.0, 0.0, 4.0)}

var ella: Encuadernadora


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["trile", _el_trile], ["deja", _se_va], ["corta", _a_medio_trile], ["gana", _la_tumba], ["mapa", _el_mapa], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 14


func _bien_caida() -> bool:
	return _de_pie().is_empty() and duelo.dueno._modelo.visible


func _de_pie() -> Array:
	return (duelo.dueno as Encuadernadora).recortes.filter(func(r: Recorte) -> bool: return r.en_pie())


# ---------------------------------------------------------------- los avisos

func _escucha() -> void:
	oidos.clear()
	hechos.clear()
	_hacia = null
	duelo.dueno.canta.connect(func(que: String, c: Color, _s: float) -> void:
		if c != Dueno.NEUTRO:
			oidos.append({"que": que, "tinte": c, "cuando": _cuadro, "fase": duelo.dueno.fase, "figura": duelo.dueno.figura}))
	_oye = true


func _avisos() -> void:
	await _otra_visita()
	ella = duelo.dueno
	juego.entrada.set_process(false)
	_escucha()
	_a(8.0)
	for f in 3:
		if f > 0:
			ella.vida = ella.vida_maxima * (Dueno.FASES[f - 1] + 0.01)
			await _hasta(func() -> bool: return ella.trile == null, 900)
			ella.recibe(ella.vida_maxima * 0.02, Vector3.FORWARD, 0.0)
			_comprueba("cambia de fase (%d) y se lee: %s" % [ella.fase, juego.barra_dueno._consejo], ella.fase == f and juego.barra_dueno._consejo != "")
			oidos.clear()
			hechos.clear()
		for k in 3:
			ella.vida = maxf(ella.vida, ella.vida_maxima * ([1.0, 0.49, 0.19][f] as float))
			await _corretea(25.0)
		_mira_lo_oido(["entera", "a media vida", "al final"][f], f, false)
	_oye = false
	juego.entrada.set_process(true)


func _mira_lo_oido(como: String, en_fase: int, _miente: bool) -> void:
	var suyos := hechos.filter(func(h: Dictionary) -> bool: return h["fase"] == en_fase and not h["aviso"].is_empty())
	var mal := suyos.filter(func(h: Dictionary) -> bool: return h["aviso"]["tinte"] != ella.tinte(h["cual"]) or h["aviso"]["figura"] != h["cual"])
	var tarde := suyos.filter(func(h: Dictionary) -> bool: return h["cuando"] - h["aviso"]["cuando"] < CabezaDueno.AVISA[en_fase] * 60.0 - 2.0 or h["cuando"] - h["aviso"]["cuando"] > 120)
	var distintas := {}
	for h: Dictionary in suyos:
		distintas[h["cual"].id] = distintas.get(h["cual"].id, 0) + 1
	_comprueba("%s: %d ataques, todos con su aviso %s" % [como, suyos.size(), JSON.stringify(distintas)], suyos.size() >= 8 and hechos.size() - suyos.size() <= 1 and distintas.size() >= 4 and distintas.has("caja"))
	_comprueba("%s: el color y el dibujo son los del ataque que viene (%d mal) y avisa con tiempo (%d tarde)" % [como, mal.size(), tarde.size()], mal.is_empty() and tarde.is_empty())


# ---------------------------------------------------------------- el trile

func _saca_el_trile(hasta := Trile.Fase.MIRA) -> Trile:
	await _hasta(func() -> bool: return ella.trile == null and ella.puede_actuar(), 900)
	(ella.cabeza as CabezaEncuadernadora).al_trile(0.0)
	await _hasta(func() -> bool: return ella.trile != null, 400)
	await _hasta(func() -> bool: return ella.trile == null or ella.trile.fase >= hasta, 600)
	return ella.trile


func _el_trile() -> void:
	await _otra_visita()
	ella = duelo.dueno
	_a(6.0)
	await _espera(100)
	_comprueba("los tres recortes estan hechos, fuera y sin que se vean", ella.recortes.size() == 3 and _de_pie().is_empty() and ella.recortes.all(func(r: Recorte) -> bool: return not r._modelo.visible))
	for r: Recorte in ella.recortes:
		r.pelea = false      # solo se mira si salen
	var cerca := ella.global_position + Vector3(0.6, 0.0, 0.9)
	j.global_position = Vector3(cerca.x, 0.0, cerca.z)
	j.intocable = false
	var t := await _saca_el_trile()
	j.regenera = 0.0
	_comprueba("caen tres cajas y ella no esta por ninguna parte", t != null and t.cajas.size() == 3 and not ella._modelo.visible and ella.oculto and ella.intocable)
	if t == null:
		return
	await _espera(3)
	_comprueba("ni en el mapa, ni la marca, ni sus barras", not juego.minimapa._corona.visible and juego.seleccion.objetivo() == null and not juego.marcador._puestas.has(ella) and not t.cajas.any(func(c: Trile.Caja) -> bool: return juego.marcador._puestas.has(c)))
	await _espera(30)
	var medio := (t.cajas[0].global_position + t.cajas[1].global_position + t.cajas[2].global_position) / 3.0
	_comprueba("el aire aparta a quien este en medio (a %.1f m)" % Vector2(j.global_position.x - medio.x, j.global_position.z - medio.z).length(), Vector2(j.global_position.x - medio.x, j.global_position.z - medio.z).length() > 2.0)
	var juntas := INF
	var lejos := 0.0
	while is_instance_valid(t) and t.fase < Trile.Fase.ELIGE:
		await get_tree().physics_frame
		lejos = maxf(lejos, ella.global_position.distance_to(t.buena.global_position))
		for a in 3:
			for b in a:
				juntas = minf(juntas, t.cajas[a].global_position.distance_to(t.cajas[b].global_position))
	_comprueba("se cambian %d veces sin atravesarse (%.2f m lo mas juntas) y ella va siempre en la suya (%.2f m)" % [t.cambios, juntas, lejos], t.cambios == 2 and juntas > 1.0 and lejos < 0.25)
	await _espera(2)
	_comprueba("ahora se pueden elegir, y ella no", t.cajas.all(func(c: Trile.Caja) -> bool: return not c.intocable and not c.sin_senas) and ella.sin_senas and (juego.seleccion.objetivo() == null or juego.seleccion.objetivo() is Trile.Caja))
	# fallar
	var pr := j.progreso
	var antes := [pr.total, JSON.stringify(pr.encargos.a_datos()) if pr.encargos.has_method("a_datos") else ""]
	var falsa: Trile.Caja = t.cajas.filter(func(c: Trile.Caja) -> bool: return c != t.buena)[0]
	var alli := falsa.global_position
	_pega(falsa)
	await _espera(3)
	_comprueba("de la que no es salta un recorte, alli mismo (%.2f m), y siguen dos" % (_de_pie()[0].global_position.distance_to(alli) if not _de_pie().is_empty() else 99.0), _de_pie().size() == 1 and _de_pie()[0].global_position.distance_to(alli) < 0.8 and t.cajas.size() == 2)
	await _espera(30)
	var r: Recorte = _de_pie()[0]
	_comprueba("plano (%.2f de grueso), a la vista y sin barra" % r._modelo.scale.z, r._modelo.visible and r._modelo.scale.z < 0.1 and r._modelo.scale.x > 0.9 and not juego.marcador._puestas.has(r))
	_pega(r)
	await _espera(3)
	_comprueba("de un golpe se arruga, y no da nada (+%.0f)" % (pr.total - antes[0]), _de_pie().is_empty() and not r._modelo.visible and pr.total == antes[0])
	# acertar
	var vida := ella.vida
	_pega(t.buena)
	await _espera(3)
	_comprueba("en la suya la pillan: aturdida %.1f s, a la vista, y recibe %.1f veces" % [ella._aturdido, ella.encaja], ella._aturdido > 2.0 and ella._modelo.visible and not ella.oculto and not ella.intocable and not ella.sin_senas and is_equal_approx(ella.encaja, Encuadernadora.TIERNA))
	_comprueba("no quedan cajas, y el golpe que la abre no la hiere (%.0f)" % (vida - ella.vida), _cajas().is_empty() and ella.vida == vida)
	await _espera(roundi(Encuadernadora.PILLADA * 60.0) + 12)
	_comprueba("y se repone", ella.puede_actuar() and is_equal_approx(ella.encaja, 1.0) and ella._tonta <= 0.0)
	# nadie elige
	t = await _saca_el_trile()
	await _hasta(func() -> bool: return ella.trile == null, 900)
	await _espera(3)
	_comprueba("si nadie elige sale entera, y con ella dos recortes (%d)" % _de_pie().size(), ella._aturdido <= 0.0 and ella._modelo.visible and not ella.sin_senas and _de_pie().size() == 2 and _cajas().is_empty())
	# las tres de un golpe
	for q: Recorte in _de_pie():
		_pega(q)
	t = await _saca_el_trile(Trile.Fase.ELIGE)
	for c: Trile.Caja in t.cajas.duplicate():
		if is_instance_valid(c):
			_pega(c)
	await _espera(4)
	_comprueba("un golpe que las rompe todas la pilla igual, con %d recortes" % _de_pie().size(), ella._aturdido > 2.0 and _cajas().is_empty() and _de_pie().size() <= 2)
	# donde acaba, al azar
	var salidas := {}
	for vez in 12:
		for q: Recorte in _de_pie():
			_pega(q)
		ella._aturdido = 0.0
		ella.fase = vez % 3
		t = await _saca_el_trile(Trile.Fase.ELIGE)
		if t == null:
			_comprueba("sale otro trile (%d)" % vez, false)
			return
		var fila := t._frente.cross(Vector3.UP)
		var orden := t.cajas.duplicate()
		orden.sort_custom(func(a: Trile.Caja, b: Trile.Caja) -> bool: return a.global_position.dot(fila) < b.global_position.dot(fila))
		salidas[orden.find(t.buena)] = salidas.get(orden.find(t.buena), 0) + 1
		_pega(t.buena)
		await _espera(4)
	_comprueba("acaba en cualquiera %s" % [salidas], salidas.size() >= 3)
	_comprueba("y no deja nada por ahi %s" % [_cajas()], _cajas().is_empty() and is_equal_approx(ella.encaja, Encuadernadora.TIERNA))


func _pega(a: Luchador) -> void:
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	a.recibe(12.0, Vector3.FORWARD, 0.0)
	Autoria.quita()


func _cajas() -> Array:
	return juego.get_children().filter(func(n: Node) -> bool: return (n is Trile and not n.is_queued_for_deletion()) or (n is Trile.Caja and (n as Trile.Caja).en_pie()))


## Se acaba la pelea con ella dentro de la caja
func _a_medio_trile() -> void:
	for cuando: Trile.Fase in [Trile.Fase.CAE, Trile.Fase.BARAJA, Trile.Fase.ELIGE]:
		await _otra_visita()
		ella = duelo.dueno
		_a(6.0)
		await _espera(100)
		await _saca_el_trile(cuando)
		_a(29.0)
		await _espera(5)
		_comprueba("si se va en %s: en su sitio (%.1f m), a la vista y sin cajas" % [Trile.Fase.keys()[cuando], ella.global_position.distance_to(duelo.global_position)], duelo.fase == Duelo.Fase.ESPERA and ella.global_position.distance_to(duelo.global_position) < 0.4
			and ella._modelo.visible and not ella.oculto and not ella.intocable and not ella.sin_senas and is_equal_approx(ella.encaja, 1.0) and _cajas().is_empty() and _de_pie().is_empty())
		_a(8.0)
		await _espera(5)
		_comprueba("y se puede volver a empezar", duelo.fase == Duelo.Fase.PELEA)


## Lo que se gana en Cuartilla y en ninguna otra: el mapa del Mar de Cobre
func _el_mapa() -> void:
	var pr := j.progreso
	pr.duenos.clear()
	pr.faros.clear()
	_comprueba("sin el mapa no se sabe nada de Cobre", pr.esconden().is_empty())
	var dicho := []
	var oye := func(que: Array) -> void: dicho.append(que)
	pr.premia.connect(oye)
	pr.tumba_dueno("cuartilla", "La encuadernadora")
	pr.premia.disconnect(oye)
	_comprueba("vencerla lo da: %s" % [dicho], dicho.size() == 1 and dicho[0] == ["¡Has tumbado a la encuadernadora!", "+1 punto de talento", "Y el mapa del Mar de Cobre"])
	var sabe := pr.esconden()
	var otras := sabe.keys().filter(func(id: String) -> bool: return CartaDatos.ISLAS[id]["zona"] != 1)
	_comprueba("dice quien manda en las %d de Cobre que tienen a alguien, y en ninguna mas %s" % [sabe.size(), otras], sabe.size() == 16 and otras.is_empty())
	_comprueba("con su fruta: %s · %s" % [sabe["yunque"]["dice"], sabe["luna_cobre"]["dice"]], sabe["yunque"]["dice"] == "manda la herrera, con la fruta Forja" and sabe["luna_cobre"]["dice"] == "manda el capitán de la mina, con una fruta" and sabe["lagar"]["dice"] == "manda el recaudador del vino")
	v.abre_carta()
	await _espera(6)
	v.carta.ensena("yunque")
	await _espera(12)
	await _foto("9_mapa")
	v.carta.cierra()
	await _espera(4)
	pr.duenos.clear()
	pr._regala()


# ---------------------------------------------------------------- fotos

func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false
	await _otra_visita()
	for b: Bot in _demas():
		b.pelea = false
	ella = duelo.dueno
	_a(11.0)
	ella.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(6.0)
	await _espera(30)
	await _foto("2_empieza")
	j.intocable = true
	var vistos := {}
	for k in 60 * 60:
		await get_tree().physics_frame
		var cual: Tecnica = (ella.cabeza as CabezaDueno)._cantada
		if cual != null and (ella.cabeza as CabezaDueno)._aviso < 0.45 and not vistos.has(cual.id):
			vistos[cual.id] = true
			_encuadra()
			await _foto("3_avisa_" + cual.id)
			if vistos.size() == 1:
				_a_su_lado(0.9)
				await _espera(2)
				await _foto("3_de_lado")
				_encuadra()
			if cual is TecnicaTrile:
				await _fotos_del_trile()
			else:
				await _hasta(func() -> bool: return ella._usa != null, 120)
				await _espera(14)
				await _foto("4_hace_" + cual.id)
		if vistos.size() >= 5:
			break
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	_encuadra()
	await _foto("8_caida")
	j.intocable = false


func _a_su_lado(angulo: float) -> void:
	var a := ella.rumbo + angulo
	j.camara.guinada = a
	j.global_position = ella.global_position + Vector3(sin(a), 0.0, cos(a)).rotated(Vector3.UP, 0.55) * 1.6
	j.reset_physics_interpolation()
	j.camara.coloca()


func _encuadra() -> void:
	var c := ella.global_position
	var d := j.global_position - c
	d.y = 0.0
	if d.length() < 5.0 or d.length() > 8.0:
		j.global_position = juego.escenario.sitio_libre(c + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * 6.5, 0.5)
		j.reset_physics_interpolation()
	j.camara.guinada = atan2(j.global_position.x - c.x, j.global_position.z - c.z)
	j.camara.coloca()


func _fotos_del_trile() -> void:
	await _hasta(func() -> bool: return ella.trile != null, 200)
	await _espera(18)
	await _foto("5_a_cae")
	await _hasta(func() -> bool: return ella.trile.fase == Trile.Fase.MIRA, 200)
	await _espera(14)
	await _foto("5_b_mira")
	await _hasta(func() -> bool: return ella.trile.fase == Trile.Fase.BARAJA and ella.trile._t > 0.26, 200)
	await _foto("5_c_baraja")
	await _hasta(func() -> bool: return ella.trile.fase == Trile.Fase.ELIGE, 400)
	await _espera(20)
	await _foto("5_d_elige")
	var t := ella.trile
	_pega(t.cajas.filter(func(c: Trile.Caja) -> bool: return c != t.buena)[0])
	await _espera(8)
	await _foto("5_e_fallo")
	await _espera(26)
	await _foto("5_f_recorte")
	var r: Recorte = _de_pie()[0] if not _de_pie().is_empty() else null
	if ella.trile != null:
		_pega(ella.trile.buena)
		await _espera(10)
		await _foto("5_g_acierto")
		await _espera(50)
		await _foto("5_h_aturdida")
	if r != null and r.en_pie():
		r.pelea = false
		await _espera(10)
		var lado := r.global_position + Vector3(cos(r.rumbo), 0.0, -sin(r.rumbo)) * 4.5
		j.global_position = juego.escenario.sitio_libre(lado, 0.5)
		j.reset_physics_interpolation()
		j.camara.guinada = atan2(j.global_position.x - r.global_position.x, j.global_position.z - r.global_position.z) + 0.25
		j.camara.coloca()
		await _espera(2)
		await _foto("5_i_de_lado")
