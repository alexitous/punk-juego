extends "res://pruebas/base_prueba.gd"
## Las tres ramas de Temple en la pelea: que le hace el Mandato a cada uno segun las dos puntuaciones, que parte de los golpes se esquiva, por donde avisa
## el Oido fino, que todo sirve igual corriendo a 66 m/s, y que nada se queda puesto. SOLO=onda,presencia,esquiva,avisos,corriendo,mandos,auto,limpio mira solo
## esas partes. Lo de cada talento, en la prueba `efectos`.

const MIOS := [69, 300, 900]
const SUYOS := [7, 60, 300, 900]
const MINUTO := 3600

var j: Jugador
var m: Marine
var _dados := 0
var _rapidos := [0.0, 0.0]      ## lo mas que han corrido los dos en la ultima medida


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	m = juego._marine("sable", Vector3(0, 0, 4))
	m.pelea = false
	await _espera(30)
	var solo := OS.get_environment("SOLO").split(",", false)
	var partes := {"onda": _onda, "presencia": _presencia, "avisos": _avisos, "corriendo": _corriendo, "mandos": _mandos, "auto": _auto, "limpio": _limpio, "esquiva": _esquiva}
	for cual: String in partes:
		if solo.is_empty() or cual in solo:
			await (partes[cual] as Callable).call()
	if "fotos" in solo:      # SOLO=fotos pruebas/corre.sh temple <carpeta> 780x1688
		await _fotos()


## correr: puntos de velocidad. 0, 6,6 m/s; 100, 46; 150, 66
func _con(que: Dictionary, nivel := 1, correr := 0.0) -> Talentos:
	var t := Talentos.new()
	t.pon_nivel(nivel)
	t.libre = true
	if correr > 0.0:
		t.cuerpo.puntos[Estadisticas.VELOCIDAD] = correr
	for id: String in que:
		for i in int(que[id]):
			t.aprende(id)
	j.pon_talentos(t)
	return t


func _pon(q: Marine, donde: Vector3, vida := 1000.0) -> void:
	q._limpia()
	q._caido_t = -1.0
	q.vida_maxima = vida
	q.vida = vida
	q.global_position = donde
	q.rumbo = atan2(-donde.x, -donde.z)
	q.reset_physics_interpolation()


## Lejos, pero sobre el suelo: si se cae vuelve, y vuelve peleando
func _aparta_a_m() -> void:
	_pon(m, Vector3(150, 0, 150))
	m.pelea = false


func _centra() -> void:
	j.global_position = Vector3.ZERO
	j.rumbo = 0.0
	j.rotation.y = 0.0
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.rapidez = 0.0
	j._aturdido = 0.0
	j.vida = j.vida_maxima
	for q in j.repertorio.todas():
		q.recarga = 0.0
	j.reset_physics_interpolation()


## Un Mandato con el dedo puesto esos cuadros
func _manda(cuadros: int) -> void:
	j.repertorio.modo = Repertorio.Modo.FISICO
	j.repertorio.lanza(j.tecnica("mandato"), j)
	await _espera(cuadros)
	j.tecnica("mandato").suelta(j)


# ---------------------------------------------------------------- Conquistador

