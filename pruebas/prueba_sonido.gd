extends "res://pruebas/base_prueba.gd"
## El sonido, sin oirlo: todo lo que se pide existe, todas las habilidades de las 17 frutas, las armas y los duenos tienen el suyo, no se piden mas voces de las que caben,
## el mismo sonido no se amontona, lo lejano y lo de la derecha salen como tienen que salir, un golpe fuerte suena distinto de uno flojo y callado no pide nada.

const NO_SON := ["perdigon", "bala", "bola", "medialuna", "golpe", "eco"]      ## fichas de Choque que no son una habilidad de nadie

var j: Jugador


func _corre() -> void:
	j = juego.jugador
	await _espera(30)
	_nombres()
	_habilidades()
	await _voces()
	await _de_donde()
	await _golpes()
	await _motor()
	_cuesta()
	await _callado()


func _pide(que: Callable) -> Array:
	Sonido.apuntes.clear()
	Sonido.apunta = true
	que.call()
	Sonido.apunta = false
	return Sonido.apuntes.filter(func(q: Array) -> bool: return not str(q[1]).begins_with("#") and not str(q[1]).begins_with("!"))


## Lo que piden los guiones, escrito entre comillas, y lo que se monta con trozos
func _nombres() -> void:
	var mal := []
	var vistos := 0
	var re := RegEx.create_from_string("Sonido\\.toca(?:\\.bind)?\\(\"([a-z_0-9]+)\"\\s*[,)]")
	for f: String in _guiones("res://guiones"):
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			vistos += 1
			if not IndiceSonidos.SONIDOS.has(m.get_string(1)):
				mal.append("%s en %s" % [m.get_string(1), f.get_file()])
	for m: String in Sonido.MATERIALES + ["vidrio", "papel", "madera_grande", "piedra_grande"]:
		if not IndiceSonidos.SONIDOS.has("rompe_" + m):
			mal.append("rompe_" + m)
	for s: String in SonidoSuelos.TODOS:
		if not IndiceSonidos.SONIDOS.has("paso_" + s):
			mal.append("paso_" + s)
	for i in SonidoDirector.AVISOS:
		if not IndiceSonidos.SONIDOS.has("aviso_%d" % i):
			mal.append("aviso_%d" % i)
	for v: Array in SonidoDirector.VOCES.values():
		if not IndiceSonidos.SONIDOS.has(v[0]):
			mal.append(v[0])
	for c: String in SonidoHabilidades.CUBRE.values():
		if not IndiceSonidos.SONIDOS.has(c):
			mal.append(c)
	for id: String in SonidoHabilidades.TODAS:
		var suyo: Dictionary = SonidoHabilidades.TODAS[id]
		for cuando: String in suyo:
			if cuando in ["corta", "hueco", "calla"]:
				continue
			var l: Array = [suyo[cuando][0]] if cuando == "cada" else (suyo[cuando] if suyo[cuando] is Array else [suyo[cuando]])
			for n: String in l:
				if not IndiceSonidos.SONIDOS.has(n):
					mal.append("%s de %s" % [n, id])
	_comprueba("todo nombre que se pide existe (%d en los guiones) %s" % [vistos, ", ".join(mal)], mal.is_empty() and vistos > 25)
	var familias := {}
	for q: Array in IndiceSonidos.SONIDOS.values():
		familias[q[2]] = true
	_comprueba("todas las familias tienen su alcance", familias.keys().all(func(f: String) -> bool: return Sonido.FAMILIAS.has(f)))


func _guiones(de: String) -> Array:
	var r := []
	for d in DirAccess.get_directories_at(de):
		r.append_array(_guiones(de + "/" + d))
	for f in DirAccess.get_files_at(de):
		if f.ends_with(".gd"):
			r.append(de + "/" + f)
	return r


