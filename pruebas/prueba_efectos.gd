extends "res://pruebas/base_prueba.gd"
## Lo que hace cada talento, uno a uno: se mide lo mismo en la pelea sin el y con el. Si se annade un talento y no se mide aqui, falla. Los que dan una
## habilidad nueva solo se miran por encima: lo que hiere cada una esta en la prueba `armas`. SOLO=fuego,fruta mira solo esas ramas.

const VIDA := 5000.0
const LADO := Vector3(1.6, 0, 0)

var j: Jugador
var m: Marine            ## el que recibe, quieto
var n: Marine            ## otro cerca
var _hechos := {}
var _golpes := 0         ## veces que le han dado a m


func _corre() -> void:
	j = juego.jugador
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	j.regenera = 0.0
	m = juego._marine("sable", Vector3(0, 0, 3))
	n = juego._marine("sable", Vector3(30, 0, 0))
	for q in [m, n]:
		q.pelea = false
	m.golpeado.connect(func(_c: float, _d: Vector3) -> void: _golpes += 1)
	await _espera(30)
	await _come("forja")
	var solo := OS.get_environment("SOLO").split(",", false)
	var partes := {"temple": _temple, "fuego": _fuego, "espadas": _espadas, "fruta": _fruta}
	for rama: String in partes:
		if solo.is_empty() or rama in solo:
			await (partes[rama] as Callable).call()
			var faltan: Array = Ramas.rama(StringName(rama)).TALENTOS.keys().filter(func(id: String) -> bool: return not _hechos.has(id))
			_comprueba("%s: medidos todos sus talentos %s" % [rama, faltan], faltan.is_empty())


# ---------------------------------------------------------------- piezas

func _con(que: Dictionary) -> void:
	var t := Talentos.new()
	t.libre = true
	for id: String in que:
		for i in int(que[id]):
			t.aprende(id)
	j.pon_talentos(t)


## Los dos en su sitio y como nuevos
func _limpio() -> void:
	j.global_position = Vector3.ZERO
	j.rumbo = 0.0
	j.rotation.y = 0.0
	juego.camara.guinada = PI
	j.vida = j.vida_maxima
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j._aturdido = 0.0
	j.rapidez = 0.0
	if j.dotes != null:
		j.dotes.limpia()
	for q in j.repertorio.todas():
		q.recarga = 0.0
	_pon(m, Vector3(0, 0, 1.3))
	_pon(n, Vector3(30, 0, 0))
	j.reset_physics_interpolation()
	_golpes = 0


func _pon(q: Marine, donde: Vector3) -> void:
	q._limpia()
	q._caido_t = -1.0
	q.vida_maxima = VIDA
	q.vida = VIDA
	q.global_position = donde
	q.rumbo = PI
	q.reset_physics_interpolation()


## Lo mismo sin el talento y con el entero. bien(antes, despues)
func _mide(id: String, que: String, base: Dictionary, mide: Callable, bien: Callable) -> void:
	var r := []
	for con in 2:
		var t := base.duplicate()
		if con == 1:
			t[id] = Ramas.rangos(id)
		_con(t)
		_limpio()
		await _espera(2)
		r.append(await mide.call())
	_hechos[id] = true
	_comprueba("%s: %s, de %s a %s" % [Ramas.ficha(id)["nombre"], que, PantallaTalentos._n(r[0], 2), PantallaTalentos._n(r[1], 2)], bien.call(r[0], r[1]))


## Que el numero crezca justo esa parte
func _sube(parte: float) -> Callable:
	return func(a: float, b: float) -> bool: return a > 0.0 and absf(b / a - 1.0 - parte) < 0.02


func _baja(parte: float) -> Callable:
	return _sube(-parte)


var _mas := func(a: float, b: float) -> bool: return b > a + 0.001
var _menos := func(a: float, b: float) -> bool: return b < a - 0.001


## Lo que da entero en esa clave
func _da(id: String, clave: String) -> float:
	return float(Ramas.ficha(id)["da"][clave]) * Ramas.rangos(id)


func _pega(rama: StringName, id: String, cantidad := 10.0) -> float:
	var v := m.vida
	Autoria.pon(j, rama, id)
	m.recibe(cantidad, Vector3.BACK, 0.0)
	Autoria.quita()
	return v - m.vida