func _onda() -> void:
	print("-- el Mandato con la carga entera, a cuatro metros. Quien lo lanza no ha aprendido nada mas")
	_con({"mandato": 1})
	var peso := {}
	for mia: int in MIOS:
		for suya: int in SUYOS:
			_centra()
			j.puntos_fijos = mia
			_pon(m, Vector3(0, 0, 4))
			m.puntos_fijos = suya
			await _espera(3)
			await _manda(66)
			var aturde := 0.0
			var anda := 1.0
			var pega := 1.0
			for k in 60:
				await _espera(1)
				aturde = maxf(aturde, m._aturdido)
				anda = minf(anda, m.freno())
				pega = minf(pega, m._flojo)
			var cae := not m.en_pie()
			var quita := 1000.0 - m.vida
			peso[[mia, suya]] = 10.0 if cae else aturde
			print("-- de %3d a %3d: %s" % [mia, suya, "se desploma" if cae else "aturdido %.2f s, anda al %d %%, pega al %d %%, pierde %.0f de vida" % [aturde, roundi(100.0 * anda), roundi(100.0 * pega), quita]])
			var veces := float(mia) / suya
			if veces >= 4.0:
				_comprueba("uno de %d tumba a uno de %d sin tocarlo" % [mia, suya], cae)
			elif veces <= 0.5:
				_comprueba("a uno de %d, uno de %d apenas lo mueve" % [suya, mia], not cae and aturde == 0.0 and anda >= 0.85 and quita < 15.0)
			else:
				_comprueba("uno de %d dobla a uno de %d, pero no lo tumba" % [mia, suya], not cae and aturde > 0.4 and anda < 0.9 and pega < 0.95)
			await _espera(20)
	var crece := true
	for mia: int in MIOS:
		for i in SUYOS.size() - 1:
			crece = crece and peso[[mia, SUYOS[i]]] >= peso[[mia, SUYOS[i + 1]]]
	_comprueba("cuanto más fuerte es el otro, menos le hace", crece)
	# un toque corto hace menos y llega menos lejos
	j.puntos_fijos = 100
	m.puntos_fijos = 100
	var r := []
	for cuadros: int in [2, 66]:
		_centra()
		_pon(m, Vector3(0, 0, 3))
		await _espera(3)
		await _manda(cuadros)
		var aturde := 0.0
		for k in 50:
			await _espera(1)
			aturde = maxf(aturde, m._aturdido)
		r.append(aturde)
	_comprueba("a un igual, un toque lo aturde %.2f s y la carga entera, %.2f s" % r, r[0] < r[1])
	# a quien juega nadie lo tumba asi
	_con({"oido": 1}, 5)
	_centra()
	j.puntos_fijos = 60
	m.puntos_fijos = 900
	var t := Talentos.new()
	t.nivel = 5
	t.libre = true
	t.aprende("mandato")
	m.pon_talentos(t)
	_pon(m, Vector3(0, 0, 3))
	await _espera(3)
	m.dotes.voluntad.manda(j, 1.0)
	_comprueba("a quien juega, uno de 900 lo arrodilla y le cuesta un cuarto de la vida, pero no lo tumba (%.0f de %.0f)" % [j.vida, j.vida_maxima], j.vida > j.vida_maxima * 0.6 and j._aturdido > 0.8)
	m.pon_talentos(null)
	# detras de una barrera no llega
	j.puntos_fijos = 300
	_con({"mandato": 1})
	_centra()
	_pon(m, Vector3(0, 0, 4))
	m.puntos_fijos = 7
	await _come("panal")
	var muro := MuroDePaso.new()
	muro.duenno = m
	muro.position = Vector3(0, 0, 2)
	juego.add_child(muro)
	await _espera(3)
	await _manda(66)
	await _espera(60)
	_comprueba("y una barrera lo para", m.en_pie())
	muro.queue_free()
	j.puntos_fijos = 0
	m.puntos_fijos = 0


## Una barrera cualquiera: un plano en z = 2
class MuroDePaso:
	extends Barrera

	func corta(a: Vector3, b: Vector3, _radio: float) -> Dictionary:
		return {"punto": Vector3(a.x, a.y, 2.0), "normal": Vector3.BACK} if (a.z - 2.0) * (b.z - 2.0) < 0.0 else {}


func _presencia() -> void:
	print("-- la Presencia con sus tres rangos, a tres metros, durante dos segundos")
	_con({"presencia": 3})
	for mia: int in MIOS:
		for suya: int in SUYOS:
			_centra()
			j.puntos_fijos = mia
			_pon(m, Vector3(0, 0, 3))
			m.puntos_fijos = suya
			await _espera(120)
			var cae := not m.en_pie()
			print("-- de %3d a %3d: %s" % [mia, suya, "se desploma" if cae else "anda al %d %% y pega al %d %%" % [roundi(100.0 * m.freno()), roundi(100.0 * m._flojo)]])
			_comprueba("uno de %d %s a uno de %d" % [mia, "tumba" if cae else "no tumba", suya], cae == (mia >= suya * 8))
	j.puntos_fijos = 0
	m.puntos_fijos = 0


