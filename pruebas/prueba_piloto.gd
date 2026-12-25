extends "res://pruebas/base_prueba.gd"
## El boton Auto con dedos de verdad: va a por el enemigo y lo tumba, se para al soltarlo, mandan los dedos, no se atasca ni con todas las estadisticas, no
## deja nada puesto y no pisa a ningun otro boton.
##   PILOTO=basico,medidas,sueltos,cada_fruta,armas,pueblo,carreras   elige partes      SEGUNDOS=<por caso en el pueblo, 120>      VELOCIDADES=1,3,6,10

## Alguien que juega bien: no descansa entre una y otra, no espera a nada y escoge siempre lo que mas dano hace de lo que tiene listo. El boton no debe llegar a tanto
class Persona:
	extends Piloto

	const PEGA := {"prensa": 5.0, "tenaza": 3.0, "ariete": 3.0, "golpe": 1.0, "muro": 0.15, "domo": 0.15}

	func _init(quien_: Jugador) -> void:
		super(quien_)
		respiro = Vector2(0.0, 0.04)

	func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
		return super(t, p, lejos) * pow(PEGA.get(t.id, 1.0), 2.0)

	func _a_punto(lejos: float) -> bool:
		return _suya == null and _pausa <= 0.0 and _idea != null and lejos >= _plan["desde"] and lejos <= _plan["hasta"] and _a_la_vista and quien.repertorio.en_marcha() == null


const CURTIDO := 100.0                  ## en vez de una velocidad: alguien de nivel 100 de verdad, contra los marines que le tocan
const A_TIRO := 14.5                    ## metros a los que se da por llegado: aun no alcanza ninguna de sus habilidades
const TODO := ["basico", "medidas", "sueltos", "cada_fruta", "armas", "pueblo", "carreras"]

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
	juego._empezado = true      # si no, al primer toque se ponen a pelear los que aqui tienen que estarse quietos
	await _espera(10)
	for que: String in TODO:
		if _toca_hacer(que):
			await call("_" + que)
	for que: String in ["traza", "colas", "fotos"]:      # estas, solo si se piden
		if que in OS.get_environment("PILOTO").split(","):
			await call("_" + que)


func _quita_todos() -> void:
	for q: Bot in juego.bots:
		q.pelea = false
		q._suelta_boton()
	for k in 420:      # en el juego no se borra a nadie: lo que tengan en el aire los busca
		if get_tree().get_nodes_in_group(Barrera.GRUPO).all(func(x: Node) -> bool: return x is Muralla) and juego.bots.all(func(q: Bot) -> bool: return q.repertorio.en_marcha() == null):
			break
		await _espera(1)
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


## Con ese factor de velocidad y nada mas: sin nivel, los marines siguen siendo los rasos de siempre y se compara solo lo que da correr
func _con(velocidad: float, armas := false) -> void:
	_rapido(j, velocidad, armas)


func _rapido(u: Jugador, velocidad: float, armas := false) -> void:
	u.pon_talentos(null)
	if armas:
		var t := Talentos.new()
		t.nivel = 7
		t.sigue_plan(["sable", "fusil"], 6)
		u.pon_talentos(t)
	u.velocidad = velocidad
	u._presteza = 1.0 + Estadisticas.PRESTEZA * (velocidad - 1.0) / float(Estadisticas.DA[&"velocidad"])
	u._prepara_carrera()


## Alguien de nivel 100 de verdad, que ha corrido mucho: talentos de todas las ramas, y los marines que le tocan
func _curtido(u: Jugador) -> void:
	var t := Talentos.new()
	t.nivel = 100
	t.cuerpo.reparte(100, {&"velocidad": 1.0})
	for r: Script in [RamaFruta, RamaTemple, RamaEspadas]:
		t.sigue_plan(r.TALENTOS.keys(), 33)
	u.pon_talentos(t)
	u.vida = u.vida_maxima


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
	var lanzo: int = j.piloto.usadas.values().reduce(func(x: int, y: int) -> int: return x + y, 0)
	var vuelve := -1
	for k in 300:
		await _espera(1)
		var van: int = j.piloto.usadas.values().reduce(func(x: int, y: int) -> int: return x + y, 0)
		if m.global_position.distance_to(j.global_position) < luego - 1.0 or van > lanzo:
			vuelve = k
			break
	_comprueba("al soltar el joystick vuelve a por el, a los %.1f s" % (vuelve / 60.0), vuelve >= 0)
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
	m.vida_maxima = 1e6      # que siga en pie: sin nadie a por quien ir, no hay carrera que cortar
	m.vida = 1e6
	for que: String in ["el foco de la ventana", "la pantalla de los talentos", "caer"]:
		_en_su_sitio()
		m.global_position = Vector3(0.0, 0.0, -9.0)
		m.reset_physics_interpolation()
		_toca(3, a.centro(), true)
		await _espera(25)
		var iba: bool = j.piloto.puesto and j.rapidez > 0.5
		match que:
			"el foco de la ventana":
				get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			"la pantalla de los talentos":
				Partida.archivo = "user://prueba_piloto_%d.json" % OS.get_process_id()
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


