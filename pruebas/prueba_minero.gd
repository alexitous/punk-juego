extends "res://pruebas/duelo_comun.gd"
## La pelea con el capitan de la mina de Luna Cobre: lo comun a todos los duenos y lo suyo, el topetazo (TecnicaTopetazo): embiste por un carril que se ve antes; si topa con una columna
## (Malaquita) o con su menhir, se estampa y se queda vendido. PARTES=basico,avisos,topetazo,deja,pista,gana,pierde,embarca,fotos. ISLA=luna_cobre: en la suya; sin ella, en Albada.

const FICHA := {"dueno": {"es": "minero", "quien": "El capitán de la mina", "fruta": "geoda", "nivel": 43}, "pista": Vector3(0.0, 0.0, 4.0)}

var el: Minero
var tec: TecnicaTopetazo


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["topetazo", _el_topetazo], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 43


## Lo que grita entre una embestida y la siguiente lleva su color, pero no anuncia otro ataque: el carril ya se ve
func _escucha() -> void:
	super()
	duelo.dueno.canta.connect(func(que: String, _c: Color, _s: float) -> void:
		if que in TecnicaTopetazo.OTRA:
			oidos.pop_back())


## Sin nada a medias, en el centro, con sus columnas enteras y quien juega a esos metros y a ese lado (radianes desde la primera columna)
func _de_nuevo(fase := 0, metros := 6.0, a_un_lado := PI / 4.0) -> void:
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
	for q in el.columnas:
		q.entera()
	j.vida = j.vida_maxima
	j._aturdido = 0.0
	j.empuje = Vector3.ZERO
	j.entrada.vector = Vector2.ZERO
	_ponlo(metros, a_un_lado)
	await _espera(3)
	el.cabeza._pausa = 90.0


func _ponlo(metros: float, a_un_lado: float) -> void:
	var d := el.columnas[0].global_position - duelo.global_position
	d.y = 0.0
	j.global_position = duelo.global_position + d.normalized().rotated(Vector3.UP, a_un_lado) * metros
	j.reset_physics_interpolation()


## Manda que embista y espera a que acabe. Lo que ha pasado: cuantas veces ha salido, cuantas ha dado y si se ha estampado
func _embiste(hace := Callable()) -> Dictionary:
	var antes := [el.topetazos, el.estampados]
	var vida := j.vida
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa, 200)
	el.cabeza._pausa = 90.0
	var van := 0
	var k := 0
	while tec.activa and k < 600:
		if hace.is_valid():
			hace.call(k)
		van = maxi(van, tec.van)
		await get_tree().physics_frame
		k += 1
	var r := {"van": van, "dan": el.topetazos - antes[0], "estampa": el.estampados - antes[1], "quita": (vida - j.vida) / j.vida_maxima, "dura": k / 60.0}
	await _espera(2)      # al acabar elige otra pausa
	el.cabeza._pausa = 90.0
	return r