# ---------------------------------------------------------------- Observacion

## Por donde avisa, y con cuanto tiempo
func _avisos() -> void:
	_con({"oido": 1})
	await _espera(5)
	var ve := j.dotes.voluntad._ve
	_comprueba("quien juega tiene los avisos y un rival no", ve != null)
	for c: Array in [["sable", 90.0, 1.4], ["fusil", -120.0, 9.0], ["sable", 180.0, 1.4]]:
		var g := deg_to_rad(c[1])
		var donde := Vector3(sin(g), 0, cos(g)) * float(c[2])
		m._equipa(c[0])
		_centra()
		_pon(m, donde)
		m.presa = j
		m.camara.guinada = atan2(donde.x, donde.z)
		m.seleccion.elegido = j
		await _espera(20)
		var v := j.vida
		m.repertorio.lanza(m.repertorio.fisico[0], m)
		var avisa := -1
		var da := -1
		var torcido := 0.0
		for k in 200:
			await _espera(1)
			if avisa < 0 and not ve.avisos.is_empty():
				avisa = k
				torcido = rad_to_deg(Vector2(ve.avisos[0].x, ve.avisos[0].y).angle_to(Vector2(donde.x, donde.z)))
				await _foto("aviso_%s" % c[0])
			if j.vida < v - 1.0:
				da = k
				break
		_comprueba("un golpe de %s que viene de %d°: avisa %.2f s antes y se tuerce %.0f°" % [c[0], c[1], (da - avisa) / 60.0, torcido], avisa >= 0 and da > avisa + 5 and absf(torcido) < 25.0)
		m.repertorio.fisico[0].suelta(m)
		await _espera(90)
	m._equipa("sable")


# ---------------------------------------------------------------- a 46 y a 66 m/s

const CORRE_A := {6.6: 0.0, 46.0: 100.0, 66.0: 150.0}      ## m/s -> puntos de velocidad


