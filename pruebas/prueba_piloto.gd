extends "res://pruebas/base_prueba.gd"
## El boton Auto con dedos de verdad: va a por el enemigo y lo tumba, se para al soltarlo, mandan los dedos, no se atasca ni con todas las estadisticas, no
## deja nada puesto y no pisa a ningun otro boton.
##   PILOTO=basico,medidas,sueltos,cada_fruta,pueblo   elige partes      SEGUNDOS=<por caso en el pueblo, 120>      VELOCIDADES=1,2,2.5

const TODO := ["basico", "medidas", "sueltos", "cada_fruta", "pueblo"]

var j: Jugador
var b: Botonera
var a: BotonAuto
var cam: CamaraTercera


func _toca_hacer(que: String) -> bool:
	var pide := OS.get_environment("PILOTO")
	return pide == "" or que in pide.split(",")


func _corre() -> void:
	j = juego.jugador
	b = juego.botonera
	a = juego.auto_boton
	cam = juego.camara
	_comprueba("en las pruebas de siempre el boton ni esta ni se nota", not a.visible and j.piloto == null)
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	juego.pon_auto()
	await _espera(10)
	for que: String in TODO:
		if _toca_hacer(que):
			await call("_" + que)


func _quita_todos() -> void:
	for q: Bot in juego.bots:
		q.queue_free()
	juego.bots.clear()
	await _espera(3)


func _en_su_sitio() -> void:
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.rapidez = 0.0
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	cam.guinada = 0.0
	cam._sin_tocar = 99.0
	j.reset_physics_interpolation()
	for t in j.repertorio.todas():
		t.recarga = 0.0


## Con ese factor de velocidad y las armas de los talentos, o sin nada
func _con(velocidad: float, armas := false) -> void:
	if velocidad <= 1.0 and not armas:
		j.pon_talentos(null)
		return
	var t := Talentos.new()
	t.nivel = 100
	t.cuerpo.puntos[&"velocidad"] = (velocidad - 1.0) * 100.0
	for cual: StringName in [&"vida", &"fuerza"]:
		t.cuerpo.puntos[cual] = 0.0
	if armas:
		t.sigue_plan(["sable", "fusil"], 6)
	j.pon_talentos(t)


# ---------------------------------------------------------------- lo que promete el boton
func _basico() -> void:
	await _come("panal")
	j.repertorio.modo = Repertorio.Modo.FRUTA
	_en_su_sitio()
	# a la espalda de la camara
	var m: Marine = juego._marine("sable", Vector3(1.0, 0.0, 9.0))
	m.pelea = false
	await _espera(20)
	var lejos := m.global_position.distance_to(j.global_position)
	_toca(3, a.centro(), true)
	await _espera(2)
	_comprueba("al pulsarlo se enciende", j.piloto.puesto and a._encendido)
	var peor := 0.0
	var antes := cam.guinada
	var cae := -1
	var visto := -1
	for k in 60 * 40:
		await get_tree().process_frame
		peor = maxf(peor, absf(wrapf(cam.guinada - antes, -PI, PI)))
		antes = cam.guinada
		if visto < 0 and juego.camara.lente.is_position_in_frustum(m.pecho()):
			visto = k
		if m.muertes > 0:
			cae = k
			break
	_comprueba("va a por el que tiene a la espalda, a %.1f m, lo ve a los %.2f s y lo tumba a los %.1f s con %s" % [lejos, visto / 60.0, cae / 60.0, j.piloto.usadas], cae > 0 and visto >= 0)
	_comprueba("la camara gira como mucho %.2f grados por cuadro" % rad_to_deg(peor), rad_to_deg(peor) < 4.0)
	_comprueba("los botones no cambian de postura mientras tanto", b._modo() == Repertorio.Modo.FRUTA)
	# soltarlo
	for k in 400:
		if j.rapidez > 3.0:
			break
		await _espera(1)
	var iba := j.rapidez
	_toca(3, a.centro(), false)
	await _espera(2)
	var p0 := j.global_position
	_comprueba("al soltarlo se apaga y suelta el joystick", not j.piloto.puesto and not a._encendido and juego.entrada.vector == Vector2.ZERO)
	await _espera(60)
	var anda := p0.distance_to(j.global_position)
	for k in 400:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	await _espera(3)
	_comprueba("   iba a %.1f m/s y se para en %.1f m; vuelve a su postura (%s)" % [iba, anda, j.repertorio.postura()], j.rapidez < 0.1 and anda < 2.5 and j.repertorio.modo == Repertorio.Modo.FRUTA and j.seleccion.elegido == null)
	await _quita_todos()
	await _mandan()


