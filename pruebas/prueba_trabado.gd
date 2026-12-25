extends "res://pruebas/base_prueba.gd"
## Pelea libre larga vigilando que nadie se quede trabado: una habilidad que no acaba nunca, preso, aturdido, invisible, intocable o con el tiempo parado
## mas de lo que toca, sin poder andar, o una fruta que se pide y no llega. El jugador usa los botones de verdad y cambia de fruta a menudo, a veces antes
## de que acabe de prepararse la anterior. Los bots tambien se vigilan.
##   MINUTOS=<simulados, 6>  SEMILLA=<n>  PLANO=1: sin la villa, y entonces tambien se mira que pueda andar

## segundos seguidos que puede durar cada cosa
const TOPES := {
	"habilidad en marcha sin dedo": 4.0,
	"habilidad en marcha": 14.0,
	"preso": 10.0,
	"aturdido": 8.0,
	"intocable sin habilidad": 1.5,
	"invisible sin habilidad": 1.5,
	"apuntando sin habilidad": 1.5,
	"en el aire sin habilidad": 5.0,
	"oculto": 14.0,
	"fuera de tempo": 10.0,
	"sin fisica": 6.0,
	"fuera del mapa": 1.0,
	"no anda": 7.0,
	"la fruta no llega": 20.0,
	"camara apartada": 12.0,
}

var _hace := {}
var _casos := {}
var _lances := 0
var _cambios := 0


func _vigila(quien: String, que: String, pasa: bool, dt: float, detalle: Callable) -> void:
	var k := quien + "|" + que
	if not pasa:
		_hace.erase(k)
		return
	_hace[k] = float(_hace.get(k, 0.0)) + dt
	if _hace[k] > TOPES[que] and not _casos.has(k):
		_casos[k] = true
		print("TRABADO %s: %s mas de %.1f s | %s" % [quien, que, TOPES[que], detalle.call()])


## El dios despierto de Idolo flota nueve segundos sin tener ninguna habilidad en marcha
func _flota(u: Jugador) -> bool:
	return u.get_children().any(func(n: Node) -> bool: return n is IdoloDespierto)      # cuelga del personaje


## Bajo un techo se agacha y al salir se levanta, tanto si le quitan antes el techo como si le quitan antes el encierro
func _bajo_techo(j: Jugador) -> void:
	for antes: String in ["techo", "encierro", "solo el techo"]:
		j.preso = true
		j.techo = 1.0
		await _espera(20)
		var agachado := j._aire_meta > 0.5
		match antes:
			"techo":
				j.techo = INF
				j.preso = false
			"encierro":
				j.preso = false
				j.techo = INF
			_:
				j.techo = INF
		await _espera(3)
		_comprueba("bajo un techo se agacha, y se levanta al quitar antes: %s" % antes, agachado and j._aire_meta < 0.5)
		j.preso = false
		await _espera(30)


## La bombarda deja la camara apartada hasta que cae el obus. Si entretanto cambia de fruta, vuelve igual
func _bombarda(j: Jugador, b: Botonera) -> void:
	for cambia: bool in [false, true]:
		await _come("forja")
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		var i := j.repertorio.fruta.find_custom(func(t: Tecnica) -> bool: return t.id == "bombarda")
		b._pulsa(i)
		await _espera(10)
		b._suelta(i)
		var n := 0
		while j.repertorio.en_marcha() != null and n < 600:
			await _espera(1)
			n += 1
		var apartada: bool = juego.camara.lado > 0.1
		if cambia:
			j.come("panal")
		await _espera(90)
		_comprueba("tras la bombarda la camara vuelve a su sitio, %s (lado %.2f)" % ["aunque cambie de fruta" if cambia else "sin cambiar de fruta", juego.camara.lado], apartada and absf(juego.camara.lado) < 0.01)


func _como(j: Jugador) -> String:
	var m := j.repertorio.en_marcha()
	return "fruta %s en marcha %s preso %s aturdido %.2f tempo %.2f freno %.2f intocable %s oculto %s visible %s apunta %s aire %.2f fisica %s vida %.0f sitio %s rapidez %.2f usadas %s" % [j.repertorio.id_fruta, m.id if m else "nada", j.preso, j._aturdido, j.tempo, j.freno(), j.intocable, j.oculto, j._modelo.visible, j.apunta, j._aire_meta, j.is_physics_processing(), j.vida, j.global_position, j.rapidez, _ultimas]


var _ultimas := []