## Con talentos de todas las ramas usa tambien los golpes, el sable y el fusil, cambiando de postura; los botones se quedan en la de quien juega, y un dedo
## que ya estaba en una habilidad sigue mandando en ella
func _armas() -> void:
	var t := Talentos.new()
	t.nivel = 100
	for r: Script in Ramas.TODAS:
		t.sigue_plan(r.TALENTOS.keys(), 24)
	await _come("forja")
	j.pon_talentos(t)
	j.repertorio.modo = Repertorio.Modo.FRUTA
	_en_su_sitio()
	var m: Marine = juego._marine("sable", Vector3(0.0, 0.0, -7.0))
	m.pelea = false
	m.vida_maxima = 1000000.0
	m.vida = 1000000.0
	j.piloto.usadas = {}
	var i: int = j.repertorio.fruta.find_custom(func(x: Tecnica) -> bool: return x.id == "rafaga")
	_toca(1, b.centro(i), true)
	await _espera(12)
	_toca(3, a.centro(), true)
	await _espera(30)
	var sigue: bool = j.repertorio.fruta[i].activa
	_toca(1, b.centro(i), false)
	await _espera(30)
	_comprueba("la habilidad que ya tenia un dedo sigue al pulsar Auto y acaba al levantarlo", sigue and not j.repertorio.fruta[i].activa and j.piloto.puesto)
	var posturas := {}
	var mal := 0
	var colgada := 0
	for k in 60 * 60:
		await get_tree().process_frame
		var marcha := j.repertorio.en_marcha()
		if marcha != null:
			var suya := j.repertorio.modo_de(marcha)
			posturas[j.repertorio.nombre_modo(suya)] = posturas.get(j.repertorio.nombre_modo(suya), 0) + 1
			mal += int(j.repertorio.modo != suya)
		mal += int(b._modo() != Repertorio.Modo.FRUTA)
		colgada += int(marcha == null and j._postura_meta != 0.0 and j.arsenal.arma != Arsenal.SABLE)
	_comprueba("usa las cuatro posturas %s, cada habilidad con su arma en la mano y los botones quietos (%d mal): %s" % [posturas, mal, j.piloto.usadas], posturas.size() == 4 and mal == 0)
	_comprueba("   y no se queda con la guardia del sable en alto al cambiar de arma (%d cuadros)" % colgada, colgada < 5)
	_toca(3, a.centro(), false)
	for k in 600:
		await _espera(1)
		if _puesto() == "":
			break
	await _espera(20)
	_comprueba("al soltar vuelve a la fruta, sin armas en la mano (%s) %s" % [j.repertorio.postura(), _puesto()], j.repertorio.modo == Repertorio.Modo.FRUTA and j.arsenal.arma == Arsenal.NADA and _puesto() == "")
	j.pon_talentos(null)
	await _quita_todos()


# ---------------------------------------------------------------- el pueblo
func _hondo(p: Vector3) -> float:
	return Escenario.actual._despejado(p, 0.6)


func _pon_a(u: Jugador, velocidad: float) -> void:
	if velocidad == CURTIDO:
		_curtido(u)
	else:
		_rapido(u, velocidad)


