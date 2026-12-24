extends "res://pruebas/base_prueba.gd"
## El choque de ataques y la puntuacion de poder: entre iguales manda el ataque, como siempre; si uno es mucho mas poderoso, el suyo pesa mas. Primero la
## cuenta (Choque.ventaja), despues con bolas y, al final, con dos habilidades de verdad: el Arpon de Forja (5) contra el Trazo de Tinta (7).

var j: Jugador
var b: Bot
var _choques := []


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	juego.choque.chocan.connect(func(p: Choque.Ataque, q: Choque.Ataque, gana: Choque.Ataque, _d: Vector3) -> void: _choques.append([p, q, gana]))
	b = juego._bot("tinta", Vector3(0.25, 0, -7))
	b.humano = null
	b.pelea = false
	await _espera(40)
	_cuentas()
	await _bolas()
	await _habilidades()


## [la de uno, la del otro, niveles de mas del primero]
func _cuentas() -> void:
	for c: Array in [[7, 7, 0], [7, 69, 0], [69, 45, 0], [300, 300, 0], [140, 100, 1], [200, 100, 3], [400, 100, 6], [750, 69, 10], [1000, 7, 11]]:
		var x := Choque.Ataque.new()
		var y := Choque.Ataque.new()
		x.poderio = c[0]
		y.poderio = c[1]
		_comprueba("de %d a %d: %+d y al reves %+d" % [c[0], c[1], Choque.ventaja(x, y), Choque.ventaja(y, x)], Choque.ventaja(x, y) == c[2] and Choque.ventaja(y, x) == -c[2])


## Le da nivel y talentos: ochenta niveles repartidos dan la puntuacion de un mariscal o mas
func _sube(q: Jugador, nivel: int) -> void:
	if nivel <= 1:
		q.pon_talentos(null)
		return
	var t := Talentos.new()
	t.nivel = nivel
	for r: Script in [RamaTemple, RamaEspadas, RamaFuego]:      # nada de fruta: Raices hondas ya suma por su cuenta
		t.sigue_plan(r.TALENTOS.keys())
	q.pon_talentos(t)


func _bola(de: Luchador, donde: Vector3, va: Vector3, poder: int) -> Proyectil:
	var p := Proyectil.new()
	p.de = de
	p.position = donde
	p.velocidad = va
	juego.add_child(p)
	p.ficha = Choque.suelto(de, "bola", poder, p._anula)
	return p


## [nivel del jugador, nivel del rival, su bola, la del rival, quien queda: 1, el jugador; -1, el rival; 0, nadie]
func _bolas() -> void:
	for c: Array in [[1, 1, 5, 5, 0], [1, 1, 5, 7, -1], [90, 90, 5, 7, -1], [90, 1, 5, 9, 1], [90, 1, 1, 10, 0], [1, 90, 9, 5, -1], [1, 90, 5, 2, -1]]:
		_sube(j, c[0])
		_sube(b, c[1])
		_choques.clear()
		var x := _bola(j, Vector3(0, 1.1, -0.8), Vector3(0, 0.6, -14), c[2])
		var y := _bola(b, Vector3(0, 1.1, -6.0), Vector3(0, 0.6, 14), c[3])
		await _espera(14)
		var queda := int(is_instance_valid(x)) - int(is_instance_valid(y))
		_comprueba("bola de %d lanzada por uno de %d contra una de %d de uno de %d: %s" % [c[2], j.poderio(), c[3], b.poderio(), ["queda la del rival", "se anulan", "queda la suya"][queda + 1]],
			_choques.size() == 1 and queda == c[4])
		for p: Variant in [x, y]:
			if is_instance_valid(p):
				p.queue_free()
		await _espera(20)
	_sube(j, 1)
	_sube(b, 1)


func _habilidades() -> void:
	for c: Array in [[1, 1, "trazo"], [90, 1, "arpon"], [1, 90, "trazo"], [90, 90, "trazo"]]:
		_sube(j, c[0])
		_sube(b, c[1])
		j.repertorio.come("panal")
		j.repertorio.come("forja")
		b.repertorio.come("panal")
		b.repertorio.come("tinta")
		j.global_position = Vector3.ZERO
		j.rumbo = PI
		j.rotation.y = PI
		j.vida = j.vida_maxima
		juego.camara.guinada = 0.0
		b.global_position = Vector3(0.25, 0, -7)
		b.rumbo = 0.0
		b.vida = b.vida_maxima
		for q: Jugador in [j, b]:
			q.empuje = Vector3.ZERO
			q.velocity = Vector3.ZERO
			q.preso = false
			q._aturdido = 0.0
			q.reset_physics_interpolation()
		b.presa = j
		b.camara.guinada = PI
		b.seleccion.elegido = j
		await _espera(20)
		_choques.clear()
		j.repertorio.lanza(j.tecnica("arpon"), j)
		b.repertorio.lanza(b.tecnica("trazo"), b)
		await _espera(4)
		j.tecnica("arpon").suelta(j)
		b.tecnica("trazo").suelta(b)
		for k in 120:
			await _espera(1)
			if not _choques.is_empty():
				break
		var gana: String = "nadie" if _choques.is_empty() or _choques[0][2] == null else _choques[0][2].id
		_comprueba("arpon de uno de %d contra trazo de uno de %d: gana %s" % [j.poderio(), b.poderio(), gana], gana == c[2])
		await _espera(90)
	_sube(j, 1)
	_sube(b, 1)
