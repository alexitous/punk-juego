extends "res://pruebas/duelo_comun.gd"
## La pelea con el sereno de Modorra: lo comun a todos los duenos y lo suyo, la ronda. A la luz del farol (Farol) no hay que moverse: al que ve, lo duerme; si no ve a
## nadie, bosteza y esta vendido. PARTES=basico,avisos,ronda,deja,pista,gana,pierde,embarca,fotos. ISLA=modorra: en la suya; sin ella, en la plaza de Albada.

const FICHA := {"dueno": {"es": "sereno", "quien": "El sereno de Modorra", "fruta": "siesta", "nivel": 10}, "pista": Vector3(0.0, 0.0, 4.0)}

var el: Sereno
var ronda: TecnicaRonda


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["ronda", _la_ronda], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 10


func _saca_la_ronda(fase := 0, metros := 6.0) -> void:
	el.se_repone()
	el.fase = fase
	el.cabeza.olvida()
	for t in el.repertorio.fruta:
		t.deja()
	el._aturdido = 0.0
	el.global_position = duelo.global_position
	el.reset_physics_interpolation()
	j._aturdido = 0.0
	for n in j.get_children():
		if n is SiestaSueno:
			n.queue_free()
	j.vida = j.vida_maxima
	j.regenera = 0.0
	j.entrada.vector = Vector2.ZERO
	_a(metros)
	el.cabeza.manda(ronda, j)
	await _hasta(func() -> bool: return ronda.activa, 300)


## Deja que pase la luz, haciendo eso en cada cuadro. Devuelve cuanto rato le ha dado y si lo ha visto
func _que_pase(hace: Callable) -> Array:
	var luz := 0
	var antes := el.vistos
	while ronda.activa:
		if is_instance_valid(ronda.farol) and ronda.farol.alumbra(j):
			luz += 1
		hace.call()
		await get_tree().physics_frame
	j.entrada.vector = Vector2.ZERO
	return [luz / 60.0, el.vistos > antes]