## Dos minutos contra tres marines con esa velocidad. `quien`: el jugador con el boton pulsado, o un rival llevado por la cabeza de siempre
func _caso(velocidad: float, con_boton: bool, segundos: int) -> Dictionary:
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	var u: Jugador = j
	_en_su_sitio()
	if con_boton:
		await _come("panal")
		_pon_a(u, velocidad)
	else:
		u = juego._bot("panal", Vector3.ZERO)
		u.bando = j.bando
		u.humano = null
		u.regenera = j.regenera
		u.aguante = j.aguante
		j.global_position = Vector3(0, 0, 400)
		j.oculto = true
		_pon_a(u, velocidad)
	var ellos: Array[Marine] = []
	for i in 3:
		var m: Marine = juego._marine("", Vector3(3.0 * (i - 1), 0.0, -8.0))
		m.humano = u
		ellos.append(m)
	await _espera(3)
	if con_boton:
		_toca(3, a.centro(), true)
	var r := {"giro": 0.0, "atasco": 0.0, "donde": "", "dentro": 0, "a_fondo": 0.0, "recorre": 0.0, "vida": INF}
	var antes := cam.guinada
	var sitio := u.global_position
	var quieto := 0.0
	var ultimo := u.global_position
	var reparte := {}
	var ultima: Luchador = null
	var va_por: Tecnica = null
	var lanzado := false
	var golpes := []
	for k in segundos * 60:
		await get_tree().physics_frame
		if con_boton:
			r["giro"] = maxf(r["giro"], absf(wrapf(cam.guinada - antes, -PI, PI)))
			antes = cam.guinada
		var p := u.global_position
		r["recorre"] += p.distance_to(ultimo)
		ultimo = p
		r["a_fondo"] = maxf(r["a_fondo"], u.rapidez)
		r["vida"] = minf(r["vida"], u.vida)
		if not u.en_pie() and u is Bot:
			u.vida = u.vida_maxima
			(u as Bot)._caido_t = -1.0
			(u as Bot)._limpia()
			r["caidas"] = r.get("caidas", 0) + 1
		r["dentro"] += int(_hondo(p) < 0.1 and not u.preso)
		var marcha := u.repertorio.en_marcha()
		var hace := "pega" if marcha != null else ("corre" if u.rapidez > 3.5 else "duda")
		reparte[hace] = reparte.get(hace, 0) + 1
		if con_boton and j.piloto.presa != null:
			if j.piloto.presa != ultima:
				ultima = j.piloto.presa
				r["cambia"] = r.get("cambia", 0) + 1
			if marcha != null and marcha.id == "golpe" and va_por != marcha:
				golpes.append(p.distance_to(ultima.global_position))
			va_por = marcha
		if u.rapidez > maxf(5.0, Jugador.CORRE * velocidad * 0.3) and velocidad < 50.0:
			if not lanzado:
				r["carreras"] = r.get("carreras", 0) + 1
			lanzado = true
		elif u.rapidez < 3.5:
			lanzado = false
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
	for que: String in reparte:
		r[que] = "%d %%" % (100.0 * reparte[que] / (segundos * 60.0))
	if golpes:
		r["golpea_a"] = snappedf(golpes.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / golpes.size(), 0.01)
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
	var velocidades := Array(OS.get_environment("VELOCIDADES").split(",")).map(func(x: String) -> float: return float(x)) if OS.get_environment("VELOCIDADES") != "" else [1.0, 3.0, 6.0, 10.0]
	for v: float in velocidades:
		var r: Dictionary = await _caso(v, true, segundos)
		print("-- Auto x%.1f: %s" % [v, r])
		var q: Dictionary = await _caso(v, false, segundos)
		print("-- rival x%.1f: %s" % [v, q])
		j.piloto = Persona.new(j)
		var h: Dictionary = await _caso(v, true, segundos)
		print("-- persona x%.1f: %s" % [v, h])
		j.piloto = Piloto.new(j)
		_comprueba("velocidad %.1f, %d s: tumba %.1f por minuto (la cabeza de siempre, %.1f; quien juegue bien, %.1f); corre hasta %.1f m/s y anda %.0f m" % [v, segundos, r["bajas"], q["bajas"], h["bajas"], r["a_fondo"], r["recorre"]], r["bajas"] > q["bajas"] * 0.9)
		_comprueba("   nunca mas de 3 s atascado (el peor, %.1f s en %s)" % [r["atasco"], r["donde"]], r["atasco"] <= 3.0)
		_comprueba("   el cuerpo nunca dentro de una pared (%d)" % r["dentro"], r["dentro"] == 0)
		_comprueba("   la camara, sin saltos: %.2f grados por cuadro como mucho" % rad_to_deg(r["giro"]), rad_to_deg(r["giro"]) < 4.0)


