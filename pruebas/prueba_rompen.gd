extends "res://pruebas/base_prueba.gd"
## Que rompe cada habilidad: se lanza contra un muneco con un trasto por medio y con otro a su lado, y se apunta lo que salta.
## FRUTA=<una> prueba solo esa (armas: los golpes y lo que dan los talentos); PUNTOS=<1 a 1000> pone esa puntuacion a quien ataca (10 si no se dice). Las que no hacen nada tienen que estar en NADA, con su porque

const Tapias := preload("res://pruebas/prueba_tapias.gd")
const MIRA := 420
const ALTOS := ["puesto", "farola", "arbol", "carro", "frutal", "tendedero"]      ## para lo que pasa por encima de un barril
const TRASTOS := ["barril", "cajon", "macetero", "tina", "cesta", "cesto", "saco", "barrica", "velador", "valla", "carretilla", "maceta", "bolardo"]

## Las que no tienen por que romper, y por que
const NADA := {
	"domo": "protege", "muro": "protege", "aureola": "protege", "remanso": "protege", "remiendo": "protege", "caja": "esconde", "doble": "un senuelo",
	"manta": "cura", "jardin": "cura y frena", "pinata": "distrae y cura", "globos": "vuela", "cambiazo": "cambia de sitio", "rebobina": "vuelve atras", "pausa": "para el tiempo",
	"charco": "tinta en el suelo", "matasuegras": "soplidos", "quite": "protege", "plantar": "protege",
	"quiebro": "se aparta",
	"cascaras": "una trampa", "reptar": "solo corre", "concha": "protege: rueda si le pegan",
}
## Las que dan los talentos: [pasos con el dedo puesto, metros al enemigo]
const ARMAS := {
	"sable": [2, 1.4], "carga": [2, 4.0], "quite": [2, 1.4], "remolino": [2, 1.5], "tajofinal": [2, 5.0], "fusil": [2, 6.0], "culatazo": [2, 1.4], "perdigones": [2, 1.8],
	"petardo": [2, 6.0], "plomo": [2, 6.0], "gancho": [2, 1.4], "plantar": [2, 1.4], "pisoton": [2, 1.8],
	"quiebro": [2, 1.8], "mandato": [70, 2.6],
}

var casa: Escenario
var des: Destrozos
var j: Jugador
var a: Enemigo
var _base: Array[Node] = []
var _dano := 0.0


func _corre() -> void:
	juego.pon_villa()
	casa = juego.escenario
	des = casa.destrozos
	j = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	await _espera(4)
	a = _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -4), false)
	a.golpeado.connect(func(c: float, _d: Vector3) -> void: _dano += c)
	await _espera(10)
	_base.assign(juego.get_children())
	var quietas := []
	var veces := 0
	var solo := OS.get_environment("FRUTA")
	j.puntos_fijos = int(OS.get_environment("PUNTOS")) if OS.get_environment("PUNTOS") != "" else 10
	for id: String in ([] if solo == "armas" else _frutas()):
		await _come("panal" if id != "panal" else "geoda")
		await _come(id)
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		for i in j.repertorio.fruta.size():
			veces += 1
			if not await _mide(j.repertorio.fruta, i, id):
				quietas.append(j.repertorio.fruta[i].id)
	if solo in ["", "armas"]:      # sin fruta: los golpes, y lo que dan los talentos
		var t := Talentos.new()
		t.nivel = 20
		t.libre = true
		for r: Script in Ramas.TODAS:
			for id: String in r.TECNICAS:
				t.aprende(id)
		j.pon_talentos(t)
		for m in j.repertorio.modos():
			if m == Repertorio.Modo.FRUTA:
				continue
			j.repertorio.cambia(m)
			for i in j.repertorio.actuales().size():
				veces += 1
				if not await _mide(j.repertorio.actuales(), i, j.repertorio.postura()):
					quietas.append(j.repertorio.actuales()[i].id)
	var sobran := quietas.filter(func(h: String) -> bool: return not NADA.has(h))
	_comprueba("%d ataques: todos los que deben rompen algo; estos no hacen nada: %s" % [veces, sobran], sobran.is_empty())