func _la_ronda() -> void:
	await _otra_visita()
	el = duelo.dueno
	ronda = el.repertorio.fruta[2]
	juego.entrada.set_process(false)
	_a(6.0)
	await _espera(100)
	j.intocable = false
	# quieto
	await _saca_la_ronda()
	_comprueba("la luz sale a un lado y no encima (%s)" % ronda.farol.alumbra(j), not ronda.farol.alumbra(j))
	var r := await _que_pase(func() -> void: pass)
	_comprueba("quieto: le da la luz %.1f s y no lo ve" % r[0], r[0] > 0.8 and not r[1])
	await _espera(2)
	_comprueba("entonces bosteza: vendido %.1f s y recibe %.1f veces" % [el._tonto, el.encaja], el._tonto > 1.8 and is_equal_approx(el.encaja, Sereno.TIERNO) and not el.puede_actuar())
	await _espera(roundi(Sereno.BOSTEZO * 60.0) + 6)
	_comprueba("y se repone", el._tonto <= 0.0 and is_equal_approx(el.encaja, 1.0) and el.puede_actuar())
	# moviendose
	await _saca_la_ronda()
	r = await _que_pase(func() -> void: j.entrada.vector = Vector2(0.0, 1.0 if (_cuadro / 20) % 2 == 0 else -1.0))
	_comprueba("moviendose lo ve a los %.2f s de luz y se duerme %.1f s" % [r[0], j._aturdido], r[1] and r[0] > 0.3 and r[0] < 0.9 and j._aturdido > 1.2)
	_comprueba("y va a por el con la almohada", el.cabeza._idea == el.repertorio.fruta[0] and el.cabeza.presa == j)
	await _hasta(func() -> bool: return j.puede_actuar(), 300)
	# un tiron corto no basta
	await _saca_la_ronda()
	var toques := [0]
	r = await _que_pase(func() -> void:
		var luz := ronda.farol.alumbra(j)
		toques[0] += 1 if luz else 0
		j.entrada.vector = Vector2(1.0, 0.0) if luz and toques[0] < 12 else Vector2.ZERO)
	_comprueba("un paso suelto no basta para que lo vea (%.1f s de luz)" % r[0], not r[1])
	# pegando, aunque no se mueva
	await _saca_la_ronda()
	j.repertorio.modo = Repertorio.Modo.FISICO
	r = await _que_pase(func() -> void:
		if is_instance_valid(ronda.farol) and ronda.farol.alumbra(j) and j.repertorio.en_marcha() == null:
			j.repertorio.lanza(j.repertorio.fisico[0], j))
	_comprueba("pegar tambien es moverse", r[1])
	await _hasta(func() -> bool: return j.puede_actuar(), 300)
	# a su espalda
	await _saca_la_ronda(0, 3.0)
	r = await _que_pase(func() -> void:
		var a: float = ronda.farol.rotation.y + PI
		j.global_position = el.global_position + Vector3(sin(a), 0.0, cos(a)) * 2.4)
	_comprueba("a su espalda no le da (%.1f s)" % r[0], r[0] == 0.0 and not r[1])
	await _saca_la_ronda(2, 3.0)
	_comprueba("al final si: el farol da por los dos lados", ronda.farol.cuantos == 2 and ronda.farol.get_child_count() >= 2)
	r = await _que_pase(func() -> void:
		var a: float = ronda.farol.rotation.y + PI
		j.global_position = el.global_position + Vector3(sin(a), 0.0, cos(a)) * 2.4)
	_comprueba("y a su espalda le da la luz (%.1f s)" % r[0], r[0] > 0.2)
	await _hasta(func() -> bool: return j.puede_actuar(), 300)
	# la segunda fase: vuelve
	await _saca_la_ronda(1)
	var pasadas := [0, false]
	r = await _que_pase(func() -> void:
		var luz: bool = is_instance_valid(ronda.farol) and ronda.farol.alumbra(j)
		if luz and not pasadas[1]:
			pasadas[0] += 1
		pasadas[1] = luz)
	_comprueba("en la segunda fase la luz se da la vuelta y pasa %d veces" % pasadas[0], pasadas[0] == 2 and not r[1])
	# Auto se queda quieto solo
	await _saca_la_ronda(0, 8.0)
	await _hasta(func() -> bool: return ronda.farol.alumbra(j), 300)
	j.piloto.pulsa()
	r = await _que_pase(func() -> void: pass)
	_comprueba("con Auto se queda quieto mientras le da (%.1f s) y no lo ve" % r[0], r[0] > 0.8 and not r[1])
	j.piloto.suelta()
	# si se acaba de repente
	await _saca_la_ronda()
	await _espera(30)
	_a(29.0)
	await _espera(5)
	_comprueba("si quien juega se va, no deja la luz encendida", duelo.fase == Duelo.Fase.ESPERA and Farol.encendidos.is_empty() and not ronda.activa and is_equal_approx(el.encaja, 1.0))
	_a(6.0)
	await _espera(100)
	await _saca_la_ronda()
	await _espera(30)
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(5)
	_comprueba("ni si lo tumban", Farol.encendidos.is_empty() and not ronda.activa)
	juego.entrada.set_process(true)


# ---------------------------------------------------------------- fotos

func _encuadra(metros := 6.0, giro := 0.0) -> void:
	var c := el.global_position
	var d := j.global_position - c
	d.y = 0.0
	j.global_position = juego.escenario.sitio_libre(c + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * metros, 0.5)
	j.reset_physics_interpolation()
	j.camara.guinada = atan2(j.global_position.x - c.x, j.global_position.z - c.z) + giro
	j.camara.coloca()


func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false
	juego.entrada.set_process(false)
	await _otra_visita()
	for b: Bot in _demas():
		b.pelea = false
	el = duelo.dueno
	ronda = el.repertorio.fruta[2]
	_a(11.0)
	el.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(4.0)
	await _espera(30)
	await _foto("2_empieza")
	el.rondas = 0
	await _saca_la_ronda(0, 7.0)
	_encuadra(7.0, 0.25)
	await _espera(40)
	await _foto("3_ronda")
	await _hasta(func() -> bool: return ronda.farol.alumbra(j), 200)
	await _espera(12)
	await _foto("4_le_da")
	for k in 60:
		if not ronda.activa:
			break
		j.entrada.vector = Vector2(0.0, 1.0 if (k / 20) % 2 == 0 else -1.0)
		if k == 16:
			await _foto("5_se_mueve")
		await get_tree().physics_frame
	j.entrada.vector = Vector2.ZERO
	await _espera(20)
	await _foto("6_dormido")
	await _hasta(func() -> bool: return j.puede_actuar(), 300)
	await _saca_la_ronda(2, 7.0)
	_encuadra(7.0, 0.25)
	await _espera(50)
	await _foto("7_dos_luces")
	await _que_pase(func() -> void: pass)
	await _espera(30)
	_encuadra(4.0)
	await _foto("8_bosteza")
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	_encuadra(4.5)
	await _foto("9_caido")
	juego.entrada.set_process(true)