## El joystick, una habilidad, la camara y elegir a otro mandan sobre el
func _mandan() -> void:
	_en_su_sitio()
	var m: Marine = juego._marine("sable", Vector3(0.0, 0.0, -11.0))
	m.pelea = false
	m.vida_maxima = 100000.0
	m.vida = 100000.0
	await _espera(5)
	_toca(3, a.centro(), true)
	await _espera(30)
	var joy := Vector2(150.0, juego.entrada.size.y - 250.0)
	var antes := m.global_position.distance_to(j.global_position)
	_toca(0, joy, true)
	await _mueve(0, joy, joy + Vector2(0, 130), 5)
	await _espera(50)
	var luego := m.global_position.distance_to(j.global_position)
	_comprueba("con el joystick hacia atras se aleja (%.1f -> %.1f m) y el resto sigue solo" % [antes, luego], luego > antes + 1.5 and j.piloto.puesto)
	_toca(0, joy + Vector2(0, 130), false)
	await _espera(70)
	_comprueba("al soltar el joystick vuelve a por el (%.1f m)" % m.global_position.distance_to(j.global_position), m.global_position.distance_to(j.global_position) < luego)
	# una habilidad
	var mal := []
	for i in 3:
		for t in j.repertorio.todas():
			t.recarga = 0.0
		var t: Tecnica = j.repertorio.fruta[i]
		_toca(1, b.centro(i), true)
		var sale := -1
		for k in 90:
			await _espera(1)
			if t.activa or t.recarga > 0.0:
				sale = k
				break
		_toca(1, b.centro(i), false)
		if sale < 0:
			mal.append(t.id)
		await _espera(40)
	_comprueba("la habilidad que se pulsa sale, haga lo que haga %s" % [mal], mal.is_empty())
	# la camara
	var p := Vector2(b.size.x * 0.6, b.size.y * 0.35)
	_toca(2, p, true)
	await _mueve(2, p, p + Vector2(150, 0), 10)
	var g := cam.guinada
	await _espera(60)
	var quieta := absf(wrapf(cam.guinada - g, -PI, PI))
	_toca(2, p + Vector2(150, 0), false)
	await _espera(150)
	var d := m.global_position - j.global_position
	var falta := absf(wrapf(atan2(-d.x, -d.z) - cam.guinada, -PI, PI))
	_comprueba("al arrastrar la camara se queda donde la dejan un rato (%.3f) y luego vuelve al rival (a %.2f)" % [quieta, falta], quieta < 0.02 and falta < 0.6)
	# elegir a otro
	var n: Marine = juego._marine("sable", j.global_position + Vector3(7.0, 0.0, 0.0))
	n.pelea = false
	await _espera(3)
	j.seleccion.elige(n)
	await _espera(5)
	_comprueba("si se elige a otro, va a por ese", j.piloto.presa == n)
	_toca(3, a.centro(), false)
	await _espera(3)
	_comprueba("   y al soltar sigue elegido el que se eligio", j.seleccion.elegido == n)
	j.seleccion.elige(null)
	await _quita_todos()
	await _espera(200)
	_toca(3, a.centro(), true)
	await _espera(60)
	_comprueba("sin nadie se queda quieto (%.2f m/s)" % j.rapidez, j.rapidez < 0.05 and j.piloto.puesto)
	_toca(3, a.centro(), false)
	await _espera(5)


# ---------------------------------------------------------------- el boton en pantalla
func _medidas() -> void:
	var antes := get_window().size
	for talla: Vector2i in [Vector2i(720, 1280), Vector2i(780, 1688), Vector2i(1600, 720), Vector2i(2400, 1080)]:
		get_window().size = talla
		juego._encaja()
		await _espera(3)
		_con(1.0, true)
		await _espera(3)
		var q := a.caja()
		var otros := {"minimapa": juego.minimapa.caja(), "fruta": b.caja_fruta(), "selector": b.caja_selector(), "talentos": juego.talentos_boton.caja()}
		var tapa := otros.keys().filter(func(k: String) -> bool: return q.intersects(otros[k]))
		var c := a.centro()
		var hueco := c.distance_to(juego.entrada._reposo()) - BotonAuto.RADIO - EntradaTactil.RADIO
		for i in 5:
			hueco = minf(hueco, c.distance_to(b.centro(i)) - BotonAuto.RADIO - b.radio(i))
		_comprueba("%dx%d (lienzo %s): mide %.0f, no pisa a nadie %s y el mas cercano queda a %.0f" % [talla.x, talla.y, a.size, q.size.x, tapa, hueco], q.size.x >= 72.0 and tapa.is_empty() and hueco > 8.0 and Rect2(Vector2.ZERO, a.size).encloses(q))
	_con(1.0)
	get_window().size = antes
	juego._encaja()
	await _espera(3)