func _corre() -> void:
	_con_marines()
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	var plano := OS.get_environment("PLANO") == "1"
	if not plano:
		juego.pon_villa()
	seed(int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5)
	await _bajo_techo(j)
	await _bombarda(j, b)
	b.prepara = juego._se_puede_comer       # como en la partida: si no esta preparada, la prepara y la da cuando puede
	juego._empezado = true
	juego._salen_los_bots()
	while juego.bots.size() < 3:
		await _espera(1)
	juego._bot("", j.global_position + Vector3(3.0, 0.0, -6.0))      # uno con fruta, aunque no salga en la partida: es quien encierra, aturde y levanta
	for q: Bot in juego.bots:
		q.pelea = true
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	var minutos := float(OS.get_environment("MINUTOS")) if OS.get_environment("MINUTOS") != "" else 6.0
	var dedo := -1
	var falta := 0
	var anda := 0
	var pedida := ""
	var sitio := j.global_position
	var mira := 0.0
	var parado := false
	var lado := 0.0
	for k in int(minutos * 3600.0):
		await get_tree().physics_frame
		var dt := 1.0 / 60.0
		falta -= 1
		if falta <= 0:
			if dedo >= 0:
				b._suelta(dedo)
				dedo = -1
				falta = randi_range(4, 45)
				if randf() < 0.16:
					pedida = Frutas.TODAS.pick_random()
					_cambios += 1
					b._come(pedida)
					if randf() < 0.3:       # se arrepiente en el momento
						await _espera(randi_range(0, 9))
						pedida = Frutas.TODAS.pick_random()
						b._come(pedida)
			else:
				var cerca: Bot = juego.bots.reduce(func(x: Bot, y: Bot) -> Bot: return x if x.global_position.distance_to(j.global_position) < y.global_position.distance_to(j.global_position) else y)
				var d := cerca.global_position - j.global_position
				if randf() < 0.8:
					juego.camara.guinada = atan2(-d.x, -d.z)
				dedo = randi_range(0, 4)
				b._pulsa(dedo)
				_lances += 1
				_ultimas = (_ultimas + [j.repertorio.id_fruta + "/" + j.repertorio.actuales()[dedo].id]).slice(-4)
				falta = [randi_range(2, 12), randi_range(12, 90), randi_range(60, 200)].pick_random()
		anda -= 1
		if anda <= 0:
			anda = randi_range(20, 160)
			juego.entrada._dedo = 7 if randf() < 0.75 else -1
			juego.entrada.vector = Vector2.from_angle(randf() * TAU) if juego.entrada._dedo == 7 else Vector2.ZERO
		# --- el jugador
		var marcha := j.repertorio.en_marcha()
		_vigila("jugador", "habilidad en marcha sin dedo", marcha != null and dedo < 0, dt, _como.bind(j))
		if pedida != "" and j.repertorio.id_fruta == (juego._quiere if juego._en_camino != "" else pedida):
			pedida = ""
		_vigila("jugador", "la fruta no llega", juego._en_camino != "", dt, func() -> String: return "en camino %s, quiere %s, %s" % [juego._en_camino, juego._quiere, _como(j)])
		mira += dt
		if mira >= 1.0:
			mira = 0.0
			parado = j.global_position.distance_to(sitio) < 0.12
			sitio = j.global_position
		if plano:
			_vigila("jugador", "no anda", parado and juego.entrada._dedo == 7 and marcha == null and not j.preso and j._aturdido <= 0.0 and j.freno() > 0.8, dt, _como.bind(j))
		# las habilidades la apartan a un lado y la devuelven: quieta en el mismo sitio mucho rato es que nadie se acuerda de ella. Con alguna en marcha no se cuenta: Idolo
		# encadena el dios despierto y otras tres, y la tiene apartada quince segundos con razon
		_vigila("jugador", "camara apartada", absf(juego.camara.lado) > 0.01 and juego.camara.lado == lado and j.repertorio.en_marcha() == null and not _flota(j), dt, func() -> String: return "lado %.2f aleja %.2f, %s" % [juego.camara.lado, juego.camara.aleja, _como(j)])
		lado = juego.camara.lado
		# --- todos
		for u: Jugador in [j] + juego.bots:
			var n := "jugador" if u == j else "bot %d" % juego.bots.find(u)
			if not u.en_pie():
				for q: String in TOPES:
					_hace.erase(n + "|" + q)
				continue
			var m := u.repertorio.en_marcha()
			var d := _como.bind(u)
			var suyo := dt * u.tempo      # con su tiempo parado no puede soltar nada
			_vigila(n, "habilidad en marcha", m != null, dt, d)
			_vigila(n, "preso", u.preso, dt, d)
			_vigila(n, "aturdido", u._aturdido > 0.0, suyo, d)
			_vigila(n, "intocable sin habilidad", u.intocable and m == null, suyo, d)
			_vigila(n, "invisible sin habilidad", not u._modelo.visible and m == null, suyo, d)
			_vigila(n, "apuntando sin habilidad", not is_nan(u.apunta) and m == null and not u is Marine, suyo, d)      # el del fusil no le quita ojo a su presa
			_vigila(n, "en el aire sin habilidad", u._aire_meta > 0.5 and m == null and not _flota(u), suyo, d)
			_vigila(n, "oculto", u.oculto, dt, d)
			_vigila(n, "fuera de tempo", absf(u.tempo - 1.0) > 0.01, dt, d)
			_vigila(n, "sin fisica", not u.is_physics_processing(), dt, d)
			_vigila(n, "fuera del mapa", not u.global_position.is_finite() or u.global_position.y < -3.0 or u.global_position.length() > 250.0, dt, d)
	if dedo >= 0:
		b._suelta(dedo)
	_comprueba("%.0f min de pelea, %d botones y %d cambios de fruta: nadie se queda trabado (%d casos)" % [minutos, _lances, _cambios, _casos.size()], _casos.is_empty())
	# y al acabar, quieto un rato, todo vuelve a su sitio
	juego.entrada._dedo = -1
	juego.entrada.vector = Vector2.ZERO
	for q: Bot in juego.bots:
		q.pelea = false
	await _espera(900)
	_comprueba("al dejar de pelear queda libre (%s)" % _como(j), j.repertorio.en_marcha() == null and not j.preso and not j.intocable and j._modelo.visible and is_nan(j.apunta) and j.is_physics_processing() and absf(j.tempo - 1.0) < 0.01)
	_comprueba("y la camara tambien (aleja %.2f, lado %.2f)" % [juego.camara.aleja, juego.camara.lado], absf(juego.camara.aleja) < 0.01 and absf(juego.camara.lado) < 0.01)