func _corriendo() -> void:
	_aparta_a_m()
	juego.entrada.set_process(false)      # el teclado pondria el joystick a cero en cada cuadro
	for a: float in CORRE_A:
		# en lo que dura, hacia un lado: con el quiebro y corriendo sin mas
		var r := {}
		for con: bool in [true, false]:
			_con({"oido": 1, "quiebro": 1, "estela": 1}, 1, CORRE_A[a])
			_centra()
			juego.entrada.vector = Vector2(0, -1.7)
			await _espera(150)
			var iba := j.velocity.length()
			var desde := j.global_position
			juego.entrada.vector = Vector2(1.7, 0)
			if con:
				j.repertorio.modo = Repertorio.Modo.FISICO
				j.repertorio.lanza(j.tecnica("quiebro"), j)
			await _espera(roundi(float(RamaTemple.N["quiebro_dura"]) * 60.0))
			var anda := j.global_position.distance_to(desde)
			await _espera(6)
			r[con] = [anda, iba, j.rapidez]
			juego.entrada.vector = Vector2.ZERO
			await _espera(60)
		print("-- a %.0f m/s, en lo que dura el quiebro recorre %.1f m y sale a %.0f m/s; corriendo sin mas, %.1f m" % [r[true][1], r[true][0], r[true][2], r[false][0]])
		_comprueba("a %.0f m/s (va a %.1f) el quiebro se nota y no le quita la carrera" % [a, r[true][1]], absf(r[true][1] - a) < 1.0 and r[true][0] > r[false][0] * 1.2 and r[true][2] > a * 0.9)
		# el impulso de Dejar el hueco, desde parado y durante un segundo
		var anda := []
		for con: bool in [false, true]:
			_centra()
			j.dotes.voluntad._rapido = 3.0 if con else 0.0
			juego.entrada.vector = Vector2(0, -1.7)
			await _espera(60)
			anda.append(j.global_position.length())
			juego.entrada.vector = Vector2.ZERO
			await _espera(60)
			j.dotes.voluntad._rapido = 0.0
		_comprueba("y tras esquivar, en un segundo desde parado recorre %.0f m en vez de %.0f" % [anda[1], anda[0]], anda[1] > anda[0] * 1.3)
	# cuanto antes avisa, segun lo que corran los dos
	for c: Array in [["sable", 6.6], ["sable", 46.0], ["sable", 66.0], ["fusil", 6.6]]:
		var avisa: Array = await _cuanto_avisa(c[0], c[1])
		avisa.sort()
		var tarde := avisa.filter(func(t: float) -> bool: return t < 0.25).size()
		print("-- un rival con %s que se le echa encima a %.0f m/s: %d golpes; avisa %s" % [c[0], _rapidos[1], avisa.size(), "%.2f s antes el que menos y %.2f el del medio" % [avisa[0], avisa[avisa.size() / 2]] if avisa else "-"])
		_comprueba("%s a %.0f m/s: de %d golpes, %d avisan con menos de un cuarto de segundo" % [c[0], c[1], avisa.size(), tarde], avisa.size() >= 3 and tarde == 0 and avisa[avisa.size() / 2] >= 0.35)
	for arma: String in ["sable", "fusil"]:
		for a: float in [46.0, 66.0]:
			var antes: float = await _de_frente(arma, a)
			_comprueba("corriendo a %.0f m/s derecho a uno que esta atacando con %s, avisa %.2f s antes de llegar al golpe" % [_rapidos[0], arma, antes], antes >= 0.3 and _rapidos[0] > a * 0.95)
	juego.entrada.vector = Vector2.ZERO
	juego.entrada.set_process(true)


## Doce veces un rival que viene de lejos a por el, que esta quieto: cuanto llevaba avisando de cada primer golpe
func _cuanto_avisa(arma: String, suya: float) -> Array:
	_con({"oido": 1})
	_aparta_a_m()
	var b: Marine = juego._marine(arma, Vector3(0, 0, 45))
	var t := Talentos.new()
	t.pon_nivel(20)
	t.cuerpo.puntos[Estadisticas.VELOCIDAD] = CORRE_A[suya]
	b.pon_talentos(t)
	b.humano = j
	var r := []
	var dado := [false]
	var apunta := func(cantidad: float, _d: Vector3) -> void: dado[0] = dado[0] or cantidad > 1.0
	j.golpeado.connect(apunta)
	_rapidos = [0.0, 0.0]
	for vez in 12:
		_centra()
		b.pelea = false
		b._limpia()
		b.global_position = Vector3(0, 0, 45 if arma == "sable" else 16).rotated(Vector3.UP, vez * 0.7)
		b.velocity = Vector3.ZERO
		b.rapidez = 0.0
		b.reset_physics_interpolation()
		await _espera(100)      # lo que tuviera a medias o en el aire no cuenta
		b.pelea = true
		dado[0] = false
		var lleva := 0
		for k in 900:
			await _espera(1)
			_rapidos[1] = maxf(_rapidos[1], b.rapidez)
			if dado[0]:
				r.append(lleva / 60.0)
				break
			var ve := j.dotes.voluntad._ve      # la marca que se ve: entre que el rival dispara y la bala vuela puede faltar un cuadro
			lleva = lleva + 1 if Array(ve._fuerza).max() > 0.4 else 0
		b.vida = b.vida_maxima
	j.golpeado.disconnect(apunta)
	b.pelea = false
	await _espera(200)
	juego.bots.erase(b)
	b.queue_free()
	await _espera(5)
	return r


