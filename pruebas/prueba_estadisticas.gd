extends "res://pruebas/base_prueba.gd"
## Vida, fuerza y velocidad: cuanto dan por nivel, como se reparten segun se pelee, que se guardan, lo que corre de verdad y que a toda velocidad ni se
## atraviesan las paredes ni el joystick a medias se dispara

var j: Jugador


func _corre() -> void:
	j = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	_cuentas()
	_guardado()
	await _peleando()
	await _corriendo()
	await _pegando()
	await _paredes()
	await _arrolla()


func _cuentas() -> void:
	var e := Estadisticas.new()
	_comprueba("a nivel 1, las tres en 100", Estadisticas.CUALES.all(func(c: StringName) -> bool: return e.ensena(c) == 100 and e.veces(c) == 1.0))
	e.al_nivel(100)
	print("-- nivel 100 a partes iguales: vida %d, fuerza %d, velocidad %d" % [e.ensena(&"vida"), e.ensena(&"fuerza"), e.ensena(&"velocidad")])
	_comprueba("a nivel 100 y a partes iguales, 99 puntos en cada una", Estadisticas.CUALES.all(func(c: StringName) -> bool: return absf(e.puntos[c] - 99.0) < 0.01))
	var bien := true
	for uso: Dictionary in [{}, {&"vida": 1.0}, {&"fuerza": 3.0, &"velocidad": 1.0}, {&"velocidad": 0.001}, {&"vida": -5.0, &"fuerza": 0.0}]:
		var x := Estadisticas.new()
		for n in range(2, 101):
			x.sube(uso)
			bien = bien and absf(x.suma() - Estadisticas.pide(n)) < 0.01
		bien = bien and Estadisticas.CUALES.all(func(c: StringName) -> bool: return x.puntos[c] >= 99.0 * Estadisticas.FIJA - 0.1 and x.puntos[c] <= Estadisticas.TOPE + 0.01)
		print("-- uso %s: %s" % [uso, x.a_datos()])
	_comprueba("se use lo que se use, la suma es la de su nivel, ninguna pasa del tope y todas crecen", bien)
	var t := Talentos.new()
	t.nivel = 40
	t.nivel = 10
	_comprueba("al bajar de nivel (?nivel=) tambien cuadra", absf(t.cuerpo.suma() - Estadisticas.pide(10)) < 0.01)


func _guardado() -> void:
	var t := Talentos.new()
	for i in 29:
		t.cuerpo.sube({&"velocidad": 2.0, &"vida": 1.0})
		t.nivel += 1
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.a_datos()))
	var otra := Talentos.new()
	otra.de_datos(d)
	_comprueba("lo guardado vuelve igual: %s" % otra.cuerpo.a_datos(), Estadisticas.CUALES.all(func(c: StringName) -> bool: return absf(otra.cuerpo.puntos[c] - t.cuerpo.puntos[c]) < 0.02))
	d.erase("cuerpo")
	otra = Talentos.new()
	otra.de_datos(d)
	_comprueba("una partida de antes de las estadisticas las recibe a partes iguales", otra.nivel == 30 and Estadisticas.CUALES.all(func(c: StringName) -> bool: return absf(otra.cuerpo.puntos[c] - 29.0) < 0.01))
	for roto: Variant in ["nada", [1, 2], {"vida": "x", "fuerza": INF, "velocidad": -3}, {"vida": 1e9}]:
		otra = Talentos.new()
		otra.de_datos({"nivel": 12, "cuerpo": roto})
		_comprueba("con datos rotos (%s) cuadra" % str(roto).left(30), absf(otra.cuerpo.suma() - Estadisticas.pide(12)) < 0.01)


## Lo que hace durante la pelea decide lo que sube
func _peleando() -> void:
	var pr := Progreso.new(j)
	j.progreso = pr
	j.pon_talentos(pr.talentos)
	var m: Marine = juego._marine("sable", Vector3(0, 0, -6))
	m.pelea = false
	m.vida_maxima = 100000.0
	m.vida = 100000.0
	await _espera(5)
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	m.recibe(50000.0, Vector3.BACK, 0.0)
	Autoria.quita()
	_comprueba("pegar cuenta para la fuerza", pr.uso.get(&"fuerza", 0.0) > 0.0 and not pr.uso.has(&"vida"))
	pr.uso.clear()
	j.recibe(10.0, Vector3.BACK, 0.0)
	_comprueba("encajar cuenta para la vida", pr.uso.get(&"vida", 0.0) > 0.0 and not pr.uso.has(&"fuerza"))
	pr.uso.clear()
	juego.entrada.set_process(false)
	juego.entrada.vector = Vector2(0.0, -1.0)
	await _espera(60)
	_comprueba("correr con un rival cerca cuenta para la velocidad (%.2f)" % pr.uso.get(&"velocidad", 0.0), pr.uso.get(&"velocidad", 0.0) > 0.0)
	pr.uso.clear()
	m.global_position = Vector3(0, 0, 200)
	await _espera(40)
	pr.uso.clear()
	await _espera(60)
	_comprueba("y sin nadie cerca, no", not pr.uso.has(&"velocidad"))
	juego.entrada.vector = Vector2.ZERO
	pr.uso = {&"velocidad": 5.0}
	pr.suma(Experiencia.pide(1) + 0.1)
	_comprueba("al subir de nivel crece mas la que ha usado: %s" % pr.talentos.cuerpo.a_datos(), pr.talentos.nivel == 2 and absf(pr.talentos.cuerpo.puntos[&"velocidad"] - 3.0 * (Estadisticas.FIJA / 3.0 + 1.0 - Estadisticas.FIJA)) < 0.01 and pr.uso.is_empty())
	_comprueba("   y ya corre mas: x%.3f" % j.velocidad, j.velocidad > 1.01)
	j.progreso = null
	juego.bots.erase(m)
	m.queue_free()
	await _espera(5)