## Lo que le llega de un golpe de un marine
func _encaja(cantidad := 20.0) -> float:
	var v := j.vida
	Autoria.pon(m, Autoria.ESPADAS, "sable")
	j.recibe(cantidad, Vector3.FORWARD, 0.0)
	Autoria.quita()
	return v - j.vida


func _nueva(id: String, tecnica_ := "") -> void:
	var suya := tecnica_ if tecnica_ != "" else id
	await _mide(id, "habilidad nueva «%s»" % suya, {}, func() -> float: return float(j.tecnica(suya) != null), _mas)


func _postura(id: String) -> void:
	for i in j.repertorio.modos():
		j.repertorio.modo = i
		if j.repertorio.postura() == id:
			break
	await _espera(12)


# ---------------------------------------------------------------- temple

func _punos(cuantos: int) -> void:
	await _postura("fisico")
	for i in cuantos:
		j.repertorio.lanza(j.repertorio.fisico[0], j)
		await _espera(20)
	await _espera(50)


func _temple() -> void:
	await _armadura()
	await _observacion()
	await _conquistador()


func _armadura() -> void:
	var pulso := {"pulso": 1}
	var llenos := func() -> float:
		j.dotes.latidos = j.dotes.tope
		return _pega(Autoria.CUERPO, "golpe")
	await _mide("pulso", "un puñetazo de 10 con todos los latidos", {"oido": 1}, llenos, _sube(5.0 * _da("pulso", "latido_dano")))
	await _mide("nudillos", "un puñetazo de 10", pulso, func() -> float: return _pega(Autoria.CUERPO, "golpe"), _sube(_da("nudillos", "dano_cuerpo")))
	await _mide("bronce", "lo que llega de un golpe de 20", pulso, _encaja, _baja(_da("bronce", "menos_dano")))
	_comprueba("   y sus puños chocan con más fuerza: %d" % j.temple, j.temple == 8)
	await _mide("caliente", "lo que suman todos los latidos a 10", pulso, func() -> float: return llenos.call() - 10.0, _sube(1.0))
	await _mide("fria", "lo que llega de un golpe de 20 con todos los latidos", pulso, func() -> float:
		j.dotes.latidos = j.dotes.tope
		return _encaja(), _baja(RamaTemple.N["fria_para"]))
	await _nueva("gancho")
	await _nueva("plantar")
	await _nueva("pisoton")
	await _mide("yunque", "lo que pierde quien le pega 20 de cerca", pulso, func() -> float:
		_encaja()
		await _espera(3)
		return VIDA - m.vida, func(a: float, b: float) -> bool: return a == 0.0 and absf(b - 20.0 * _da("yunque", "yunque")) < 0.1)
	await _mide("prestado", "un tajo de 10 con todos los latidos", pulso, func() -> float:
		j.dotes.latidos = j.dotes.tope
		return _pega(Autoria.ESPADAS, "sable"), _sube(5.0 * _da("pulso", "latido_dano") * _da("prestado", "contagio")))
	await _mide("cincel", "un golpe de 10 a quien solo le llega la mitad", pulso, func() -> float:
		m.encaja = 0.5
		return _pega(Autoria.FUEGO, "bala"), _sube(_da("cincel", "atraviesa")))
	await _mide("nimuerto", "vida tras un golpe que lo tumbaba", pulso, func() -> float:
		j.vida = 5.0
		_encaja(500.0)
		return j.vida, func(a: float, b: float) -> bool: return a <= 1.0 and absf(b - 5.0 - float(RamaTemple.N["nimuerto_vida"]) * j.vida_maxima) < 1.0)
	var v := _encaja(20.0)
	j.aturde(1.0)
	_comprueba("   y mientras es de bronce le llega la mitad (%.1f de 20) y nada lo aturde" % v, j.dotes.de_bronce() and absf(v - 10.0) < 0.1 and j._aturdido == 0.0)


## Un golpe de 20 del que se aparta solo
func _se_aparta() -> float:
	j.dotes.voluntad.espera = 0.0
	j.dotes.voluntad.aparta = 0.0
	return _encaja()