## De una punta a otra del pueblo a por uno que no se mueve: ni se queda en una esquina ni se pasa de calle. La marca es el camino mas corto a esa velocidad
func _carreras() -> void:
	if Escenario.actual == null:
		juego.pon_villa()
	await _espera(4)
	var e := Escenario.actual
	var velocidades := Array(OS.get_environment("VELOCIDADES").split(",")).map(func(x: String) -> float: return float(x)) if OS.get_environment("VELOCIDADES") != "" else [1.0, 3.0, 6.0, 10.0]
	var antes_media := get_window().size
	get_window().size = Vector2i(780, 1688)      # donde menos se ve a los lados
	juego._encaja()
	var m: Marine = juego._marine("sable", Vector3.ZERO)
	m.pelea = false
	m.vida_maxima = 1000000.0
	m.vida = 1000000.0
	for v: float in velocidades:
		seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
		await _come("panal")
		_con(v)
		var hijos := j.get_child_count()
		var trazos := 0
		var salto := 0.0
		var fuera := 0
		var seguidos := 0
		var mas_fuera := 0
		var lente := cam.lente.global_position
		var metros := 0.0
		var tarda := 0.0
		var hace := 0.0
		var roza := 0
		var pasos := 0
		var peor := 0.0
		var donde := ""
		var giro := 0.0
		var no_llega := []
		var pasado := 0.0
		var viajes := int(OS.get_environment("VIAJES")) if OS.get_environment("VIAJES") != "" else 12
		var sale := Vector3.ZERO
		for i in viajes:
			var c: Array = VillaDatos.CAJAS.pick_random()
			var meta := e.sitio_libre(Vector3(c[0], 0.0, c[1]), 0.6)
			while meta.distance_to(sale) < 35.0:
				c = VillaDatos.CAJAS.pick_random()
				meta = e.sitio_libre(Vector3(c[0], 0.0, c[1]), 0.6)
			_en_su_sitio()
			j.global_position = sale
			j.reset_physics_interpolation()
			m.global_position = meta
			m.reset_physics_interpolation()
			var largo := _largo(e, sale, meta)
			await _espera(2)
			_toca(3, a.centro(), true)
			var sitio := sale
			var quieto := 0.0
			var antes := cam.guinada
			var ultimo := sale
			var llega := -1
			for k in 60 * 40:
				await get_tree().physics_frame
				var p := j.global_position
				giro = maxf(giro, absf(wrapf(cam.guinada - antes, -PI, PI)))
				antes = cam.guinada
				hace += p.distance_to(ultimo)
				trazos += int(j._trazos != null and j._trazos.visible)
				var ve := cam.lente.unproject_position(j.pecho())
				var se_ve := not cam.lente.is_position_behind(j.pecho()) and get_viewport().get_visible_rect().has_point(ve)
				seguidos = 0 if se_ve else seguidos + 1
				fuera += int(not se_ve)
				mas_fuera = maxi(mas_fuera, seguidos)
				if k > 30:
					salto = maxf(salto, cam.lente.global_position.distance_to(lente) - maxf(p.distance_to(ultimo), Jugador.CORRE / 60.0))
				lente = cam.lente.global_position
				ultimo = p
				pasos += 1
				roza += int(e._despejado(p, 0.6) < 0.345 and j.rapidez > 1.0)
				if p.distance_to(sitio) > 0.5:
					sitio = p
					quieto = 0.0
				quieto += 1.0 / 60.0
				if quieto > peor:
					peor = quieto
					donde = "(%.1f, %.1f) camino de (%.1f, %.1f)" % [p.x, p.z, meta.x, meta.z]
				if m.global_position.distance_to(meta) > 0.3:      # algo del viaje de antes lo tenia agarrado
					m.preso = false
					m.global_position = meta
				if p.distance_to(meta) < A_TIRO and j.piloto._a_la_vista:      # de ahi en adelante ya pelea
					llega = k
					break
			_toca(3, a.centro(), false)
			await _espera(60)
			metros += maxf(largo - A_TIRO, 0.0)
			tarda += (llega if llega >= 0 else 2400) / 60.0
			if llega < 0:
				no_llega.append("%s -> %s, se queda en %s" % [sale.snappedf(0.1), meta.snappedf(0.1), j.global_position.snappedf(0.1)])
			sale = e.sitio_libre(j.global_position, 0.4)
		var fondo := Jugador.CORRE * v
		print("-- carreras x%.1f: %d viajes, %.0f m por el camino mas corto y %.0f andados en %.1f s: %.1f m/s de media (a fondo, %.1f); rozando pared el %.0f %% del tiempo; con trazos, el %.0f %%" % [v, viajes, metros, hace, tarda, metros / tarda, fondo, 100.0 * roza / pasos, 100.0 * trazos / pasos])
		_comprueba("a %.1f m/s cruza el pueblo %d veces y llega siempre %s, a %.1f m/s de media y sin dar rodeos (%.0f m de %.0f)" % [fondo, viajes, no_llega, metros / tarda, hace, metros], no_llega.is_empty() and hace < metros * 1.25)
		_comprueba("   nunca mas de 3 s atascado (%.1f s en %s) y la camara gira %.2f grados por cuadro como mucho" % [peor, donde, rad_to_deg(giro)], peor <= 3.0 and rad_to_deg(giro) < 4.0)
		_comprueba("   la camara no da saltos ni al doblar las esquinas: en un cuadro anda como mucho %.2f m mas que el" % salto, salto < 2.2)      # de 0,7 a 1,5 segun las esquinas que le toquen
		_comprueba("   y no se le sale de la pantalla en vertical: fuera el %.1f %% del tiempo, %.2f s seguidos como mucho" % [100.0 * fuera / pasos, mas_fuera / 60.0], mas_fuera <= 18)
		if v >= 3.0:
			_comprueba("   deja trazos al correr, se apagan al parar y no se cuelga ningun nodo por el camino", trazos > pasos * 0.4 and not j._trazos.visible and j.get_child_count() == hijos)
	_con(1.0)
	await _quita_todos()
	get_window().size = antes_media
	juego._encaja()


