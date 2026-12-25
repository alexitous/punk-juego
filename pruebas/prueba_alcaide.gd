extends "res://pruebas/duelo_comun.gd"
## La pelea con el capitan de la Aldaba: lo comun a todos los duenos y lo suyo, el enroque (TecnicaEnroque): cambia de sitio con la torre que se enciende; quien lo espera alli lo pilla
## mareado, y a quien se queda donde estaba le cae la torre encima. PARTES=basico,avisos,enroque,deja,pista,gana,pierde,embarca,fotos. ISLA=fuerte_aldaba: en la suya; sin ella, en Albada.

const FICHA := {"dueno": {"es": "alcaide", "quien": "El capitán de la Aldaba", "fruta": "gambito", "nivel": 49}, "pista": Vector3(0.0, 0.0, 4.0)}

const LEJOS := Vector3(0.0, 0.0, -9.5)      ## a mas de ocho metros de cualquier torre

var el: Alcaide
var tec: TecnicaEnroque


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["enroque", _el_enroque], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 49


## Lo que grita entre un cambio y el siguiente lleva su color, pero no anuncia otro ataque: la torre ya se ve encendida
func _escucha() -> void:
	super()
	duelo.dueno.canta.connect(func(que: String, _c: Color, _s: float) -> void:
		if que in TecnicaEnroque.OTRA_VEZ:
			oidos.pop_back())


## Bajo tierra, o deslizandose con el alfil, no le llega ningun golpe: que el que lo cambia de fase lo pille fuera
func _sin_guardia() -> void:
	(duelo.dueno as Alcaide)._recoge()
	duelo.dueno.intocable = false


## Sin nada a medias, en el centro, con sus torres en su esquina y quien juega en ese sitio
func _de_nuevo(fase := 0, donde := Vector3(0.0, 0.0, 2.0)) -> void:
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
	for k in Alcaide.TORRES:
		el.torres[k].guardada = k == Alcaide.TORRES - 1 and fase < 2
		el.torres[k].entera()
	j.vida = j.vida_maxima
	j._aturdido = 0.0
	j.empuje = Vector3.ZERO
	j.entrada.vector = Vector2.ZERO
	_lo_pongo(duelo.global_position + donde)
	await _espera(3)
	el.cabeza._pausa = 90.0


func _lo_pongo(p: Vector3) -> void:
	j.global_position = Vector3(p.x, 0.0, p.z)
	j.empuje = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()


## Manda que se enroque y espera a que acabe. `hace` se llama en cada paso. Lo que ha pasado
func _enrocate(hace := Callable()) -> Dictionary:
	var antes := [el.pillados, el.aplastados]
	var vida := j.vida
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa, 200)
	el.cabeza._pausa = 90.0
	var van := 0
	var k := 0
	var sale := []      # en la torre encendida y en ninguna otra
	var encendida := Vector3.INF
	var visto := 0
	while tec.activa and k < 900:
		if tec.marcando():
			encendida = tec.torre.global_position
		if hace.is_valid():
			hace.call(k)
		if tec.van > visto and tec.fase == TecnicaEnroque.Fase.MIRA:
			visto = tec.van
			sale.append(snappedf(GambitoMano.llano(el.global_position - encendida).length(), 0.01))
		van = maxi(van, tec.van)
		await get_tree().physics_frame
		k += 1
	var r := {"van": van, "pillan": el.pillados - antes[0], "aplasta": el.aplastados - antes[1], "quita": (vida - j.vida) / j.vida_maxima, "dura": k / 60.0, "sale": sale}
	await _espera(2)      # al acabar elige otra pausa
	el.cabeza._pausa = 90.0
	return r


## Quien juega, junto a la torre encendida
func _junto(_k: int) -> void:
	if tec.marcando():
		_lo_pongo(tec.torre.global_position + GambitoMano.llano(duelo.global_position - tec.torre.global_position).normalized() * 1.6)


func _limpio() -> bool:
	return not tec.activa and tec.torre == null and not el.intocable and el._bajo_meta == 0.0 and el.torres.all(func(q: Torreon) -> bool: return not q.llama)