func _observacion() -> void:
	var paso := {"reflejo": 1}
	await _mide("oido", "corazones que oye de un enemigo escondido", {"pulso": 1}, func() -> float:
		m.oculto = true
		await _espera(25)
		var ve := j.dotes.voluntad._ve
		var hay := ve._tapados.size() if ve != null else 0
		m.oculto = false
		return hay, func(a: float, b: float) -> bool: return a == 0.0 and b == 1.0)
	await _mide("reflejo", "lo que llega del primer golpe de 20", {"oido": 1}, _encaja, func(a: float, b: float) -> bool: return a == 20.0 and b == 0.0)
	await _espera(40)
	_comprueba("   y el siguiente le da: %.0f" % _encaja(), j.vida < j.vida_maxima)
	await _mide("ligero", "lo que corre", {"oido": 1}, func() -> float: return j.velocidad, _sube(_da("ligero", "ligero")))
	await _mide("flaco", "un golpe de 10 a quien acaba de esquivar", paso, func() -> float:
		_se_aparta()
		return _pega(Autoria.FUEGO, "bala"), _sube(_da("flaco", "flaco")))
	await _mide("sabido", "el quinto golpe de 10 con la misma habilidad", {"oido": 1}, func() -> float:
		for i in 4:
			_encaja(10.0)
		return _encaja(10.0), _baja(_da("sabido", "sabido") * float(RamaTemple.N["sabido_veces"])))
	await _nueva("quiebro")
	await _mide("nuca", "segundos aturdido", {"oido": 1}, func() -> float:
		j.aturde(1.0)
		return j._aturdido, _baja(RamaTemple.N["nuca_aturde"]))
	var v := j.vida
	Autoria.pon(m, Autoria.ESPADAS, "sable")
	j.recibe(20.0, Vector3.BACK, 0.0)
	Autoria.quita()
	_comprueba("   y por la espalda le llegan %.1f de 20" % (v - j.vida), absf(v - j.vida - 20.0 * (1.0 - _da("nuca", "espalda"))) < 0.1)
	await _mide("contra", "lo que pierde quien falla de cerca", paso, func() -> float:
		_se_aparta()
		await _espera(3)
		return VIDA - m.vida, func(a: float, b: float) -> bool: return a == 0.0 and b >= float(RamaTemple.N["contra_dano"]))
	await _mide("estela", "lo que corre tras esquivar", paso, func() -> float:
		_se_aparta()
		await _espera(2)
		return j.impulso, _sube(RamaTemple.N["estela_corre"]))
	await _mide("contrapie", "un golpe de 10 a quien está atacando", {"oido": 1}, func() -> float:
		m.repertorio.lanza(m.repertorio.fisico[0], m)
		return _pega(Autoria.FUEGO, "bala"), _sube(_da("contrapie", "contrapie")))
	await _mide("calma", "segundos entre dos pasos al lado", paso, func() -> float: return j.dotes.voluntad.cada(), _baja(_da("calma", "calma")))
	await _mide("instante", "a qué velocidad va el tiempo del rival tras esquivar tres golpes", paso, func() -> float:
		for i in 3:
			_se_aparta()
		await _espera(3)
		return m.tempo, func(a: float, b: float) -> bool: return a == 1.0 and is_equal_approx(b, RamaTemple.N["instante_tiempo"]))
	await _espera(150)
	_comprueba("   y después vuelve a ser el de siempre", m.tempo == 1.0)


## Un Mandato cargado de verdad: el dedo puesto esos cuadros
func _lanza_mandato(cuadros := 75) -> void:
	await _postura("fisico")
	j.repertorio.lanza(j.tecnica("mandato"), j)
	await _espera(cuadros)
	j.tecnica("mandato").suelta(j)