## Metros del camino mas corto, con las esquinas recortadas
func _largo(e: Escenario, desde: Vector3, hasta: Vector3) -> float:
	var p := desde
	var l := 0.0
	for i in 200:
		var q := e.camino(p, hasta)
		l += p.distance_to(q)
		p = q
		if q.distance_to(hasta) < 0.1:
			break
	return l


## Para ver por que se atasca: PILOTO=traza DESDE=46,-38.2 HASTA=-56.1,47.4 VELOCIDADES=1
func _traza() -> void:
	if Escenario.actual == null:
		juego.pon_villa()
	await _espera(4)
	var pide := func(que: String) -> Vector3:
		var c := OS.get_environment(que).split(",")
		return Vector3(float(c[0]), 0.0, float(c[1]))
	var m: Marine = juego._marine("sable", pide.call("HASTA"))
	m.pelea = false
	m.vida_maxima = 1000000.0
	m.vida = 1000000.0
	_con(float(OS.get_environment("VELOCIDADES")))
	_en_su_sitio()
	j.global_position = pide.call("DESDE")
	j.reset_physics_interpolation()
	await _espera(2)
	_toca(3, a.centro(), true)
	for k in 60 * int(OS.get_environment("DURA") if OS.get_environment("DURA") != "" else "8"):
		await get_tree().physics_frame
		if k % 12 == 0:
			var p := j.piloto
			print("%4d (%.2f, %.2f) va %.1f quiere %.1f esquina (%.2f, %.2f) hitos %d via %d ve %s solo %s parado %.2f suelta %.2f idea %s usa %s hueco %.2f camino %s" % [k, j.global_position.x, j.global_position.z, j.rapidez, p.mps, p._esquina.x, p._esquina.z, p._hitos.size(), p._via.size(), p._a_la_vista, juego.entrada.solo, p._parado, p._suelta_t, p._idea.id if p._idea else "-", p._usa.id if p._usa else "-", Escenario.actual._despejado(j.global_position, 0.8), Escenario.actual.camino(j.global_position, m.global_position)])
	_toca(3, a.centro(), false)
	await _espera(10)
	await _quita_todos()


