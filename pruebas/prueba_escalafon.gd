extends "res://pruebas/base_prueba.gd"
## Los marines que vuelven, a la altura de quien juega: sin experiencia, los rasos de siempre; con ella, suben con el, y desde el nivel 6 uno puede ser un mando.
## Cada habilidad que lleva un mando sale, da y no deja nada puesto; y volver no cuesta un cuadro.

const NIVELES := [1, 5, 6, 10, 20, 40, 70, 100]

var j: Jugador


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	j.regenera = 0.0
	await _espera(10)
	await _de_siempre()
	await _suben()
	await _habilidades()
	await _letrero()
	await _cabo()


func _pon(cuantos: int, donde := Vector3(0, 0, 9)) -> Array[Marine]:
	var suyos: Array[Marine] = []
	for i in cuantos:
		var m: Marine = juego._marine("", j.global_position + donde + Vector3(2.0 * i, 0, 0))
		m.pelea = false
		suyos.append(m)
	return suyos


func _fuera(suyos: Array[Marine]) -> void:
	for m in suyos:
		juego.bots.erase(m)
		m.queue_free()
	await _espera(3)


## La isla que tiene quien la mande: viene de vez en cuando, uno solo, con el nivel mas alto de alli y su nombre encima
func _cabo() -> void:
	Islas.prueba["albada"] = {"nivel": Vector2i(9, 11), "cabo": "El cabo de la excavación"}
	juego.pon_villa()
	await _espera(5)
	var suyos := _pon(3)
	await _espera(3)
	var visto := 0
	var dos := 0
	var mal := []
	for vuelta in 40:
		for m in suyos:
			m._estrena(m._sortea(""))
		var mandos := suyos.filter(func(m: Marine) -> bool: return m.mando)
		dos += int(mandos.size() > 1)
		visto += mandos.size()
		for m in suyos:
			var n := m.talentos.nivel
			if m.mando and (n != 11 or m.cargo() != "El cabo de la excavación" or m.vida_maxima < 120.0) or not m.mando and (n < 9 or n > 11 or m.cargo() != "" or m.vida_maxima > 90.0):
				mal.append([m.mando, n, m.cargo(), m.vida_maxima])
	_comprueba("en una isla con cabo viene en %d de 40 vueltas, nunca dos (%d) y con lo suyo %s" % [visto, dos, mal.slice(0, 3)], visto > 20 and visto <= 40 and dos == 0 and mal.is_empty())
	await _fuera(suyos)
	Islas.prueba.clear()


func _de_siempre() -> void:
	var suyos := _pon(3)
	await _espera(5)
	_comprueba("sin experiencia, los rasos de siempre: vida %s, poder %s" % [suyos.map(func(m: Marine) -> int: return roundi(m.vida_maxima)), suyos.map(func(m: Marine) -> int: return m.poderio())],
		suyos.all(func(m: Marine) -> bool: return m.vida_maxima == Marine.RASO and m.dotes == null and m.poderio() == 7 and not m.mando and m.repertorio.fisico.size() == 2))
	await _fuera(suyos)