func _conquistador() -> void:
	var manda := {"mandato": 1}
	j.puntos_fijos = 100
	for q in [m, n]:
		q.puntos_fijos = 100
	await _mide("presencia", "lo que anda un rival igual que él a tres metros", {"oido": 1}, func() -> float:
		_pon(m, Vector3(0, 0, 3))
		await _espera(30)
		return m.freno(), _menos)
	await _nueva("mandato")
	await _mide("distancia", "lo que pierde uno a cuatro metros con cuatro puñetazos", {"oido": 1}, func() -> float:
		_pon(m, Vector3(0, 0, 4.4))
		await _punos(4)
		return VIDA - m.vida, func(a: float, b: float) -> bool: return a == 0.0 and b > 5.0)
	var aturde := func() -> float:
		j.dotes.voluntad.manda(m, 1.0)
		return m._aturdido
	await _mide("rodillas", "segundos que el Mandato aturde a un igual", manda, aturde, _mas)
	await _mide("eco", "lo que pierde uno a diez metros con un Mandato entero", manda, func() -> float:
		_pon(n, Vector3(0, 0, 10))
		await _lanza_mandato()
		await _espera(90)
		return VIDA - n.vida, func(a: float, b: float) -> bool: return a == 0.0 and b > 5.0)
	await _mide("seco", "cuadros que tarda en cargarse entero", manda, func() -> float:
		await _postura("fisico")
		var q := j.tecnica("mandato") as TecnicaMandato
		j.repertorio.lanza(q, j)
		var k := 0
		while q.carga(j) < 1.0 and k < 200:
			await _espera(1)
			k += 1
		q.suelta(j)
		await _espera(60)
		return k, _menos)
	await _mide("herido", "segundos que aturde a un igual con un tercio de la vida", manda, func() -> float:
		m.vida = VIDA * 0.33
		return aturde.call(), _mas)
	await _mide("aire", "un golpe de 10 a quien está bajo su voluntad", manda, func() -> float:
		j.dotes.voluntad.dobla(m, 0.5, 2.0)
		return _pega(Autoria.FUEGO, "bala"), _sube(_da("aire", "aire")))
	await _mide("tributo", "vida que recupera al doblar a un igual", manda, func() -> float:
		j.vida = 10.0
		j.dotes.voluntad.manda(m, 1.0)
		return j.vida - 10.0, func(a: float, b: float) -> bool: return a == 0.0 and absf(b - _da("tributo", "tributo") * j.vida_maxima) < 0.1)
	await _mide("sello", "lo que un rival sigue frenado seis segundos después de un Mandato entero", manda, func() -> float:
		_pon(m, Vector3(0, 0, 3))
		await _lanza_mandato()
		for k in 6:
			await _espera(60)
			m.global_position = Vector3(0, 0, 3)
		return 1.0 - m.freno(), func(a: float, b: float) -> bool: return a == 0.0 and b > 0.1)
	j.puntos_fijos = 0
	for q in [m, n]:
		q.puntos_fijos = 0


# ---------------------------------------------------------------- armas de fuego

## Un tiro de verdad a esos metros: [cuadros hasta que da, lo que quita, lo que pierde el otro, veces que da, lo que aturde]
func _tira(lejos: float, al_lado := Vector3.INF) -> Array:
	await _postura("fusil")
	_pon(m, Vector3(0, 0, lejos))
	if al_lado != Vector3.INF:
		_pon(n, Vector3(0, 0, lejos) + al_lado)
	await _espera(3)
	_golpes = 0
	j.repertorio.lanza(j.tecnica("fusil"), j)
	var en := 0.0
	var aturde := 0.0
	for k in 130:
		await _espera(1)
		if _golpes > 0 and en == 0.0:
			en = k
		aturde = maxf(aturde, m._aturdido)
	return [en, VIDA - m.vida, VIDA - n.vida, _golpes, aturde]


func _uno(i: int, lejos := 6.0, al_lado := Vector3.INF) -> Callable:
	return func() -> float: return (await _tira(lejos, al_lado))[i]