func _el_enroque() -> void:
	await _otra_visita()
	el = duelo.dueno
	tec = el.enroque()
	juego.entrada.set_process(false)
	_comprueba("tiene tres torres a %s m del centro, y la tercera guardada" % [el.torres.map(func(q: Torreon) -> float: return snappedf(_a_cuanto(q), 0.1))], el.torres.size() == 3 and el.torres.all(func(q: Torreon) -> bool: return _a_cuanto(q) > 5.0 and _a_cuanto(q) < 10.0) and el.torres.map(func(q: Torreon) -> bool: return q.bloquea()) == [true, true, false])
	_a(6.0)
	await _espera(100)
	j.intocable = false
	j.dotes = null
	j.regenera = 0.0
	# a su lado y quieto: le cae la torre
	for f in 3:
		await _de_nuevo(f, Vector3(0.0, 0.0, 1.4))
		var r := await _enrocate()
		_comprueba("fase %d: quieto a su lado, cambia %d veces, caen %d encima y quitan con lo demas el %.0f %%, en %.1f s" % [f, r["van"], r["aplasta"], r["quita"] * 100.0, r["dura"]], r["van"] == TecnicaEnroque.VECES[f] and r["aplasta"] >= 1 and r["pillan"] == 0 and r["quita"] > 0.1 and r["quita"] < 0.75)
		_comprueba("   sale siempre donde se habia encendido %s" % [r["sale"]], r["sale"].size() == r["van"] and r["sale"].all(func(d: float) -> bool: return d < 0.8))
		_comprueba("   y luego nada a medias", _limpio() and tec.recarga > 1.0 and is_equal_approx(el.encaja, 1.0))
		await _hasta(func() -> bool: return el.torres.all(func(q: Torreon) -> bool: return q.guardada or q.lista()), 400)
		_comprueba("   las torres vuelven a su esquina", el.torres.all(func(q: Torreon) -> bool: return q.guardada or q.lista()))
	# lejos de todo: ni le cae ni lo pilla; solo la torre que embiste, y de un salto a un lado la esquiva
	await _de_nuevo(0, LEJOS)
	var r := await _enrocate(func(_k: int) -> void:
		if tec.fase == TecnicaEnroque.Fase.MANDA and tec._t > TecnicaEnroque.MANDA - 0.12:
			_lo_pongo(j.global_position + tec._hacia.cross(Vector3.UP) * 0.5))
	await _espera(50)
	_comprueba("de lejos y apartandose de la que embiste, nada: %s" % [r], r["aplasta"] == 0 and r["pillan"] == 0 and j.vida >= j.vida_maxima * 0.99)
	# esperandolo donde se enciende
	for f in 3:
		await _de_nuevo(f, Vector3(0.0, 0.0, 1.4))
		var vende := [0.0, 0.0]
		el.cabeza.manda(tec, j)
		await _hasta(func() -> bool: return tec.marcando(), 60)
		_comprueba("fase %d: mientras lo canta ya se ve cual es, y el suelo se marca donde esta el" % f, tec.marcando() and is_instance_valid(tec._peligro) and tec._peligro.global_position.distance_to(GambitoMano.llano(el.global_position)) < 0.2)
		await _hasta(func() -> bool:
			_junto(0)
			return el._tonto > 0.0 or el.pillados > 5, 400)
		vende = [el._tonto, el.encaja]
		_comprueba("   lo pilla a la primera: vendido %.1f s y lo que recibe, por %.2f; a quien juega, nada" % vende, vende[0] > 2.5 and is_equal_approx(vende[1], Alcaide.TIERNO) and j.vida >= j.vida_maxima * 0.99 and _limpio())
		el.cabeza._pausa = 90.0
		await _espera(roundi(Alcaide.PILLADO * 60.0) + 8)
		_comprueba("   se repone, y ninguna torre ha embestido", el._tonto <= 0.0 and is_equal_approx(el.encaja, 1.0) and j.vida >= j.vida_maxima * 0.99)
	# el que falla la primera puede pillarlo en la segunda
	await _de_nuevo(1, LEJOS)
	r = await _enrocate(func(_k: int) -> void:
		if tec.van == 1:
			_junto(0))
	_comprueba("en la segunda fase, quien falla la primera lo pilla en la otra: %s" % [r], r["van"] == 2 and r["pillan"] == 1)
	# las torres tapan
	await _de_nuevo(0)
	var q := el.torres[0]
	var fuera := GambitoMano.llano(q.global_position - duelo.global_position).normalized()
	_comprueba("una torre tapa los disparos y no se atraviesa", Barrera.tapado(j, q.global_position - fuera * 3.0 + Vector3.UP, q.global_position + fuera * 3.0 + Vector3.UP))
	_lo_pongo(q.global_position + fuera * 0.2)
	await _espera(4)
	_comprueba("   a quien se le echa encima, lo aparta (%.2f m)" % GambitoMano.llano(j.global_position - q.global_position).length(), GambitoMano.llano(j.global_position - q.global_position).length() > Torreon.ESTORBA)
	# un golpe que aturde
	await _de_nuevo(0, LEJOS)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.marcando(), 60)
	el.aturde(0.6)
	await _espera(4)
	_comprueba("aturdido mientras lo canta, se apaga y no cambia", _limpio() and el.torres[0].lista() and el.torres[1].lista())
	await _de_nuevo(0, LEJOS)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa, 200)
	el.aturde(0.6)
	await _espera(4)
	_comprueba("   y despues de cantarlo, tampoco", _limpio() and el.torres[0].lista() and el.torres[1].lista())
	# con Auto
	var cuenta := [0, 0]
	for k in 4:
		await _de_nuevo(0, Vector3(1.2 * (k - 1.5), 0.0, 2.5))
		j.piloto.pulsa()
		await _espera(20)
		r = await _enrocate()
		cuenta[0] += int(r["pillan"])
		cuenta[1] += int(r["aplasta"])
		j.piloto.suelta()
	_comprueba("con Auto puesto, de 4 enroques lo pilla en %d y le caen encima %d" % cuenta, cuenta[0] >= 3 and cuenta[1] == 0)
	# de repente
	await _de_nuevo(1, LEJOS)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa and tec.fase == TecnicaEnroque.Fase.BAJA, 300)
	_a(31.0)
	await _espera(4)
	_comprueba("si quien juega se va a mitad, vuelve a su sitio, entero y con sus torres", duelo.fase == Duelo.Fase.ESPERA and _limpio() and el._bajo == 0.0 and el.torres[0].lista() and el.torres[1].lista())
	_a(6.0)
	await _espera(100)
	await _de_nuevo(1, LEJOS)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa and tec.fase == TecnicaEnroque.Fase.MANDA, 600)
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(6)
	_comprueba("y si lo tumban, tambien", _limpio() and Alcaide.enrocan.is_empty())
	await _espera(280)
	_comprueba("cuando se va, las torres con el", not is_instance_valid(el) or el.torres.all(func(t: Torreon) -> bool: return not t.visible and not t.bloquea()))
	juego.entrada.set_process(true)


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
	tec = el.enroque()
	_a(11.0)
	el.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(7.0)
	await _espera(100)
	j.dotes = null
	j.intocable = true
	await _de_nuevo(0, Vector3(0.0, 0.0, 5.0))
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.marcando(), 60)
	await _espera(26)
	await _foto("2_enroque")
	await _hasta(func() -> bool: return tec.fase == TecnicaEnroque.Fase.BAJA and tec.activa, 200)
	await _espera(8)
	await _foto("3_se_hunde")
	await _espera(12)
	await _foto("4_cae_la_torre")
	await _hasta(func() -> bool: return tec.fase == TecnicaEnroque.Fase.MANDA, 200)
	await _espera(22)
	await _foto("5_apunta")
	await _espera(26)
	await _foto("6_embiste")
	await _de_nuevo(0, Vector3(0.0, 0.0, 5.0))
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool:
		_junto(0)
		return el._tonto > 0.0, 400)
	await _espera(10)
	await _foto("7_lo_pilla")
	await _espera(200)
	await _de_nuevo(2, Vector3(0.0, 0.0, 9.0))
	await _foto("8_tres_torres")
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(40)
	await _foto("9_se_inclina")
	await _espera(60)
	await _foto("9_vencido")
	juego.entrada.set_process(true)