func _el_topetazo() -> void:
	await _otra_visita()
	el = duelo.dueno
	tec = el.topetazo()
	juego.entrada.set_process(false)
	_comprueba("tiene cuatro columnas en su pista, a %s m del centro" % [el.columnas.map(func(q: Malaquita) -> float: return snappedf(_a_cuanto(q), 0.1))], el.columnas.size() == 4 and el.columnas.all(func(q: Malaquita) -> bool: return _a_cuanto(q) > 5.0 and _a_cuanto(q) < 9.0 and q.bloquea()))
	_a(6.0)
	await _espera(100)
	j.intocable = false
	j.dotes = null
	j.regenera = 0.0
	# quieto entre dos columnas: le da
	for f in 3:
		await _de_nuevo(f)
		var r := await _embiste()
		_comprueba("fase %d: quieto, embiste %d veces y da %d: quita el %.0f %%, en %.1f s" % [f, r["van"], r["dan"], r["quita"] * 100.0, r["dura"]], r["dan"] >= 1 and r["quita"] < 0.72 and (r["van"] == TecnicaTopetazo.VECES[f] or r["estampa"] == 1))
		_comprueba("   y luego nada: ni coraza, ni carril, ni la cabeza baja", el.coraza == null and not el.carril.visible and is_equal_approx(el.encaja, 1.0 if r["estampa"] == 0 else Minero.TIERNO) and el._agacha_meta == 0.0 and tec.recarga > 5.0)
	# apartandose a tiempo, no
	await _de_nuevo(0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return el.carril.visible, 60)
	_comprueba("el carril se ve desde que lo canta, y ninguna columna se enciende", el.carril.visible and el.columnas.all(func(q: Malaquita) -> bool: return not q.llama))
	await _hasta(func() -> bool: return tec.activa, 120)
	_comprueba("   se cubre de cristal", is_instance_valid(el.coraza) and el.encaja < 0.5)
	_ponlo(6.0, PI / 4.0 + 0.55)
	var antes := [el.topetazos, el.estampados]
	await _hasta(func() -> bool: return not tec.activa, 200)
	_comprueba("   apartandose a ultima hora, no da ni se estampa (acaba a %.1f m del centro)" % _a_cuanto(el), el.topetazos == antes[0] and el.estampados == antes[1] and _a_cuanto(el) > 5.0 and _a_cuanto(el) < 13.0)
	# detras de una columna
	for f in 3:
		await _de_nuevo(f, 8.6, 0.0)
		var q := el.columnas[0]
		el.cabeza.manda(tec, j)
		await _hasta(func() -> bool: return el.carril.visible, 60)
		await _espera(12)
		_comprueba("fase %d: detras de una columna, la columna se enciende y el carril acaba en ella (%.1f m)" % [f, el.carril._largo], q.llama and absf(el.carril._largo - Vector2(el.global_position.x - q.global_position.x, el.global_position.z - q.global_position.z).length()) < 1.2)
		j.vida = j.vida_maxima
		antes = [el.topetazos, el.estampados]
		await _hasta(func() -> bool: return el.estampados > antes[1], 200)
		await _espera(2)
		_comprueba("   se estampa: vendido %.1f s y lo que recibe, por %.2f; a quien juega, nada" % [el._tonto, el.encaja], el.estampados == antes[1] + 1 and el._tonto > 2.5 and is_equal_approx(el.encaja, Minero.TIERNO) and el.coraza == null and is_equal_approx(j.vida, j.vida_maxima) and not tec.activa)
		_comprueba("   y se ha llevado la columna", q.rotas > 0 and not q.bloquea())
		el.cabeza._pausa = 90.0
		await _espera(roundi(Minero.ESTRELLADO * 60.0) + 6)
		_comprueba("   se repone", el._tonto <= 0.0 and is_equal_approx(el.encaja, 1.0))
	var rota := el.columnas[0]
	await _hasta(func() -> bool: return rota.bloquea(), 600)
	_ponlo(_a_cuanto(rota), 0.0)
	await _espera(90)
	_comprueba("la columna vuelve a brotar, y aparta a quien este encima (a %.2f m)" % _entre(rota, j), rota.talla == 1.0 and _entre(rota, j) > Malaquita.ESTORBA)
	# contra su menhir
	await _de_nuevo(0, 9.0)
	var tm: TecnicaMenhir = el.repertorio.fruta[4]
	tm.menhir = GeodaMenhir.lanza(el, duelo.global_position.lerp(j.global_position, 0.5))
	await _hasta(func() -> bool: return tm.en_pie(), 60)
	_al_centro()
	var r := await _embiste()
	_comprueba("contra su propio menhir tambien se estampa, y lo rompe %s" % [r], r["estampa"] == 1 and r["dan"] == 0 and not tm.en_pie())
	# contra algo de quien juega: se para, sin mas
	await _de_nuevo(0, 9.0)
	var suyo := GeodaMenhir.lanza(j, duelo.global_position.lerp(j.global_position, 0.5))
	await _espera(40)
	_al_centro()
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa, 200)
	await _hasta(func() -> bool: return not tec.activa, 200)
	_comprueba("contra uno de quien juega se para un momento, sin quedarse vendido (%.1f s)" % el._aturdido, el._tonto <= 0.0 and el._aturdido > 0.3 and el._aturdido < 1.2)
	if is_instance_valid(suyo):
		suyo.queue_free()
	# un golpe que aturde
	await _de_nuevo(0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa, 200)
	el.aturde(0.6)
	await _espera(4)
	_comprueba("aturdido antes de salir, no sale", not tec.activa and el.coraza == null and not el.carril.visible)
	await _de_nuevo(0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.corriendo(), 200)
	el.aturde(0.6)
	_comprueba("a la carrera no hay quien lo aturda", tec.corriendo() and el._aturdido <= 0.0)
	# con Auto
	var cuenta := [0, 0]
	for k in 4:
		await _de_nuevo(0, 6.0, PI / 4.0 + 0.35 * (k - 1.5))
		j.piloto.pulsa()
		await _espera(20)
		r = await _embiste()
		cuenta[0] += int(r["dan"])
		cuenta[1] += int(r["estampa"])
		j.piloto.suelta()
	_comprueba("con Auto puesto, de 4 topetazos le dan %d y se estampa %d" % cuenta, cuenta[0] <= 1 and cuenta[1] >= 1)
	# de repente
	await _de_nuevo(1)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.corriendo(), 200)
	_a(31.0)
	await _espera(4)
	_comprueba("si quien juega se va, vuelve a su sitio sin coraza y con las cuatro columnas", duelo.fase == Duelo.Fase.ESPERA and not tec.activa and el.coraza == null and not el.carril.visible and el.columnas.all(func(q: Malaquita) -> bool: return q.talla == 1.0))
	_a(6.0)
	await _espera(100)
	await _de_nuevo(1)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.corriendo(), 200)
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(6)
	_comprueba("y si lo tumban, tambien", not tec.activa and el.coraza == null and not el.carril.visible and Minero.embisten.is_empty())
	await _espera(280)
	_comprueba("cuando se va, las columnas con el", not is_instance_valid(el) or el.columnas.all(func(q: Malaquita) -> bool: return not q.visible and not q.bloquea()))
	juego.entrada.set_process(true)