func _fuego() -> void:
	var fusil := {"fusil": 1}
	await _nueva("fusil")
	await _nueva("culatazo")
	await _nueva("perdigones")
	await _nueva("petardo")
	await _nueva("plomo")
	await _mide("punteria", "un disparo", fusil, _uno(1), _sube(_da("punteria", "dano_fuego") / (1.0 + _da("fusil", "dano_fuego"))))
	await _mide("cerrojo", "cuadros desde que toca hasta que da", fusil, _uno(0), _menos)
	await _mide("perfora", "lo que pierde uno que está detrás", fusil, _uno(2, 6.0, Vector3(0, 0, 2.0)), _mas)
	await _mide("rebota", "lo que pierde uno que está a tres metros", fusil, _uno(2, 6.0, Vector3(3.0, 0, 0)), _mas)
	await _mide("recamara", "tiros dobles de cada seis", fusil, func() -> float:
		var dobles := 0
		for i in 6:
			dobles += int(j.dotes.carga_tiro()[0] > 1.5)
		return dobles, func(a: float, b: float) -> bool: return a == 0.0 and b == 2.0)
	await _mide("quieto", "un golpe de fusil de 10 llevando un segundo quieto", fusil, func() -> float:
		await _espera(60)
		return _pega(Autoria.FUEGO, "bala"), _sube(_da("quieto", "quieto")))
	await _mide("enmarcha", "parte de su velocidad a la que anda apuntando", fusil, func() -> float:
		await _postura("fusil")
		_pon(m, Vector3(0, 0, 6))
		j.repertorio.lanza(j.tecnica("fusil"), j)
		await _espera(10)
		_encaja(20.0)
		var sigue := j.tecnica("fusil").activa      # sin el, un golpe de verdad le hace perder el tiro
		var anda := j.tecnica("fusil").paso()
		await _espera(130)
		return anda if sigue else 0.0, func(a: float, b: float) -> bool: return a == 0.0 and is_equal_approx(b, RamaFuego.N["enmarcha_paso"]))
	await _mide("diana", "lo que llega de un golpe de 20 en movimiento", fusil, func() -> float:
		j.rapidez = 3.0
		return _encaja(), _baja(_da("diana", "diana")))
	await _mide("salva", "balas que dan de un tiro", fusil, _uno(3), func(a: float, b: float) -> bool: return a == 1.0 and b == float(RamaFuego.N["salva_tiros"]))
	await _mide("canon", "segundos que aturde la bala", fusil, _uno(4), _mas)
	await _mide("metralla", "lo que pierde uno a metro y medio", fusil, _uno(2, 6.0, LADO), _mas)
	await _mide("alvuelo", "segundos que le quedan al fusil tras un culatazo", {"fusil": 1, "culatazo": 1}, func() -> float:
		await _postura("fusil")
		j.tecnica("fusil").recarga = 9.0
		j.repertorio.lanza(j.tecnica("culatazo"), j)
		await _espera(40)
		return j.tecnica("fusil").recarga, func(a: float, b: float) -> bool: return a > 7.0 and b == 0.0)
	await _mide("presa", "el quinto tiro seguido de 10 al mismo", fusil, func() -> float:
		for i in 4:
			_pega(Autoria.FUEGO, "bala")
		return _pega(Autoria.FUEGO, "bala"), _sube(_da("presa", "presa") * float(RamaFuego.N["presa_tope"])))
	await _mide("connombre", "veces el daño de la bala con nombre", fusil, func() -> float: return j.dotes.carga_tiro()[0], _sube(RamaFuego.N["connombre_dano"]))


# ---------------------------------------------------------------- espadas

## Tres tajos de verdad, con el toque a compas o antes de tiempo: [lo que quitan, cuadros que duran, lo que aturde]
func _cadena(a_compas: bool, cuantos := 3) -> Array:
	await _postura("espada")
	var s := j.tecnica("sable") as TecnicaSable
	var dura := 0.0
	var aturde := 0.0
	var tocados := 1
	j.repertorio.lanza(s, j)
	for k in 240:
		await _espera(1)
		aturde = maxf(aturde, m._aturdido)
		m.empuje = Vector3.ZERO
		if tocados < cuantos and s.activa and s.va_por() == tocados - 1:
			var falta: float = (float(s.tajos[s._paso]["golpe"]) - s._s) / float(s.tajos[s._paso]["ritmo"])
			if (falta <= 0.0) if a_compas else true:
				tocados += 1
				j.repertorio.lanza(s, j)
		if not s.activa:
			dura = k
			break
	return [VIDA - m.vida, dura, aturde]


func _corta(i: int, a_compas := false, cuantos := 3) -> Callable:
	return func() -> float: return (await _cadena(a_compas, cuantos))[i]