func _suben() -> void:
	var t := Talentos.new()
	var tarda := []
	var ultimo := 0
	var crecen := true
	var dos := 0
	for n: int in NIVELES:
		t.pon_nivel(n)
		j.pon_talentos(t)
		var suyos := _pon(3)
		await _espera(3)
		var rasos := []
		var mandos := []
		for vuelta in 40:
			for m in suyos:
				var us := Time.get_ticks_usec()
				m._estrena(m._sortea(""))
				if m.mando and n == NIVELES[-1]:
					tarda.append((Time.get_ticks_usec() - us) / 1000.0)
				(mandos if m.mando else rasos).append([m.poderio(), roundi(m.vida_maxima), m.talentos.nivel if m.talentos != null else 1, FichaPoder.grado(m.poderio())])
				if m.vida != m.vida_maxima:
					crecen = false
			dos = maxi(dos, suyos.filter(func(m: Marine) -> bool: return m.mando).size())
			await _espera(1)
		mandos.sort()
		print("-- nivel %3d: rasos %s | mandos %d de 120: %s" % [n, rasos[0], mandos.size(), [mandos[0], mandos[-1]] if mandos else "ninguno"])
		if rasos[0][0] < ultimo or (n < Escalafon.DESDE) != mandos.is_empty():
			crecen = false
		ultimo = rasos[0][0]
		await _fuera(suyos)
	_comprueba("suben con quien juega, salen con toda la vida y los mandos empiezan en el nivel %d" % Escalafon.DESDE, crecen)
	_comprueba("nunca hay dos mandos en pie (%d)" % dos, dos == 1)
	tarda.sort()
	_comprueba("que vuelva un mando de los que mas saben cuesta %.1f ms" % tarda[tarda.size() / 2], tarda[tarda.size() / 2] < 10.0)


## Un mando con todo aprendido, de cada arma: lanza todo lo que lleva contra un rival quieto
func _habilidades() -> void:
	for rama: Script in [RamaEspadas, RamaFuego]:
		var usa := {}
		var sin := []
		for lado in 2:      # cada bifurcacion, por un lado y por el otro
			var m: Marine = juego._marine("fusil" if rama == RamaFuego else "sable", j.global_position + Vector3(0, 0, 3.0))
			m.pelea = false
			m.mando = true
			m.corpulencia = 1.0
			var t := Talentos.new()
			t.pon_nivel(80)
			var plan: Array = rama.TALENTOS.keys()
			if lado == 1:
				plan.reverse()
			t.sigue_plan(plan)
			m.pon_talentos(t)
			for q: Tecnica in m.repertorio.fisico.duplicate():
				j.vida = j.vida_maxima
				j.empuje = Vector3.ZERO
				j.global_position = Vector3.ZERO
				m._limpia()
				m.global_position = Vector3(0, 0, 3.4 if q.id in ["petardo", "plomo", "fusil", "carga"] else 1.4)
				m.rumbo = PI
				m.presa = j
				m.seleccion.elegido = j
				m.camara.guinada = 0.0
				await _espera(12)
				var antes := j.vida
				if not m.repertorio.lanza(q, m):
					sin.append(q.id + " no sale")
					continue
				await _espera(8)
				q.suelta(m)
				var k := 0
				while q.activa and k < 400:
					await _espera(1)
					k += 1
				await _espera(80)
				usa[q.id] = snappedf(antes - j.vida, 0.1)
				if q.activa or not is_nan(m.apunta) and m.arma == Marine.Arma.SABLE or absf(m.vuelta) > 0.01:
					sin.append("%s se queda puesta" % q.id)
				if usa[q.id] <= 0.0 and q.id != "quite":
					sin.append(q.id + " no da")
			juego.bots.erase(m)
			m.queue_free()
			await _espera(5)
		_comprueba("un mando de %s usa %s %s" % [rama.CORTO, usa, sin], sin.is_empty() and usa.size() >= 4)


func _letrero() -> void:
	j.global_position = Vector3.ZERO
	j.vida = j.vida_maxima
	var t := Talentos.new()
	t.pon_nivel(20)
	j.pon_talentos(t)
	var suyos := _pon(3, Vector3(-2.0, 0, -6.0))
	for k in 60:
		if suyos.any(func(m: Marine) -> bool: return m.mando):
			break
		suyos[k % 3]._estrena("sable")
	await _espera(40)
	await _foto("mando")
	_comprueba("el mando lleva su grado: %s" % [suyos.map(func(m: Marine) -> String: return "%s%d" % [m.cargo() + " " if m.mando else "", m.poderio()])], suyos.any(func(m: Marine) -> bool: return m.cargo() != ""))
	await _fuera(suyos)