## En que se le va el tiempo con cada fruta: cuanto dura cada habilidad y cuanto de eso es despues de haber dado.
## PILOTO=colas FRUTAS=panal,nimbo VELOCIDADES=10 SEGUNDOS=40
func _colas() -> void:
	if Escenario.actual == null:
		juego.pon_villa()
	await _espera(4)
	var segundos := int(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 40
	var frutas := Array(OS.get_environment("FRUTAS").split(",")) if OS.get_environment("FRUTAS") != "" else _frutas()
	for v in OS.get_environment("VELOCIDADES").split(","):
		var suma := 0.0
		for id: String in frutas:
			seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
			while j.repertorio.en_marcha() != null:      # con algo a medias no se puede comer
				await _espera(1)
			await _come(id)
			_pon_a(j, float(v))
			_en_su_sitio()
			j.repertorio.modo = Repertorio.Modo.FRUTA
			var ellos: Array[Marine] = []
			for i in 3:
				ellos.append(juego._marine("", Vector3(3.0 * (i - 1), 0.0, -8.0)))
				ellos[i].humano = j
			await _espera(3)
			_toca(3, a.centro(), true)
			var por := {}
			var usa: Tecnica = null
			var empezo := 0
			var dio := -1
			var quedan := []
			for k in segundos * 60:
				await get_tree().physics_frame
				var ahora := ellos.map(func(m: Marine) -> float: return m.vida - 1000.0 * m.muertes)
				if quedan and range(3).any(func(i: int) -> bool: return ahora[i] < quedan[i] - 0.01):
					dio = k
				quedan = ahora
				var marcha := j.repertorio.en_marcha()
				if marcha != usa:
					var cual: Array = por.get_or_add(usa.id if usa != null else "(nada)", [0, 0.0, 0.0, 0])
					cual[0] += 1
					cual[1] += (k - empezo) / 60.0
					if dio >= empezo:
						cual[2] += (k - dio) / 60.0
						cual[3] += 1
					usa = marcha
					empezo = k
			_toca(3, a.centro(), false)
			var bajas: int = ellos.reduce(func(n: int, m: Marine) -> int: return n + m.muertes, 0)
			suma += bajas * 60.0 / segundos
			var orden := por.keys()
			orden.sort_custom(func(x: String, y: String) -> bool: return por[x][1] > por[y][1])
			print("-- %s x%s: %.1f por minuto; %s" % [id, v, bajas * 60.0 / segundos, "; ".join(orden.map(func(x: String) -> String: return "%s %d x %.2f s (%d dan, y le sobran %.2f)" % [x, por[x][0], por[x][1] / por[x][0], por[x][3], por[x][2] / maxi(1, por[x][3])]))])
			await _espera(10)
			await _quita_todos()
		print("-- x%s, media de %d frutas: %.1f por minuto" % [v, frutas.size(), suma / frutas.size()])
	_con(1.0)


## Lo que se ve: pruebas/corre.sh piloto <carpeta> 780x1688, con PILOTO=fotos
func _fotos() -> void:
	if Escenario.actual == null:
		juego.pon_villa()
	await _come("nimbo")
	j.repertorio.modo = Repertorio.Modo.FRUTA
	_con(1.0)
	_en_su_sitio()
	juego._ayuda.modulate.a = 1.0
	juego.entrada.usado = false
	for i in 3:
		var m: Marine = juego._marine(["sable", "fusil", "sable"][i], Vector3(2.2 * (i - 1), 0.0, -7.5))
		m.humano = j
	await _espera(40)
	await _foto("1_apagado")
	_toca(3, a.centro(), true)
	await _espera(50)
	await _foto("2_encendido")
	var n := 0
	for k in 60 * 25:
		await _espera(1)
		if n < 5 and j.repertorio.en_marcha() != null and j.piloto._t > 0.25 and k > 80 * (n + 1) + 60 * n:
			n += 1
			await _foto("3_pelea_%d" % n)
	_toca(3, a.centro(), false)
	await _espera(20)
	await _quita_todos()
	# corriendo a todo lo que puede, con las cuatro posturas
	_con(10.0, true)
	j.repertorio.modo = Repertorio.Modo.FRUTA
	_en_su_sitio()
	j.global_position = Vector3(1.0, 0.0, 6.0)
	j.reset_physics_interpolation()
	var m: Marine = juego._marine("sable", Vector3(27.0, 0.0, -63.7))
	m.pelea = false
	await _espera(10)
	_toca(3, a.centro(), true)
	for k in 200:
		await _espera(1)
		if k in [14, 30, 60, 100, 150]:
			await _foto("4_corre_%d" % k)
	for k in 400:
		await _espera(1)
		if j.repertorio.postura() in ["espada", "fusil"] and j.repertorio.en_marcha() != null:
			await _foto("5_armas_%s" % j.repertorio.postura())
			break
	_toca(3, a.centro(), false)
	await _espera(10)
	await _quita_todos()
	# de uno a otro, a diez veces
	_con(10.0)
	_en_su_sitio()
	for i in 3:
		juego._marine(["sable", "fusil", "sable"][i], [Vector3(-7.0, 0.0, -9.0), Vector3(6.0, 0.0, 5.0), Vector3(3.0, 0.0, -13.0)][i])
	await _espera(10)
	_toca(3, a.centro(), true)
	n = 0
	var ultima := -99
	for k in 60 * 14:
		await _espera(1)
		if n < 6 and k > ultima + 45 and (j.rapidez > 20.0 if n % 2 == 0 else j.piloto._pulsada):
			n += 1
			ultima = k
			await _foto("6_rayo_%d" % n)
	_toca(3, a.centro(), false)
	await _espera(10)
	await _quita_todos()