func _espadas() -> void:
	var sable := {"sable": 1}
	await _nueva("sable")
	await _nueva("embestida", "carga")
	await _nueva("quite")
	await _nueva("remolino")
	await _nueva("tajofinal")
	await _mide("afilar", "tres tajos", sable, _corta(0), _sube(_da("afilar", "dano_espadas") / (1.0 + _da("sable", "dano_espadas"))))
	await _mide("muneca", "cuadros que duran tres tajos", sable, _corta(1), _menos)
	await _mide("ligera", "tres tajos y lo que sangran después", sable, func() -> float:
		await _cadena(false)
		await _espera(260)
		return VIDA - m.vida, _sube(_da("ligera", "corte")))
	await _mide("pesada", "segundos que aturde el tercer tajo", sable, _corta(2), _mas)
	await _mide("compas", "tres tajos tocando a compás", sable, _corta(0, true), _mas)
	await _mide("puntilla", "un tajo de 10 a quien le queda un tercio de la vida", sable, func() -> float:
		m.vida = VIDA * 0.33
		return _pega(Autoria.ESPADAS, "sable"), _sube(_da("puntilla", "puntilla")))
	await _mide("guardia", "lo que llega de un golpe de 20 con el sable en la mano", sable, func() -> float:
		await _postura("espada")
		return _encaja(), _menos)
	await _mide("medialuna", "lo que pierde uno a seis metros con la cadena entera", sable, func() -> float:
		_pon(n, Vector3(0, 0, 6))
		await _cadena(false)
		await _espera(40)
		return VIDA - n.vida, _mas)
	await _mide("sediento", "vida que recupera con un tajo de 100", sable, func() -> float:
		j.vida = 10.0
		_pega(Autoria.ESPADAS, "sable", 100.0)
		return j.vida - 10.0, _mas)
	await _mide("desenvaine", "el primer tajo tras 3 s sin usar el sable", sable, func() -> float:
		await _postura("espada")
		await _espera(190)
		return (await _cadena(false, 1))[0], _sube(RamaEspadas.N["desenvaine_dano"]))
	await _mide("acero", "fuerza con que choca un tajo", sable, func() -> float: return Choque.suelto(j, "sable", TecnicaSable.PODER).poder, _mas)
	await _mide("encadena", "segundos que le quedan a la fruta tras un tajo", sable, func() -> float:
		j.repertorio.fruta[1].recarga = 8.0
		_pega(Autoria.ESPADAS, "sable")
		return j.repertorio.fruta[1].recarga, func(a: float, b: float) -> bool: return absf(a - b - _da("encadena", "encadena") * float(RamaEspadas.N["encadena_segundos"])) < 0.01)
	await _mide("danza", "el tajo de 10 que sigue a siete seguidos", sable, func() -> float:
		for i in int(RamaEspadas.N["danza_tajos"]):
			_pega(Autoria.ESPADAS, "sable")
		return _pega(Autoria.ESPADAS, "sable"), _sube(RamaEspadas.N["danza_dano"]))


# ---------------------------------------------------------------- fruta

func _recarga_en_un_segundo() -> float:
	var q := j.repertorio.fruta[0]
	q.recarga = 9.0
	await _espera(60)
	return 9.0 - q.recarga