# ---------------------------------------------------------------- lo que lo suelta
func _sueltos() -> void:
	var m: Marine = juego._marine("sable", Vector3(0.0, 0.0, -9.0))
	m.pelea = false
	_en_su_sitio()
	for que: String in ["el foco de la ventana", "la pantalla de los talentos", "caer"]:
		_toca(3, a.centro(), true)
		await _espera(25)
		var iba: bool = j.piloto.puesto and j.rapidez > 0.5
		match que:
			"el foco de la ventana":
				get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			"la pantalla de los talentos":
				Partida.archivo = "user://prueba_piloto.json"
				Partida.borra()
				juego.empieza_carrera()
				j.progreso.guarda = false
				juego.talentos_pantalla.abre()
			"caer":
				j.vida = 0.0
		await _espera(4)
		var suelto: bool = not j.piloto.puesto and juego.entrada.vector == Vector2.ZERO
		if que == "la pantalla de los talentos":
			juego.talentos_pantalla.cierra()
			Partida.borra()
			Partida.archivo = "user://partida.json"
		j.vida = j.vida_maxima
		await _espera(40)
		_comprueba("lo suelta %s, y no vuelve solo aunque siga el dedo" % que, iba and suelto and not j.piloto.puesto and j.rapidez < 0.1)
		_toca(3, a.centro(), false)
		await _espera(4)
	j.progreso = null
	j.pon_talentos(null)
	juego.talentos_boton.visible = false
	await _quita_todos()


# ---------------------------------------------------------------- las 17 frutas
func _puesto() -> String:
	var l := []
	if j.repertorio.en_marcha() != null:
		l.append("en marcha " + j.repertorio.en_marcha().id)
	if j.preso or j.intocable or j.oculto or j.retiene:
		l.append("estado")
	if not is_nan(j.apunta):
		l.append("apunta")
	if j._aire_meta != 0.0 or j._postura_meta != 0.0:
		l.append("postura")
	if absf(cam.lado) > 0.01 or absf(cam.aleja) > 0.01:
		l.append("camara")
	if not j._modelo.visible:
		l.append("invisible")
	return ", ".join(l)


func _cada_fruta() -> void:
	_con(1.0)
	var m: Marine = juego._marine("sable", Vector3(0.0, 0.0, -7.0))
	m.pelea = false
	m.vida_maxima = 1000000.0
	m.vida = 1000000.0
	for id: String in _frutas():
		await _una_fruta(id, m)
	await _quita_todos()


func _una_fruta(id: String, m: Marine) -> void:
	await _come(id)
	j.repertorio.modo = Repertorio.Modo.FRUTA
	_en_su_sitio()
	m.global_position = Vector3(0.0, 0.0, -7.0)
	j.piloto.usadas = {}
	var dejan := []
	var quedan: Array = j.repertorio.fruta.map(func(t: Tecnica) -> String: return t.id)
	var puesto := 0
	var pulsado := false
	for k in 60 * 150:
		# el boton se suelta a medias cada dos por tres, casi siempre con algo en marcha
		if puesto <= 0:
			_toca(3, a.centro(), not pulsado)
			pulsado = not pulsado
			puesto = randi_range(50, 420) if pulsado else 1
			if not pulsado:
				var n := 0
				while _puesto() != "" and n < 660:      # el dios despierto dura nueve segundos
					await _espera(1)
					n += 1
				if n >= 660:
					dejan.append(_puesto())
				await _espera(4)
				if j.rapidez > 0.1 and j.empuje.length() < 0.1 and _puesto() == "":
					await _espera(30)
					if j.rapidez > 0.1:
						dejan.append("anda a %.1f" % j.rapidez)
		puesto -= 1
		await get_tree().process_frame
		for t in j.repertorio.fruta:
			t.recarga = maxf(0.0, t.recarga - 2.0 / 60.0)
		if k % 600 == 0:
			j.vida = j.vida_maxima * (0.4 if (k / 600) % 2 == 1 else 1.0)
		if k % 240 < 100:      # como si le estuvieran pegando
			j._sin_dano = 0.0
		if m.global_position.length() > 30.0 or j.global_position.length() > 30.0:
			m.global_position = Vector3(0.0, 0.0, -7.0)
			j.global_position = Vector3.ZERO
		quedan = quedan.filter(func(t: String) -> bool: return not j.piloto.usadas.has(t))
		if quedan.is_empty() and k > 900 and not pulsado:
			break
	if pulsado:
		_toca(3, a.centro(), false)
	await _espera(240)
	if _puesto() != "":
		await _espera(420)
		if _puesto() != "":
			dejan.append("al final: " + _puesto())
	_comprueba("%s: usa las cinco %s y no deja nada puesto al soltar a medias %s" % [id, j.piloto.usadas, dejan], quedan.is_empty() and dejan.is_empty())