## Corre a fondo derecho a un marine que ataca justo para cogerlo al pasar: segundos entre el primer aviso y el golpe, o tenerlo al lado si no le da
func _de_frente(arma: String, a: float) -> float:
	_con({"oido": 1}, 1, CORRE_A[a])
	_centra()
	m._equipa(arma)
	_pon(m, Vector3(0, 0, -200))
	m.presa = j
	m.seleccion.elegido = j
	m.camara.guinada = 0.0
	m.rumbo = 0.0
	j.rumbo = PI
	juego.camara.guinada = 0.0
	juego.entrada.vector = Vector2(0, -1.7)
	_rapidos = [0.0, 0.0]
	var tarda := 0.33 if arma == "sable" else 1.0      # de que empieza a que pega o dispara
	var avisa := -1
	var v := j.vida
	var lanzado := false
	for k in 600:
		await _espera(1)
		_rapidos[0] = maxf(_rapidos[0], j.rapidez)
		var falta := j.global_position.distance_to(m.global_position)
		if not lanzado and falta < a * tarda + 2.0:
			lanzado = m.repertorio.lanza(m.repertorio.fisico[0], m)
		if avisa < 0 and not j.dotes.voluntad._ve.avisos.is_empty():
			avisa = k
		if j.vida < v - 1.0 or falta < 1.6 or j.global_position.z < -200.0:
			juego.entrada.vector = Vector2.ZERO
			m.repertorio.fisico[0].suelta(m)
			await _espera(90)
			m._equipa("sable")
			return (k - avisa) / 60.0 if avisa >= 0 else 0.0
	juego.entrada.vector = Vector2.ZERO
	return 0.0


## Los mandos de la marina aprenden Temple menos lo que es una habilidad: que lo que va solo les funcione
func _mandos() -> void:
	j.pon_talentos(null)
	var jt := Talentos.new()
	jt.pon_nivel(100)
	j.pon_talentos(jt)
	var tiene := {}
	var sobra := []
	var mandos := 0
	for i in 60:
		var q: Marine = juego._marine("sable" if i % 2 == 0 else "fusil", Vector3(0, 0, 40))
		q.pelea = false
		await _espera(1)
		if q.mando:
			mandos += 1
			for id: String in q.talentos.rangos:
				if Ramas.de(id) == RamaTemple:
					tiene[Ramas.grupo(id)] = tiene.get(Ramas.grupo(id), 0) + int(q.talentos.rangos[id])
					if RamaTemple.TALENTOS[id].get("tecnica", false) or RamaTemple.TALENTOS[id].has("de"):
						sobra.append(id)
		juego.bots.erase(q)
		q.queue_free()
		await _espera(1)
	_comprueba("salen mandos (%d de 60), con Temple en %s y sin nada que no puedan usar %s" % [mandos, tiene, sobra], mandos > 10 and tiene.get("armadura", 0) > 0 and tiene.get("observacion", 0) > 0 and sobra.is_empty())
	# uno con todo lo que va solo
	var q: Marine = juego._marine("sable", Vector3(0, 0, 3))
	q.pelea = false
	q.mando = true
	var t := Talentos.new()
	t.pon_nivel(60)
	t.sigue_plan(Escalafon._plan(RamaTemple, false).filter(func(id: String) -> bool: return id in ["pulso", "nudillos", "bronce", "yunque", "oido", "reflejo", "presencia"]))
	q.pon_talentos(t)
	_con({"pulso": 1})
	_centra()
	j.puntos_fijos = 60
	q.puntos_fijos = 300
	await _espera(40)
	_comprueba("su presencia frena a quien vale menos (anda al %d %%)" % roundi(100.0 * j.freno()), j.freno() < 0.8)
	var r := []
	for i in 2:
		var v := q.vida
		Autoria.pon(j, Autoria.FUEGO, "bala")
		q.recibe(20.0, Vector3.FORWARD, 1.0)
		Autoria.quita()
		r.append(snappedf(v - q.vida, 0.1))
		await _espera(30)
	_comprueba("se aparta solo del primer golpe y del segundo le llega menos de lo que era: %s de 20" % [r], r[0] == 0.0 and r[1] > 0.0 and r[1] < 20.0)
	j.puntos_fijos = 0
	juego.bots.erase(q)
	q.queue_free()
	await _espera(3)


