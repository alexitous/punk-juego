extends "res://pruebas/duelo_comun.gd"
## La pelea con la sastra mayor de Ovillo: lo comun a todos los duenos y lo suyo, el hilo largo (Hebra). No deja alejarse y se acorta; se corta pasandolo por sus
## tijeras, y entonces se queda vendida; si no, da la puntada. PARTES=basico,avisos,hilo,deja,pista,gana,pierde,embarca,fotos. ISLA=ovillo: en la suya; sin ella, en Albada.

const FICHA := {"dueno": {"es": "sastra", "quien": "La sastra mayor", "fruta": "hilvan", "nivel": 31}, "pista": Vector3(0.0, 0.0, 4.0)}

var ella: Sastra
var tec: TecnicaHebra


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["hilo", _el_hilo], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 31


func _tira(fase := 0, metros := 6.0) -> void:
	ella.se_repone()
	ella.fase = fase
	ella.cabeza.olvida()
	for t in ella.repertorio.fruta:
		t.deja()
	await _espera(40)
	ella._aturdido = 0.0
	ella.global_position = duelo.global_position
	ella.reset_physics_interpolation()
	j._aturdido = 0.0
	j.vida = j.vida_maxima
	j.regenera = 0.0
	j.entrada.vector = Vector2.ZERO
	_a(metros)
	ella.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa and is_instance_valid(tec.hebra), 300)


func _hebra() -> Hebra:
	return tec.hebra if is_instance_valid(tec.hebra) else null


func _cosido() -> bool:
	return await _hasta(func() -> bool: return Hebra.sujeta(j) != null, 90)


## El joystick hacia ese punto, con la camara donde este
func _hacia_alli(p: Vector3) -> void:
	var d := p - j.global_position
	var g: float = j.camara.guinada
	j.entrada.vector = Vector2(d.x * cos(g) - d.z * sin(g), d.x * sin(g) + d.z * cos(g)).normalized() if p.is_finite() and Vector2(d.x, d.z).length() > 0.12 else Vector2.ZERO


## Hasta que se acabe, haciendo eso en cada cuadro. Devuelve cuanto ha durado, si se ha cortado, si lo ha cosido, y lo mas que se ha pasado del largo del hilo
func _que_acabe(hace: Callable) -> Array:
	var antes := [ella.cortados, ella.cosidos]
	var k := 0
	var pasa := 0.0
	while (tec.activa or Hebra.tendidas.any(func(x: Hebra) -> bool: return x.fase == Hebra.Fase.CORTADA)) and k < 900:
		var h := _hebra()
		if h != null and h.fase == Hebra.Fase.SUJETA:
			pasa = maxf(pasa, Vector2(j.global_position.x - h.cabo().x, j.global_position.z - h.cabo().z).length() - h._largo)
		hace.call()
		await get_tree().physics_frame
		k += 1
	j.entrada.vector = Vector2.ZERO
	return [k / 60.0, ella.cortados > antes[0], ella.cosidos > antes[1], pasa]


