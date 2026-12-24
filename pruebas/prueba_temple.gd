extends "res://pruebas/base_prueba.gd"
## Las tres ramas de Temple en la pelea: que le hace el Mandato a cada uno segun las dos puntuaciones, que parte de los golpes se esquiva, por donde avisa
## el Oido fino, y que nada se queda puesto. SOLO=onda,presencia,esquiva,avisos,limpio mira solo esas partes. Lo de cada talento, en la prueba `efectos`.

const MIOS := [69, 300, 900]
const SUYOS := [7, 60, 300, 900]
const MINUTO := 3600

var j: Jugador
var m: Marine
var _dados := 0
var _tapa := 0.0


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	m = juego._marine("sable", Vector3(0, 0, 4))
	m.pelea = false
	await _espera(30)
	var solo := OS.get_environment("SOLO").split(",", false)
	var partes := {"onda": _onda, "presencia": _presencia, "avisos": _avisos, "limpio": _limpio, "esquiva": _esquiva}
	for cual: String in partes:
		if solo.is_empty() or cual in solo:
			await (partes[cual] as Callable).call()


func _con(que: Dictionary, nivel := 1) -> Talentos:
	var t := Talentos.new()
	t.nivel = nivel
	t.libre = true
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


## Que parte de los golpes evita: quieto, con el quiebro en el ultimo momento, con toda la rama y con todo a la vez. Un minuto contra tres marines y otro
## contra un rival con fruta, todos de su nivel
func _esquiva() -> void:
	var entera := {}
	for id: String in RamaTemple.TALENTOS:
		if Ramas.grupo(id) == "observacion" and id != "estela":
			entera[id] = Ramas.rangos(id)
	var casos := {"quieto": [{"oido": 1}, false], "con el quiebro en el último momento": [{"oido": 1, "quiebro": 1}, true], "con toda Observación, quieto": [entera, false], "con toda Observación y el quiebro": [entera, true]}
	m.global_position = Vector3(0, 0, 300)
	j.golpeado.connect(_le_da)
	var peor := 0.0
	var solo := OS.get_environment("CONTRA").split(",", false)      # CONTRA=forja,nimbo y CASO=3: solo esos, para afinar los numeros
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
			t.nivel = 30
			b.pon_talentos(t)
			b.humano = j
			b.pelea = true
		for caso: String in casos:
			if OS.get_environment("CASO") != "" and casos.keys().find(caso) != int(OS.get_environment("CASO")):
				continue
			_con(casos[caso][0], 30)
			_centra()
			for b in suyos:
				b.vida_maxima = 1e6
				b.vida = 1e6
			_dados = 0
			var v := j.dotes.voluntad
			v.evitados = 0
			var q := j.tecnica("quiebro")
			for k in MINUTO:
				await _espera(1)
				j.vida = j.vida_maxima
				if casos[caso][1] and v._ve != null and q.puede() and v._ve.avisos.any(func(a: Vector3) -> bool: return a.z >= 0.97) and j.puede_actuar():
					j.repertorio.modo = Repertorio.Modo.FISICO
					j.repertorio.lanza(q, j)
			var parte := 100.0 * v.evitados / maxf(1.0, v.evitados + _dados)
			peor = maxf(peor, parte)
			print("-- %s, contra %s: evita %d de %d golpes en un minuto, el %.0f %%" % [caso, contra, v.evitados, v.evitados + _dados, parte])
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


# ---------------------------------------------------------------- y despues, como estaba

## Cortarlas a medias, cambiar de talentos con ellas en marcha o que caiga quien las lanza no deja nada puesto
func _limpio() -> void:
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
	_comprueba("quiebro y Mandato, cortados en cuatro momentos de tres maneras, no dejan nada puesto", _fallos == 0)
	var pinta: float = 0.0
	_con({"pulso": 1, "bronce": 4})
	j.dotes.gana_latidos(5)
	await _espera(30)
	pinta = float(j._pinturas[0].get_shader_parameter("bronce"))
	j.pon_talentos(null)
	await _espera(2)
	_comprueba("la piel se hace de bronce con los latidos (%.2f) y al quitar los talentos vuelve a ser la suya (%s)" % [pinta, j._pinturas[0].get_shader_parameter("bronce")], pinta > 0.7 and float(j._pinturas[0].get_shader_parameter("bronce")) == 0.0)