## El boton Auto lanza el quiebro, el Mandato y los punnetazos que llegan lejos, y lo que va solo tambien le vale
func _auto() -> void:
	_con({"pulso": 1, "oido": 1, "reflejo": 4, "quiebro": 1, "presencia": 1, "mandato": 1, "distancia": 3}, 30)
	_centra()
	_aparta_a_m()
	j.puntos_fijos = 200
	var suyos: Array[Marine] = []
	for i in 3:
		var b: Marine = juego._marine("sable", Vector3(3.0 * (i - 1), 0, 7))
		b.humano = j
		b.puntos_fijos = 200      # de su talla: que el Mandato no los tumbe
		b.vida_maxima = 1e6
		b.vida = 1e6
		b.pelea = true
		suyos.append(b)
	if j.piloto == null:
		juego.pon_auto()      # en las pruebas viene apagado
	await _espera(10)
	var donde: Vector2 = juego.auto_boton.centro()
	_toca(3, donde, true)
	await _espera(2)
	var puesto := j.piloto.puesto
	for k in 60 * 60:
		await _espera(1)
		j.vida = j.vida_maxima
	var usa: Dictionary = j.piloto.usadas.duplicate()
	var solo := j.dotes.voluntad.evitados
	_toca(3, donde, false)
	var tarda := 0      # si lo suelta a medio quiebro, acaba el salto: un tercio de segundo
	while tarda < 60 and (tarda < 5 or j.piloto.puesto or j.intocable):
		await _espera(1)
		tarda += 1
	_comprueba("el botón Auto (puesto: %s) usa en un minuto %s y evita %d golpes" % [puesto, usa, solo], puesto and usa.get("quiebro", 0) > 0 and usa.get("mandato", 0) > 0 and usa.get("golpelejos", 0) > 0 and solo > 0)
	_comprueba("   y al soltarlo no se queda nada puesto (%d cuadros)" % tarda, not j.piloto.puesto and not j.intocable)
	j.puntos_fijos = 0
	for b in suyos:
		b.pelea = false
	await _espera(200)
	for b in suyos:
		juego.bots.erase(b)
		b.queue_free()
	await _espera(5)