func _habilidades() -> void:
	var sin := []
	var cuantas := 0
	var frutas := Frutas.TODAS.duplicate()
	if OS.get_environment("FRUTA") != "" and not OS.get_environment("FRUTA") in frutas:      # una que todavia no sale en la lista
		frutas.append(OS.get_environment("FRUTA"))
	for id: String in frutas:
		for t: Tecnica in Frutas.tecnicas(id):
			cuantas += 1
			if not SonidoHabilidades.TODAS.has(t.id):
				sin.append("%s/%s" % [id, t.id])
		if not SonidoHabilidades.CUBRE.has(id):
			sin.append("lo que cubre a " + id)
	_comprueba("las %d habilidades de las %d frutas tienen su sonido %s" % [cuantas, frutas.size(), " ".join(sin)], sin.is_empty() and cuantas == frutas.size() * 5)
	sin.clear()
	cuantas = 0
	var t := Talentos.new()
	t.nivel = 20
	t.libre = true
	for r: Script in Ramas.TODAS:
		for id: String in r.TECNICAS:
			t.aprende(id)
	j.pon_talentos(t)
	for m in j.repertorio.modos():
		if m != Repertorio.Modo.FRUTA:
			j.repertorio.cambia(m)
			for q: Tecnica in j.repertorio.actuales():
				cuantas += 1
				if not SonidoHabilidades.TODAS.has(q.id):
					sin.append(q.id)
	for f: String in _guiones("res://guiones/duenos") + _guiones("res://guiones/marines") + _guiones("res://guiones/armas"):
		var m := RegEx.create_from_string("\\tsuper\\(\"([a-z]+)\", \"").search(FileAccess.get_file_as_string(f))
		if m != null:
			cuantas += 1
			if not SonidoHabilidades.TODAS.has(m.get_string(1)):
				sin.append(m.get_string(1))
	_comprueba("y las %d de las armas, el cuerpo y los duenos %s" % [cuantas, " ".join(sin)], sin.is_empty() and cuantas > 14)
	j.pon_talentos(null)


func _voces() -> void:
	var nombres: Array = IndiceSonidos.SONIDOS.keys()
	var l := _pide(func() -> void:
		for i in 90:
			Sonido.toca(nombres[i * 2 % nombres.size()], j.pecho(), 1.0))
	var usadas := {}
	for q: Array in l:
		usadas[q[5]] = true
	_comprueba("de noventa a la vez no suenan mas de %d (%d)" % [Sonido.VOCES, usadas.size()], usadas.size() <= Sonido.VOCES and usadas.size() > 15)
	await _espera(200)
	l = _pide(func() -> void:
		for i in 6:
			Sonido.toca("golpe_flojo", j.pecho()))
	_comprueba("el mismo, dos veces como mucho en %d ms (%d)" % [Sonido.JUNTAS * 1000.0, l.size()], l.size() == 2)
	await _espera(200)
	# si no caben, fuera la mas floja: con todo lleno de pasos, una explosion entra y otro paso no
	for i in Sonido.VOCES:
		Sonido.uno._fin[i] = Sonido.uno._reloj + 5.0
		Sonido.uno._peso[i] = 0.5 if i != 7 else 0.2
	l = _pide(func() -> void: Sonido.toca("paso_arena", j.pecho(), 0.3))
	var entra := _pide(func() -> void: Sonido.toca("explosion", j.pecho()))
	_comprueba("lleno, lo flojo no entra y lo fuerte quita a lo mas flojo", l.is_empty() and entra.size() == 1 and entra[0][5] == 7)
	for i in Sonido.VOCES:
		Sonido.uno._fin[i] = 0.0