## Mientras espera anda de lado: que el carril salga del centro
func _al_centro() -> void:
	el.global_position = duelo.global_position
	el.reset_physics_interpolation()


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
	tec = el.topetazo()
	_a(11.0)
	el.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(7.0)
	await _espera(100)
	j.dotes = null
	j.intocable = true
	await _de_nuevo(0, 6.0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return el.carril.visible, 60)
	await _espera(26)
	await _foto("2_abran_paso")
	await _hasta(func() -> bool: return tec.corriendo(), 200)
	await _espera(5)
	await _foto("3_embiste")
	await _de_nuevo(0, 8.4, 0.0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return el.carril.visible, 60)
	await _espera(30)
	await _foto("4_se_enciende")
	await _hasta(func() -> bool: return el.estampados > 0, 200)
	await _espera(5)
	await _foto("5_se_estampa")
	await _espera(40)
	await _foto("6_ve_las_estrellas")
	await _espera(200)
	await _hasta(func() -> bool: return el.columnas[0].talla > 0.3, 600)
	await _foto("7_vuelve_a_brotar")
	await _de_nuevo(2, 6.0)
	el.cabeza.manda(tec, j)
	await _hasta(func() -> bool: return tec.activa and tec.fase == TecnicaTopetazo.Fase.MARCA, 300)
	await _espera(24)
	await _foto("8_otra")
	await _espera(200)
	el.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	await _foto("9_caido")
	juego.entrada.set_process(true)