## Que parte de los golpes evita: quieto, con el quiebro en el ultimo momento, con toda la rama y con todo a la vez. Un minuto contra tres marines y otro
## contra un rival con fruta, todos de su nivel
func _esquiva() -> void:
	var entera := {}
	for id: String in RamaTemple.TALENTOS:
		if Ramas.grupo(id) == "observacion" and id != "estela":
			entera[id] = Ramas.rangos(id)
	var casos := {"quieto": [{"oido": 1}, false, 0.0], "con el quiebro en el último momento": [{"oido": 1, "quiebro": 1}, true, 0.0], "con toda Observación, quieto": [entera, false, 0.0],
		"con toda Observación y el quiebro": [entera, true, 0.0], "con todo eso y la velocidad al máximo": [entera, true, 150.0]}
	_aparta_a_m()
	j.golpeado.connect(_le_da)
	var peor := 0.0
	var solo := OS.get_environment("CONTRA").split(",", false)      # CONTRA=forja,nimbo y CASO=2,3: solo esos, para afinar los numeros
	for contra: String in ["tres marines", "forja", "nimbo"]:
		if not solo.is_empty() and not contra in solo:
			continue
		var suyos: Array[Bot] = []
		if contra == "tres marines":
			for i in 3:
				suyos.append(juego._marine(["sable", "fusil", "sable"][i], Vector3(3.0 * (i - 1), 0, 6)))
		else:
			suyos.append(juego._bot(contra, Vector3(0, 0, 6)))
		for b in suyos:
			var t := Talentos.new()
			t.pon_nivel(30)
			b.pon_talentos(t)
			b.humano = j
			b.pelea = true
		for caso: String in casos:
			if OS.get_environment("CASO") != "" and not str(casos.keys().find(caso)) in OS.get_environment("CASO").split(","):
				continue
			_con(casos[caso][0], 30, casos[caso][2])
			_centra()
			for b in suyos:
				b.vida_maxima = 1e6
				b.vida = 1e6
			_dados = 0
			var v := j.dotes.voluntad
			v.evitados = 0
			var q := j.tecnica("quiebro")
			var k := 0
			while k < MINUTO or k < 4 * MINUTO and v.evitados + _dados < 60:      # con veinte golpes un porcentaje no dice nada
				k += 1
				await _espera(1)
				j.vida = j.vida_maxima
				if casos[caso][1] and v._ve != null and q.puede() and v._ve.avisos.any(func(a: Vector3) -> bool: return a.z >= 0.97) and j.puede_actuar():
					j.repertorio.modo = Repertorio.Modo.FISICO
					j.repertorio.lanza(q, j)
			var parte := 100.0 * v.evitados / maxf(1.0, v.evitados + _dados)
			peor = maxf(peor, parte)
			print("-- %s, contra %s: evita %d de %d golpes, el %.0f %%; le dan %.0f por minuto" % [caso, contra, v.evitados, v.evitados + _dados, parte, 3600.0 * _dados / k])
			if caso == "quieto":
				_comprueba("sin aprender a esquivar no evita ninguno", v.evitados == 0)
			elif caso == "con el quiebro en el último momento":
				_comprueba("el quiebro bien usado evita alguno", v.evitados > 0)
		for b in suyos:      # que acaben lo que tengan a medias antes de irse
			b.pelea = false
		await _espera(300)
		for b in suyos:
			juego.bots.erase(b)
			b.queue_free()
		await _espera(5)
	j.golpeado.disconnect(_le_da)
	_comprueba("nadie se vuelve intocable: como mucho evita el %.0f %%" % peor, peor <= 50.0)
	j.pon_talentos(null)


func _le_da(cantidad: float, _d: Vector3) -> void:
	if cantidad >= j.vida_maxima * float(RamaTemple.N["paso_minimo"]) * 0.7:      # ya con sus defensas puestas
		_dados += 1


# ---------------------------------------------------------------- para mirarlo

func _fotos() -> void:
	juego.entrada.set_process(false)
	var otros: Array[Marine] = [m]
	for donde: Vector3 in [Vector3(-3.2, 0, 3.4), Vector3(3.4, 0, 2.6)]:
		otros.append(juego._marine("sable", donde))
	for q in otros:
		q.pelea = false
	await _espera(10)
	var sitios := [Vector3(0, 0, 4.6), Vector3(-3.0, 0, 3.0), Vector3(3.2, 0, 2.4)]
	var pon := func(que: Dictionary, nivel: int, vida := 400.0) -> void:
		_con(que, nivel)
		_centra()
		juego.camara.guinada = PI + 0.35
		for i in otros.size():
			_pon(otros[i], sitios[i], vida)
	# el cuerpo de bronce, de cara
	pon.call({"pulso": 1, "bronce": 4}, 20)
	juego.camara.guinada = 0.45
	j.dotes.gana_latidos(5)
	await _espera(40)
	await _foto("bronce")
	# el mandato: cargado, la onda, los que caen y el sello
	pon.call({"pulso": 1, "oido": 1, "presencia": 3, "mandato": 1, "distancia": 3, "eco": 1, "sello": 1}, 40, 45.0)
	j.puntos_fijos = 400
	otros[0].puntos_fijos = 380
	otros[1].puntos_fijos = 30
	otros[2].puntos_fijos = 150
	otros[0].vida_maxima = 400.0
	otros[0].vida = 400.0
	j.repertorio.modo = Repertorio.Modo.FISICO
	j.repertorio.lanza(j.tecnica("mandato"), j)
	await _espera(62)
	await _foto("mandato_carga")
	j.tecnica("mandato").suelta(j)
	await _espera(10)
	await _foto("mandato_onda")
	await _espera(26)
	await _foto("mandato_cae")
	await _espera(60)
	await _foto("mandato_sello")
	for n in juego.get_children():
		if n is SelloTemple:
			n.queue_free()
	# el punnetazo que llega sin tocar
	pon.call({"oido": 1, "distancia": 3}, 40, 400.0)
	j.repertorio.modo = Repertorio.Modo.FISICO
	j.repertorio.lanza(j.repertorio.fisico[0], j)
	for k in 30:
		await _espera(1)
		if otros[0].vida < 400.0:
			break
	await _espera(2)
	await _foto("sin_tocar")
	# los avisos, y el corazon de quien no se ve
	pon.call({"oido": 1, "reflejo": 4, "flaco": 2}, 40, 400.0)
	_pon(otros[1], Vector3(1.6, 0, 8.0))
	otros[1].oculto = true      # despues de ponerlo, que eso lo descubre
	await _espera(12)
	_pon(otros[0], Vector3(0.5, 0, 1.5))
	_pon(otros[2], Vector3(1.5, 0, -0.6))
	for q: Marine in [otros[0], otros[2]]:
		q.presa = j
		q.seleccion.elegido = j
		q.repertorio.lanza(q.repertorio.fisico[0], q)
	await _espera(15)
	await _foto("avisos")
	for k in 40:
		await _espera(1)
		if j.dotes.voluntad.evitados > 0:
			break
	await _espera(4)
	await _foto("paso_al_lado")
	otros[1].oculto = false
	j.puntos_fijos = 0
	for q in otros:
		q.puntos_fijos = 0