func _de_donde() -> void:
	var d: Vector3 = get_viewport().get_camera_3d().global_basis.x
	await _espera(20)
	var der: Array = _pide(func() -> void: Sonido.toca("rompe_barro", j.pecho() + d * 9.0))[0]
	await _espera(20)
	var izq: Array = _pide(func() -> void: Sonido.toca("rompe_barro", j.pecho() - d * 9.0))[0]
	await _espera(20)
	var cerca: Array = _pide(func() -> void: Sonido.toca("rompe_barro", j.pecho()))[0]
	await _espera(20)
	var lejos := _pide(func() -> void: Sonido.toca("rompe_barro", j.pecho() + d * 900.0))
	_comprueba("lo de la derecha, a la derecha (%.2f), y lo de la izquierda, a la izquierda (%.2f)" % [der[3], izq[3]], der[3] > 0.25 and izq[3] < -0.25 and absf(cerca[3]) < 0.1)
	_comprueba("cerca suena entero (%.2f), a nueve metros menos (%.2f) y a novecientos nada" % [cerca[2], der[2]], cerca[2] > 0.95 and der[2] < 0.8 and lejos.is_empty())
	await _espera(20)
	var tonos := {}
	var tomas := {}
	for i in 30:
		for q: Array in _pide(func() -> void: Sonido.toca("golpe_flojo", j.pecho())):
			tonos[snappedf(q[4], 0.001)] = true
			tomas[Sonido.uno._ultima["golpe_flojo"][2]] = true
		await _espera(5)
	_comprueba("cada vez con otro tono (%d) y otra toma (%d)" % [tonos.size(), tomas.size()], tonos.size() > 15 and tomas.size() >= 3 and tonos.keys().all(func(x: float) -> bool: return absf(x - 1.0) <= Sonido.TONO + 0.001))


func _golpes() -> void:
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0, 0, -2.5), false)
	await _espera(5)
	var suena := {}
	for par: Array in [["flojo", 0.03], ["medio", 0.13], ["fuerte", 0.35]]:
		a.vida = a.vida_maxima
		suena[par[0]] = _pide(func() -> void: a.recibe(a.vida_maxima * float(par[1]), Vector3.FORWARD, 3.0)).map(func(q: Array) -> String: return q[1])
		await _espera(30)
	_comprueba("cada golpe suena segun lo que pesa %s" % JSON.stringify(suena), "golpe_flojo" in suena["flojo"] and "golpe_medio" in suena["medio"] and "golpe_fuerte" in suena["fuerte"])
	Sonido.apuntes.clear()
	Sonido.apunta = true
	a.recibe(a.vida_maxima * 5.0, Vector3.FORWARD, 3.0)
	await _espera(5)
	Sonido.apunta = false
	var l := Sonido.apuntes.map(func(q: Array) -> String: return q[1])
	_comprueba("tumbar a alguien se oye", "remate" in l)


## Lo que le cuesta al juego cada cosa, en microsegundos: lo menos de veinte tandas, que lo demas es la maquina. En una pelea con cuatro enemigos se pide un sonido cada
## cuatro cuadros y van andando cinco (prueba_graba)
func _cuesta() -> void:
	Sonido.cinta = []
	var de := {
		"un cuadro sin nada": func() -> void: Sonido.uno._process(0.0001),
		"mirar el juego (cuatro veces por segundo)": func() -> void:
			Sonido.uno._director._t = 0.0
			Sonido.uno._director._process(0.0001),
		"un sonido": func() -> void:
			Sonido.uno._reloj += 1.0
			Sonido.toca("golpe_medio", j.pecho() + Vector3(2.0, 0.0, 3.0))
			Sonido.uno._process(0.0001),
		"un golpe entero": func() -> void:
			Sonido.uno._reloj += 1.0
			Sonido.golpe(j, null, 1.0, 1.0, "puntada")
			Sonido.uno._process(0.0001),
		"uno que anda": func() -> void: Sonido.anda(j, 0.01, 0.0001),
	}
	j.rapidez = 3.0
	var v := {}
	for n: String in de:
		var menos := INF
		for k in 20:
			var t := Time.get_ticks_usec()
			for i in 100:
				de[n].call()
			menos = minf(menos, (Time.get_ticks_usec() - t) / 100.0)
		v[n] = menos
	j.rapidez = 0.0
	Sonido.cinta = null
	var cuadro: float = v["un cuadro sin nada"] + v["mirar el juego (cuatro veces por segundo)"] / 15.0 + v["un golpe entero"] * 0.25 + v["uno que anda"] * 5.0
	print("COSTE sonido, us: ", ", ".join(v.keys().map(func(n: String) -> String: return "%s %.1f" % [n, v[n]])), "; un cuadro de pelea, %.1f" % cuadro)
	_comprueba("un cuadro de pelea cuesta %.3f ms" % (cuadro / 1000.0), cuadro < 100.0)