func _con(puntos: float) -> void:
	var t := Talentos.new()
	t.nivel = 100
	t.cuerpo.puntos[&"velocidad"] = puntos
	j.pon_talentos(t)
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.rapidez = 0.0
	j.empuje = Vector3.ZERO
	juego.camara.guinada = 0.0
	j.rumbo = PI
	j.reset_physics_interpolation()


## Metros por segundo al cabo de dos segundos con el joystick asi
func _marca(m: float) -> float:
	j.global_position = Vector3(0.0, 0.0, 150.0)      # a diez veces, en dos segundos se sale del plano
	j.reset_physics_interpolation()
	juego.entrada.vector = Vector2(0.0, -m)
	await _espera(120)
	var a := j.global_position
	await _espera(30)
	var v := a.distance_to(j.global_position) * 2.0
	juego.entrada.vector = Vector2.ZERO
	await _espera(40)
	return v


func _corriendo() -> void:
	j.pon_talentos(null)
	j.global_position = Vector3.ZERO
	var antes := [await _marca(0.6), await _marca(1.0), await _marca(1.7)]
	_comprueba("sin estadisticas corre como siempre: %.2f al trote y %.2f a tope" % [antes[1], antes[2]], absf(antes[1] - Jugador.TROTA) < 0.05 and absf(antes[2] - Jugador.CORRE) < 0.05)
	for p: float in [99.0, 150.0]:
		_con(p)
		var va := [await _marca(0.6), await _marca(1.0), await _marca(1.3), await _marca(1.7)]
		print("-- velocidad %d: joystick a 0,6 %.1f m/s; a 1 %.1f; a 1,3 %.1f; a fondo %.1f" % [roundi(100.0 + p), va[0], va[1], va[2], va[3]])
		_comprueba("con %d puntos corre x%.2f a fondo" % [p, va[3] / Jugador.CORRE], absf(va[3] - Jugador.CORRE * (1.0 + 0.06 * p)) < 0.2)
		_comprueba("   y a medio joystick se queda en %.1f" % va[0], va[0] < antes[0] * 1.6)
		# frena en lo mismo que antes, en segundos
		j.global_position = Vector3(0.0, 0.0, 150.0)
		j.reset_physics_interpolation()
		juego.entrada.vector = Vector2(0.0, -1.7)
		var medio := 0
		while j.rapidez < Jugador.CORRE * j.velocidad * 0.98 and medio < 200:
			await _espera(1)
			medio += 1
		print("-- a mano tarda %.2f s y %.0f m en ir a fondo" % [medio / 60.0, Vector3(0.0, 0.0, 150.0).distance_to(j.global_position)])
		juego.entrada.vector = Vector2.ZERO
		var a := j.global_position
		var k := 0
		while j.rapidez > 0.05 and k < 200:
			await _espera(1)
			k += 1
		_comprueba("   y para en %.2f s y %.1f m" % [k / 60.0, a.distance_to(j.global_position)], k < 40)


## Una cadena de cuatro punetazos, con la animacion a la par: segundos que tarda y el brazo estirado en el momento de dar
func _pegando() -> void:
	var tarda := []
	for p: float in [0.0, 99.0]:
		if p > 0.0:
			_con(p)
		else:
			j.pon_talentos(null)
		var m: Marine = juego._marine("sable", j.global_position + j.global_basis.z * 1.2)
		m.pelea = false
		m.vida_maxima = 100000.0
		m.vida = m.vida_maxima
		j.repertorio.cambia(Repertorio.Modo.FISICO)
		await _espera(20)
		var golpe := j.repertorio.fisico[0] as Combo
		var dado := [0]
		m.golpeado.connect(func(_c: float, _d: Vector3) -> void: dado[0] += 1)
		var k := 0
		while dado[0] < 4 and k < 400:
			juego.botonera._pulsa(0)
			await _espera(1)
			k += 1
		tarda.append(k / 60.0)
		while golpe.activa:
			await _espera(1)
		juego.bots.erase(m)
		m.queue_free()
		await _espera(30)
	_comprueba("cuatro punetazos en %.2f s, y con velocidad 199 en %.2f" % tarda, tarda[1] < tarda[0] * 0.80 and tarda[1] > tarda[0] * 0.62)