# ---------------------------------------------------------------- el pueblo
func _hondo(p: Vector3) -> float:
	return Escenario.actual._despejado(p, 0.6)


## Dos minutos contra tres marines con esa velocidad. `quien`: el jugador con el boton pulsado, o un rival llevado por la cabeza de siempre
func _caso(velocidad: float, con_boton: bool, segundos: int) -> Dictionary:
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	var u: Jugador = j
	_en_su_sitio()
	if con_boton:
		await _come("panal")
		_con(velocidad)
	else:
		u = juego._bot("panal", Vector3.ZERO)
		u.bando = j.bando
		u.humano = null
		u.regenera = j.regenera
		u.aguante = j.aguante
		j.global_position = Vector3(0, 0, 400)
		j.oculto = true
		if velocidad > 1.0:
			var t := Talentos.new()
			t.nivel = 100
			for cual: StringName in [&"vida", &"fuerza"]:
				t.cuerpo.puntos[cual] = 0.0
			t.cuerpo.puntos[&"velocidad"] = (velocidad - 1.0) * 100.0
			u.pon_talentos(t)
	var ellos: Array[Marine] = []
	for i in 3:
		var m: Marine = juego._marine("", Vector3(3.0 * (i - 1), 0.0, -8.0))
		m.humano = u
		ellos.append(m)
	await _espera(3)
	if con_boton:
		_toca(3, a.centro(), true)
	var r := {"giro": 0.0, "atasco": 0.0, "donde": "", "dentro": 0, "corre": 0.0, "recorre": 0.0, "vida": INF, "encima": 0}
	var antes := cam.guinada
	var sitio := u.global_position
	var quieto := 0.0
	var ultimo := u.global_position
	for k in segundos * 60:
		await get_tree().physics_frame
		if con_boton:
			r["giro"] = maxf(r["giro"], absf(wrapf(cam.guinada - antes, -PI, PI)))
			antes = cam.guinada
		var p := u.global_position
		r["recorre"] += p.distance_to(ultimo)
		ultimo = p
		r["corre"] = maxf(r["corre"], u.rapidez)
		r["vida"] = minf(r["vida"], u.vida)
		if not u.en_pie() and u is Bot:
			u.vida = u.vida_maxima
			(u as Bot)._caido_t = -1.0
			(u as Bot)._limpia()
			r["caidas"] = r.get("caidas", 0) + 1
		r["dentro"] += int(_hondo(p) < 0.1 and not u.preso)
		var marcha := u.repertorio.en_marcha()
		var quiere := u.entrada.vector.length() > 0.5 and u.puede_actuar() and u.freno() > 0.5 and (marcha == null or marcha.paso() > 0.5)
		if not quiere or p.distance_to(sitio) > 0.5:
			sitio = p
			quieto = 0.0
		quieto += 1.0 / 60.0
		if quieto > r["atasco"]:
			r["atasco"] = quieto
			r["donde"] = "(%.1f, %.1f)" % [p.x, p.z]
	if con_boton:
		_toca(3, a.centro(), false)
	var bajas := 0
	for m in ellos:
		bajas += m.muertes
	r["bajas"] = bajas * 60.0 / segundos
	r["usadas"] = (u as Bot).usadas if u is Bot else j.piloto.usadas.duplicate()
	j.piloto.usadas = {}
	j.oculto = false
	await _quita_todos()
	_con(1.0)
	return r


func _pueblo() -> void:
	if Escenario.actual == null:
		juego.pon_villa()
	await _espera(4)
	var segundos := int(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 120
	var velocidades := Array(OS.get_environment("VELOCIDADES").split(",")).map(func(x: String) -> float: return float(x)) if OS.get_environment("VELOCIDADES") != "" else [1.0, 2.0, 2.5]
	for v: float in velocidades:
		var r: Dictionary = await _caso(v, true, segundos)
		print("-- Auto x%.1f: %s" % [v, r])
		var q: Dictionary = await _caso(v, false, segundos)
		print("-- rival x%.1f: %s" % [v, q])
		_comprueba("velocidad %.1f, %d s: tumba %.1f por minuto (la cabeza de siempre, %.1f); corre hasta %.1f m/s y anda %.0f m" % [v, segundos, r["bajas"], q["bajas"], r["corre"], r["recorre"]], r["bajas"] > q["bajas"] * 0.9)
		_comprueba("   nunca mas de 3 s atascado (el peor, %.1f s en %s)" % [r["atasco"], r["donde"]], r["atasco"] <= 3.0)
		_comprueba("   el cuerpo nunca dentro de una pared (%d)" % r["dentro"], r["dentro"] == 0)
		_comprueba("   la camara, sin saltos: %.2f grados por cuadro como mucho" % rad_to_deg(r["giro"]), rad_to_deg(r["giro"]) < 4.0)