## Lanza ese ataque con un trasto en medio y con otro junto al enemigo. Devuelve si ha roto o golpeado algo
func _mide(lista: Array, i: int, de: String) -> bool:
	var t: Tecnica = lista[i]
	var h: String = t.id
	if h == "confeti":
		(t as TecnicaConfeti).fuerza = 0
	var como: Array = Tapias.VIEJAS.get(h, ARMAS.get(h, [40, 3.0]))
	if Frutas.NUEVAS.has(de) and Frutas.NUEVAS[de][Frutas.CHOCAN].has(h):
		var q: Array = Frutas.NUEVAS[de][Frutas.CHOCAN][h]
		como = [q[1], q[2]]
	var lejos := maxf(1.6, como[1])
	var dice := []
	var algo := false
	for vez in 3:
		if vez == 2 and algo:
			break
		var s := _sitio(lejos, vez == 1, ALTOS if vez == 2 else TRASTOS)
		if s.is_empty():
			dice.append("sin sitio")
			continue
		des.limpia()
		des._lleva.fill(0.0)
		await _espera(2)
		var antes := des.cuenta
		await _lanza(t, i, como[0], s[0], s[1])
		var n := {}
		for o in des.rotos:
			n[des.nombre(o)] = int(n.get(des.nombre(o), 0)) + 1
		var lleva := 0.0
		for x in des._lleva:
			lleva = maxf(lleva, x)
		algo = algo or des.cuenta > antes or lleva > 0.0
		var suelo := casa.heridas.crateres.map(func(q: Heridas.Herida) -> String: return "%.1f" % q.mayor)
		var pared := casa.heridas.paredes.map(func(q: Heridas.Herida) -> String: return "%.1f" % q.mayor)
		dice.append("%s%s%s%s (hiere %.0f)" % [", ".join(n.keys().map(func(k: String) -> String: return k + (" x%d" % n[k] if n[k] > 1 else ""))) if not n.is_empty() else "nada", " y golpea por %.1f" % lleva if lleva > 0.0 else "", " SUELO " + ",".join(suelo) if not suelo.is_empty() else "", " PARED " + ",".join(pared) if not pared.is_empty() else "", _dano])
	var p := Frutas.poder(h) if Frutas.ATAQUES.has(h) else -1
	print("-- %-8s %-13s poder %2d, fuerza %4.1f, a %.1f m | en medio: %s | al lado: %s%s%s" % [de, h, p, Destrozos.fuerza(p, j.poderio()) if p >= 0 else 0.0, lejos, dice[0], dice[1], " | algo alto en medio: " + dice[2] if dice.size() > 2 else "", "" if algo else "   <<<"])
	return algo


## Donde ponerse: [quien ataca, el enemigo], con un trasto en la linea o, si `lado`, pegado al enemigo. La linea, despejada de todo lo demas
func _sitio(lejos: float, lado: bool, cuales: Array) -> Array:
	for o in VillaRompible.CUANTOS:
		if not des.nombre(o) in cuales or des._d[o * des._n + Destrozos.AGUANTE] > (3.0 if cuales == TRASTOS else 6.0) or not des.entero(o) or des._choques[o].is_empty():
			continue
		var c := des.centro(o)
		c.y = 0.0
		var r: float = des._d[o * des._n + Destrozos.RADIO]
		for k in 16:
			var d := Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0))
			var e := c + (d.cross(Vector3.UP) * (r + 0.55) if lado else d * (r + 0.6))
			var p := e - d * lejos
			if not lado and lejos < 2.0 * r + 1.4:
				p = c - d * (r + 0.5)      # de cerca: el trasto en medio y el enemigo justo detras
			if not casa.libre(p, 0.4) or not casa.libre(e, 0.36):
				continue
			var alto := Vector3.UP * 0.9
			var l := casa.corta(p + alto * 0.5, e + alto * 0.5, 0.0)
			if not lado and (l.is_empty() or not casa.cual in des._choques[o]):
				continue
			if lado and not l.is_empty():
				continue
			if not lado:      # detras del trasto no hay nada mas
				l = casa.corta(e + alto * 0.5, c + d * r + alto * 0.5, 0.0)
				if not l.is_empty() and not casa.cual in des._choques[o]:
					continue
			return [p, e, o]
	return []


func _lanza(t: Tecnica, i: int, dedo: int, p: Vector3, e: Vector3) -> void:
	for k in 1500:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	for n in juego.get_children():
		if n not in _base:
			n.queue_free()
	for q: Tecnica in j.repertorio.todas():
		q.recarga = 0.0
	j.global_position = p
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = atan2(e.x - p.x, e.z - p.z)
	j.rotation.y = j.rumbo
	juego.camara.guinada = j.rumbo + PI
	a.global_position = e
	a.velocity = Vector3.ZERO
	a.empuje = Vector3.ZERO
	a.vida = a.vida_maxima
	a.preso = false
	a.intocable = false
	a.tempo = 0.0
	juego.seleccion.elige(a)
	await _espera(12)
	_dano = 0.0
	juego.botonera._pulsa(i)
	for k in (720 if t.id == "totalidad" else MIRA):
		await _espera(1)
		a.vida = a.vida_maxima
		if k == dedo:
			juego.botonera._suelta(i)
		if t.recarga > 0.0 and j.repertorio.en_marcha() == null and k > 260 and t.id != "totalidad":
			break