func _fruta() -> void:
	var hueso := {"hueso": 1}
	var de_fruta := func() -> float: return _pega(Autoria.FRUTA, "filo")
	var parte := 1.0 + _da("hueso", "dano_fruta")
	await _mide("hueso", "un golpe de fruta de 10", {"cascara": 1}, de_fruta, _sube(_da("hueso", "dano_fruta")))
	await _mide("pulpa", "un golpe de fruta de 10", hueso, de_fruta, _sube(_da("pulpa", "dano_fruta") / parte))
	await _mide("savia", "lo que se recarga en un segundo", hueso, _recarga_en_un_segundo, _sube(_da("savia", "prisa_fruta") / (1.0 + _da("hueso", "prisa_fruta"))))
	await _mide("verde", "lo que se recarga en un segundo", hueso, _recarga_en_un_segundo, _sube(_da("verde", "prisa_fruta") / (1.0 + _da("hueso", "prisa_fruta"))))
	await _mide("cascara", "lo que llega de un golpe de 5 tras lanzar una habilidad", hueso, func() -> float:
		j.dotes.lanzada(j.repertorio.fruta[0])
		return _encaja(5.0), _menos)
	await _mide("madura", "un golpe de 10 de una habilidad que llevaba 4 s lista", hueso, func() -> float:
		await _espera(240)
		j.dotes.lanzada(j.repertorio.fruta[0])
		return _pega(Autoria.FRUTA, j.repertorio.fruta[0].id), _sube(RamaFruta.N["madura_dano"]))
	await _mide("raices", "fuerza con que choca el Arpón", hueso, func() -> float: return Choque.nuevo(j, "arpon").poder, func(a: float, b: float) -> bool: return b == a + _da("raices", "poder_fruta"))
	await _mide("semilla", "tres golpes de 10 con tres habilidades distintas", hueso, func() -> float:
		var v := 0.0
		for i in 3:
			v += _pega(Autoria.FRUTA, j.repertorio.fruta[i].id)
		return v, _mas)
	await _mide("cosecha", "segundos que le quedan a una habilidad tras ganar un choque con ella", hueso, func() -> float:
		j.repertorio.fruta[0].recarga = 8.0
		j.dotes.ha_chocado(j.repertorio.fruta[0].id, Autoria.FRUTA, true)
		return j.repertorio.fruta[0].recarga, func(a: float, b: float) -> bool: return a > 7.0 and b == 0.0)
	await _mide("zumo", "vida que recupera con un golpe de fruta de 100", hueso, func() -> float:
		j.vida = 10.0
		_pega(Autoria.FRUTA, "filo", 100.0)
		return j.vida - 10.0, _mas)
	await _mide("doble", "habilidades de cada cuatro que no gastan recarga", hueso, func() -> float:
		var gratis := 0
		for i in 4:
			var q := j.repertorio.fruta[i]
			j.dotes.lanzada(q)
			q.recarga = 6.0
			await _espera(2)
			gratis += int(q.recarga == 0.0)
		return gratis, func(a: float, b: float) -> bool: return a == 0.0 and b == 1.0)
	await _mide("injerto", "el puñetazo de 10 que sigue a una habilidad", hueso, func() -> float:
		j.dotes.lanzada(j.repertorio.fruta[0])
		return _pega(Autoria.CUERPO, "golpe"), func(a: float, b: float) -> bool: return is_equal_approx(b - a, RamaFruta.N["injerto_dano"]) and m.freno() < 1.0)
	await _mide("empacho", "lo que pega después el que recibe", hueso, func() -> float:
		_pega(Autoria.FRUTA, "filo")
		return _encaja(), _baja(_da("empacho", "empacho")))
	await _mide("regusto", "un golpe de fruta de 100 y lo que repite", hueso, func() -> float:
		_pega(Autoria.FRUTA, "filo", 100.0)
		await _espera(75)
		return VIDA - m.vida, _sube(_da("regusto", "regusto")))
	await _mide("racimo", "lo que pierde uno que está a dos metros", hueso, func() -> float:
		_pon(n, Vector3(2.0, 0, 1.3))
		_pega(Autoria.FRUTA, "filo", 100.0)
		return VIDA - n.vida, _mas)
	await _mide("hambre", "lo que se recarga en un segundo con poca vida", hueso, func() -> float:
		j.vida = j.vida_maxima * 0.3
		return await _recarga_en_un_segundo(), _sube(float(RamaFruta.N["hambre_prisa"]) / (1.0 + _da("hueso", "prisa_fruta"))))
	await _mide("arbol", "un golpe de fruta de 10 tras usar las cinco", hueso, func() -> float:
		for q in j.repertorio.fruta:
			j.dotes.lanzada(q)
		return _pega(Autoria.FRUTA, "filo"), _sube(RamaFruta.N["arbol_dano"]))
	await _mide("prohibida", "un golpe de 10 de la habilidad más lenta", hueso, func() -> float:
		var v := j.vida
		for q in j.repertorio.fruta:
			if q.id == j.dotes._la_lenta():
				j.dotes.lanzada(q)
		var golpe := _pega(Autoria.FRUTA, j.dotes._la_lenta())
		return golpe if not j.dotes.t.tiene("prohibida") or j.vida < v else -1.0, _sube(RamaFruta.N["prohibida_dano"]))