func _el_hilo() -> void:
	await _otra_visita()
	ella = duelo.dueno
	tec = ella.repertorio.fruta[2]
	juego.entrada.set_process(false)
	_a(6.0)
	await _espera(100)
	j.intocable = false
	j.dotes = null
	# quieto
	await _tira()
	_comprueba("la aguja le da y se clava, con dos tijeras a los lados", await _cosido() and _hebra().tijeras.size() == 2 and _hebra().clavo.is_finite())
	var h := _hebra()
	_comprueba("las tijeras no salen ya puestas en el hilo: a %.1f y %.1f m de el" % [_a_la_linea(h, 0), _a_la_linea(h, 1)], minf(_a_la_linea(h, 0), _a_la_linea(h, 1)) > 1.2)
	var vida := j.vida
	var r := await _que_acabe(func() -> void: pass)
	_comprueba("quieto: a los %.1f s lo cose y le quita %.0f %% de la vida" % [r[0], (vida - j.vida) / j.vida_maxima * 100.0], r[2] and not r[1] and vida > j.vida and j.en_pie())
	await _espera(40)
	# queriendo irse
	await _tira()
	await _cosido()
	h = _hebra()
	var fuera := (j.global_position - h.cabo()).normalized() * 30.0
	r = await _que_acabe(func() -> void: _hacia_alli(j.global_position + fuera))
	_comprueba("tirando hacia fuera no se escapa: como mucho %.2f m de mas" % r[3], r[3] < 0.35 and r[2])
	await _espera(40)
	# dando la vuelta a las tijeras
	for f in 3:
		await _tira(f)
		_comprueba("fase %d: lo cose, con %d tijeras%s" % [f, _hebra().tijeras.size() if await _cosido() else 0, " y el hilo en la mano" if f > 0 else ""], Hebra.sujeta(j) != null and _hebra().tijeras.size() == Hebra.TIJERAS[f] and _hebra().en_mano == (f > 0))
		var donde := ella.global_position
		r = await _que_acabe(func() -> void: _hacia_alli(_hebra().salida() if _hebra() != null and _hebra().fase == Hebra.Fase.SUJETA else j.global_position))
		_comprueba("   dando la vuelta lo corta a los %.1f s de %.1f; ella anda %.1f m" % [r[0], Hebra.DURA[f], ella.global_position.distance_to(donde)], r[1] and not r[2] and r[0] < Hebra.DURA[f])
		_comprueba("   y se queda vendida: %.1f s y %.1f veces" % [ella._tonto, ella.encaja], ella._tonto > 2.0 and is_equal_approx(ella.encaja, Sastra.TIERNA) and not ella.puede_actuar())
		await _espera(roundi(Sastra.VENDIDA * 60.0) + 8)
		_comprueba("   y se repone, sin restos (%d)" % Hebra.tendidas.size(), ella._tonto <= 0.0 and is_equal_approx(ella.encaja, 1.0) and Hebra.tendidas.is_empty())
	# apartandose de la aguja
	var falla := 0
	for k in 6:
		await _tira(0, 9.0)
		var lado := 1.0 if k % 2 == 0 else -1.0
		for q in 60:
			j.entrada.vector = Vector2(lado, 0.0)
			await get_tree().physics_frame
			if not tec.activa:
				break
		falla += int(Hebra.sujeta(j) == null)
		j.entrada.vector = Vector2.ZERO
	_comprueba("corriendo de lado desde lejos falla %d de 6" % falla, falla >= 1)
	# Auto sabe
	var bien := 0
	for f in 3:
		await _tira(f)
		await _cosido()
		j.piloto.pulsa()
		r = await _que_acabe(func() -> void: pass)
		j.piloto.suelta()
		bien += int(r[1])
		await _espera(20)
	_comprueba("con Auto lo corta en las tres fases (%d)" % bien, bien == 3)
	# si la aturden, se le cae
	await _tira()
	await _cosido()
	ella.aturde(1.0)
	await _espera(4)
	_comprueba("si la aturden, se le cae el hilo", Hebra.sujeta(j) == null and not tec.activa)
	# si se acaba de repente
	await _tira()
	await _cosido()
	_a(31.0)
	await _espera(5)
	_comprueba("si quien juega se va, no queda hilo", duelo.fase == Duelo.Fase.ESPERA and Hebra.sujeta(j) == null and not tec.activa)
	_a(6.0)
	await _espera(100)
	await _tira()
	await _cosido()
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(50)
	_comprueba("ni si la tumban", Hebra.tendidas.is_empty() and not tec.activa)
	juego.entrada.set_process(true)


## Metros de esas tijeras a la linea del hilo
func _a_la_linea(h: Hebra, i: int) -> float:
	var o := h.cabo()
	var v := Vector2(j.global_position.x - o.x, j.global_position.z - o.z).normalized()
	return absf(Vector2(h.tijeras[i].x - o.x, h.tijeras[i].z - o.z).cross(v))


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
	tec = ella.repertorio.fruta[2]
	_a(11.0)
	ella.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(4.0)
	await _espera(100)
	ella.hilos = 0
	j.dotes = null
	await _tira(0, 6.0)
	await _espera(8)
	await _foto("2_aguja")
	await _cosido()
	await _espera(40)
	await _foto("3_cosido")
	for k in 200:
		if _hebra() == null or _hebra().fase != Hebra.Fase.SUJETA:
			break
		_hacia_alli(_hebra().salida())
		if k == 14:
			await _foto("4_da_la_vuelta")
		await get_tree().physics_frame
	j.entrada.vector = Vector2.ZERO
	await _espera(3)
	await _foto("5_corta")
	await _espera(22)
	await _foto("6_vendida")
	await _espera(200)
	await _tira(1, 6.0)
	await _cosido()
	await _espera(50)
	await _foto("7_en_la_mano")
	await _que_acabe(func() -> void: pass)
	await _espera(3)
	await _foto("8_puntada")
	await _espera(60)
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	await _foto("9_caida")
	juego.entrada.set_process(true)