# ---------------------------------------------------------------- y despues, como estaba

## Cortarlas a medias, cambiar de talentos con ellas en marcha o que caiga quien las lanza no deja nada puesto
func _limpio() -> void:
	var antes := _fallos
	for id: String in ["quiebro", "mandato"]:
		for en: int in [3, 12, 40, 75]:
			for como: String in ["aturde", "olvida", "suelta"]:
				_con({"quiebro": 1, "mandato": 1, "sello": 1, "eco": 1})
				_centra()
				_pon(m, Vector3(0, 0, 3))
				await _espera(2)
				j.repertorio.modo = Repertorio.Modo.FISICO
				j.repertorio.lanza(j.tecnica(id), j)
				await _espera(en)
				if como == "aturde":
					j.aturde(1.0)
				elif como == "olvida":
					j.pon_talentos(null)
				else:
					j.tecnica(id).suelta(j)
				await _espera(150)
				var quedan := juego.get_children().filter(func(n: Node) -> bool: return n is SelloTemple and (n as SelloTemple).que != SelloTemple.QUEDA)
				var mal := []
				if j.repertorio.en_marcha() != null:
					mal.append("sigue en marcha")
				if not quedan.is_empty():
					mal.append("queda un sello")
				if j._postura_meta != 0.0:
					mal.append("se queda en la postura")
				if j.impulso != 1.0 or m.tempo != 1.0:
					mal.append("algo sigue cambiado")
				if not mal.is_empty():
					_comprueba("%s cortado a los %d cuadros (%s): %s" % [id, en, como, mal], false)
				for n in juego.get_children():
					if n is SelloTemple:
						n.queue_free()
	_comprueba("quiebro y Mandato, cortados en cuatro momentos de tres maneras, no dejan nada puesto", _fallos == antes)
	var pinta: float = 0.0
	_con({"pulso": 1, "bronce": 4})
	j.dotes.gana_latidos(5)
	await _espera(30)
	pinta = float(j._pinturas[0].get_shader_parameter("bronce"))
	j.pon_talentos(null)
	await _espera(2)
	_comprueba("la piel se hace de bronce con los latidos (%.2f) y al quitar los talentos vuelve a ser la suya (%s)" % [pinta, j._pinturas[0].get_shader_parameter("bronce")], pinta > 0.7 and float(j._pinturas[0].get_shader_parameter("bronce")) == 0.0)