## Contra las casas, a lo que mas se puede correr
func _paredes() -> void:
	juego.pon_villa()
	await _espera(4)
	_con(150.0)
	var e := Escenario.actual
	var hondo := 0.0
	var fuera := 0
	seed(11)
	for i in 60:
		var c: Array = VillaDatos.CAJAS.pick_random()
		var p := e.sitio_libre(Vector3(c[0], 0.0, c[1]), 0.4)
		j.global_position = p
		j.velocity = Vector3.ZERO
		j.rapidez = Jugador.CORRE * j.velocidad
		var d := Vector3(c[0], 0.0, c[1]) - p
		j.rumbo = atan2(d.x, d.z)
		j.reset_physics_interpolation()
		juego.camara.guinada = j.rumbo + PI + randf_range(-0.6, 0.6)
		juego.entrada.vector = Vector2(0.0, -1.7)
		for k in 45:
			await get_tree().physics_frame
			if not e.libre(j.global_position, 0.0):
				fuera += 1
			hondo = maxf(hondo, 0.32 - e._despejado(j.global_position, 0.4))
	juego.entrada.vector = Vector2.ZERO
	_comprueba("a %.1f m/s contra 60 casas, el cuerpo se mete %.3f m como mucho y nunca acaba dentro ni fuera del mapa (%d)" % [Jugador.CORRE * j.velocidad, hondo, fuera], hondo < 0.06 and fuera == 0)


## A mucha velocidad, lo que se puede romper no lo para: lo atraviesa. A la de siempre, si. Y a los animales no les hace nada
func _arrolla() -> void:
	var d := Destrozos.actual
	var e := Escenario.actual
	var pasa := {}
	var tarda := 0
	var pasos := 0
	for v: float in [6.6, 25.0, 66.0]:
		_con((v / Jugador.CORRE - 1.0) / 0.06)
		var bien := 0
		var todos := 0
		var animales := 0
		seed(4)
		for o in range(0, VillaRompible.CUANTOS, 7):
			if d._choques[o].is_empty() or d._d[o * d._n + Destrozos.BASE] > 0.6 or not d.entero(o):
				continue
			var c := Vector3(d._d[o * d._n], 0.0, d._d[o * d._n + Destrozos.Z])
			for k in 8:      # un lado por el que se llegue en linea recta y se salga por el otro
				var va := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0)
				var a := c - va * 4.5
				var b := c + va * 3.0
				if not e.libre(a, 0.5) or not e.libre(b, 0.5):
					continue
				if not e.corta(a + Vector3.UP * 0.5, c - va * 1.6 + Vector3.UP * 0.5, 0.4).is_empty() or not e.corta(b + Vector3.UP * 0.5, c + va * 1.6 + Vector3.UP * 0.5, 0.4).is_empty():
					continue
				j.global_position = a
				j.reset_physics_interpolation()
				j.empuje = Vector3.ZERO
				j.rumbo = atan2(va.x, va.z)
				j.rapidez = v
				juego.camara.guinada = j.rumbo + PI
				juego.entrada.vector = Vector2(0.0, -1.7)
				todos += 1
				for paso in 90:
					var us := Time.get_ticks_usec()
					if v > Destrozos.ARROLLA:
						d._cerca(Vector2(a.x, a.z), Vector2(a.x, a.z) + Vector2(va.x, va.z) * v * 0.05, 0.4, 0.1, 1.8)
						tarda += Time.get_ticks_usec() - us
						pasos += 1
					await _espera(1)
					if (j.global_position - c).dot(va) > 1.5:
						bien += 1
						break
				if d.nombre(o) in Destrozos.ANIMALES and not d.entero(o):
					animales += 1
				break
			if todos >= 40:
				break
		juego.entrada.vector = Vector2.ZERO
		pasa[v] = [bien, todos]
		_comprueba("a %.0f m/s atraviesa %d de %d cosas; rotas en el pueblo, %d; animales heridos, %d" % [v, bien, todos, d.rotos.size(), animales], animales == 0 and todos > 20)
		d.limpia()
		await _espera(30)
	var cede := {}
	for v: float in [6.6, 25.0, 66.0]:
		cede[v] = d._duenos.keys().filter(func(c: int) -> bool: return d.cede(c, v)).size()
	_comprueba("   y sabe decir a que se lleva por delante: de %d choques, %s" % [d._duenos.size(), cede], cede[6.6] == 0 and cede[25.0] > 100 and cede[66.0] > cede[25.0])
	_comprueba("   cuanto mas corre, menos lo para: %s; mirarlo cuesta %.0f us por paso" % [pasa, float(tarda) / maxi(1, pasos)], pasa[6.6][0] < pasa[25.0][0] and pasa[25.0][0] <= pasa[66.0][0] and pasa[66.0][0] > pasa[66.0][1] * 0.85)