## Quien mezcla fuera de la web. Aqui no hay altavoces: se mira que abra las tomas y las musicas y que no de errores
func _motor() -> void:
	var m := SonidoMotor.new()
	add_child(m)
	var mal := []
	for n: String in IndiceSonidos.SONIDOS:
		var d: Array = IndiceSonidos.SONIDOS[n]
		var t := m._toma(d[0])
		if t == null or t.get_length() < float(d[3]) * 0.5 or t.get_length() > float(d[3]) + 0.4:
			mal.append("%s %.2f" % [n, t.get_length() if t != null else -1.0])
	_comprueba("fuera de la web se abren los mismos archivos %s" % [mal.slice(0, 6)], mal.is_empty())
	m.toca(int(IndiceSonidos.SONIDOS["golpe_fuerte"][0]), 3, 0.8, 1.02, j.pecho())
	m.toca(int(IndiceSonidos.SONIDOS["toque"][0]), 4, 0.8, 1.0, Vector3.INF)
	for n: String in IndiceSonidos.BUCLES:
		m.ambiente(n, 0.5, 1.0)
	var puestas := []
	for n: String in IndiceSonidos.MUSICAS:
		m.musica(n)
		await _espera(3)
		if m._musica.stream != null and m._musica.stream.get_length() > 50.0 and m._musica.stream.loop:
			puestas.append(n)
	_comprueba("y las cuatro musicas y los %d ambientes, que dan la vuelta" % m._suenan.size(), puestas.size() == 4 and m._suenan.size() == IndiceSonidos.BUCLES.size() and m._suenan.values().all(func(q: Array) -> bool: return (q[0].stream as AudioStreamMP3).loop))
	m.musica("")
	m.calla(3)
	for n: String in IndiceSonidos.BUCLES:
		m.ambiente(n, 0.0, 1.0)
	await _espera(200)
	_comprueba("al quitarlos se callan", m._suenan.is_empty() and not m._musica.playing)
	m.queue_free()


func _callado() -> void:
	Sonido.efectos = false
	Sonido.con_musica = false
	Sonido.vibra = false
	Sonido.volumenes()
	await _espera(40)
	var antes := Sonido.uno.pedidos
	Sonido.apuntes.clear()
	Sonido.apunta = true
	var a := _enemigo(Enemigo.Tipo.PEGADOR, j.global_position + Vector3(0, 0, -2.0), false)
	for i in 60:
		if i % 10 == 0:
			juego.botonera._pulsa(0)
			a.recibe(5.0, Vector3.FORWARD)
		await _espera(3)
		juego.botonera._suelta(0)
	Sonido.apunta = false
	var l := Sonido.apuntes.filter(func(q: Array) -> bool: return not str(q[1]).begins_with("#"))
	_comprueba("callado no pide nada (%d) %s" % [l.size(), l.slice(0, 4)], Sonido.uno.pedidos == antes and l.is_empty())
	Sonido.de_datos({"efectos": true, "musica": false, "vibra": true})
	_comprueba("y lo que se elige va y vuelve de la partida", Sonido.a_datos() == {"efectos": true, "musica": false, "vibra": true})
	Sonido.con_musica = true
	_comprueba("no se ha pedido ninguno que no exista %s" % [Sonido.faltan], Sonido.faltan.is_empty())
