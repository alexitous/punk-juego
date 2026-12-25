extends "res://pruebas/base_prueba.gd"
## Los ataques no atraviesan las casas. Cada habilidad se lanza dos veces contra un muneco quieto: a la vista y con una tapia en medio.
## FRUTA=<una> prueba solo esa; SIN=1 quita la muralla, para comparar. A la vista tiene que herir; tras la tapia, no, salvo las de SALTAN

const ANCHO := 11.0            ## tan ancha que nada la rodea
const GRUESO := 1.0           ## mas fina si no cabe entre los dos
const ALTO := 9.0
const CASA := 5.0              ## fondo de una casa
const MIRA := 420              ## cuadros que se deja correr cada una

## Las que pueden dar al otro lado, y por que
const SALTAN := {
	"nube": "nace encima", "tormenta": "cae del cielo", "menhir": "cae del cielo", "fauces": "brota a sus pies", "prensa": "lo encierra", "tenaza": "nace a sus lados",
	"palma": "cae del cielo", "despertar": "la mascara salta por encima", "tentaculos": "brotan a sus pies", "ballena": "sale del suelo", "ruleta": "sale del suelo",
	"bote": "cae del cielo", "ingravidez": "nace a su alrededor", "colapso": "nace a su lado", "caballo": "cae del cielo", "jaque": "cae del cielo", "mediodia": "cae del cielo",
	"acerico": "se lanza por alto", "tijera": "nace a sus lados",
	"cocotero": "brota a su lado", "ensaladera": "cae del cielo", "fachada": "sale detras de el", "yaviene": "sale del suelo a su lado",
}

## Su dano cambia de una vez a otra: a esas no se les mira si pierden junto a una pared
const AL_AZAR := ["dados", "bote", "ruleta", "tormenta"]

## habilidad -> [pasos con el dedo puesto, metros al enemigo]: las de las siete primeras frutas; las demas lo dicen en ATAQUES
const VIEJAS := {
	"ariete": [30, 4.5], "tenaza": [2, 4.0], "prensa": [2, 4.0], "filo": [2, 1.7], "rafaga": [50, 5.0], "bombarda": [30, 6.0], "torbellino": [70, 1.5], "arpon": [30, 6.0],
	"trazo": [2, 4.0], "marea": [2, 6.0], "buceo": [60, 1.9], "charco": [2, 3.0], "latigo": [2, 2.6], "vaina": [2, 5.0], "cepo": [2, 6.0], "fauces": [2, 5.0],
	"aguja": [2, 5.0], "campanada": [70, 2.4], "chispazo": [2, 5.0], "vendaval": [60, 3.0], "centella": [2, 5.0], "nube": [2, 4.0], "tormenta": [60, 3.0],
	"matasuegras": [2, 1.9], "punos": [2, 1.6], "grieta": [2, 5.0], "prisma": [60, 5.0], "menhir": [2, 5.0],
}

var e: Escenario
var j: Jugador
var a: Enemigo
var _base: Array[Node] = []
var _dano := 0.0
var _cuerpo: StaticBody3D


func _corre() -> void:
	juego.pon_villa()
	e = Escenario.actual
	j = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	await _espera(4)
	if OS.get_environment("SIN") != "":      # como era antes: las habilidades no saben nada de las casas
		e.get_node("Muralla").remove_from_group(Barrera.GRUPO)
	a = _enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, -4), false)
	a.golpeado.connect(func(c: float, _d: Vector3) -> void: _dano += c)
	await _espera(10)
	_base.assign(juego.get_children())
	var pasan := []
	var nada := []
	var pierden := []
	var veces := 0
	for id: String in _frutas():
		await _come("panal" if id != "panal" else "geoda")
		await _come(id)
		j.repertorio.cambia(Repertorio.Modo.FRUTA)
		for i in j.repertorio.fruta.size():
			var h: String = j.repertorio.fruta[i].id
			if h == "confeti":      # una de cada cuatro le dispara a quien lo lanza: aqui, nunca
				(j.repertorio.fruta[i] as TecnicaConfeti).fuerza = 0
			var como: Array = VIEJAS.get(h, [40, 3.0])
			if Frutas.NUEVAS.has(id) and Frutas.NUEVAS[id][Frutas.CHOCAN].has(h):
				var q: Array = Frutas.NUEVAS[id][Frutas.CHOCAN][h]
				como = [q[1], q[2]]
			var lejos := maxf(1.5, como[1])
			var libre := await _lanza(i, como[0], lejos)
			var g := minf(GRUESO, lejos - 1.2)
			_tapia(0.0, -lejos * 0.5, ANCHO, g)
			var tras := await _lanza(i, como[0], lejos)
			_quita()
			# y al reves: con la pared detras de uno, detras del otro o a un lado, tiene que dar igual que sin ella
			var pegado := []
			for q: Array in [[0.0, -lejos - a.radio - 0.06 - CASA * 0.5, ANCHO, CASA], [0.0, j.radio + 0.06 + CASA * 0.5, ANCHO, CASA], [j.radio + 0.06 + CASA * 0.5, -lejos * 0.5, CASA, 14.0]]:
				_tapia(q[0], q[1], q[2], q[3])
				pegado.append(await _lanza(i, como[0], lejos))
				_quita()
			veces += 1
			var pierde: bool = libre > 0.0 and pegado.min() < libre * 0.5 and h not in AL_AZAR
			print("-- %-9s %-13s a %.1f m: %5.1f a la vista, %5.1f tras la tapia; con pared detras de el, detras de mi y al lado: %s%s" % [id, h, lejos, libre, tras, pegado, "   <<<" if pierde or (tras > 0.0 and h not in SALTAN) else ""])
			if pierde:
				pierden.append("%s/%s %.0f %s" % [id, h, libre, pegado])
			if tras > 0.0 and h not in SALTAN:
				pasan.append("%s/%s %.0f" % [id, h, tras])
			if libre == 0.0:
				nada.append(h)
	print("-- sin dano ni a la vista (defensas, o que piden otra cosa): ", nada)
	_comprueba("%d habilidades: ninguna hiere a traves de una pared %s" % [veces, pasan], pasan.is_empty())
	_comprueba("y ninguna se pierde por estar junto a una pared %s" % [pierden], pierden.is_empty())


## Dano que hace la habilidad de ese boton a un enemigo que esta a esos metros
func _lanza(i: int, dedo: int, lejos: float) -> float:
	var t: Tecnica = j.repertorio.fruta[i]
	for k in 1500:
		if j.repertorio.en_marcha() == null:
			break
		await _espera(1)
	for n in juego.get_children():
		if n not in _base:
			n.queue_free()
	for q in j.repertorio.fruta:
		q.recarga = 0.0
	j.global_position = Vector3.ZERO
	j.velocity = Vector3.ZERO
	j.empuje = Vector3.ZERO
	j.vida = j.vida_maxima
	j.rumbo = PI
	j.rotation.y = PI
	juego.camara.guinada = 0.0
	a.global_position = Vector3(0, 0, -lejos)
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
	for k in MIRA:
		await _espera(1)
		a.vida = a.vida_maxima
		if k == dedo:
			juego.botonera._suelta(i)
		if t.recarga > 0.0 and j.repertorio.en_marcha() == null and k > 260:
			break
	return _dano


func _tapia(x: float, z: float, ancho: float, fondo: float) -> void:
	e._cajas.append(PackedFloat32Array([x, z, ancho * 0.5, fondo * 0.5, 1.0, 0.0, ALTO]))
	# las cajas van antes que los cilindros en el indice: se corren todos los cilindros un puesto
	for k: Vector2i in e._indice:
		var l: PackedInt32Array = e._indice[k]
		for n in l.size():
			if l[n] >= e._cajas.size() - 1:
				l[n] += 1
		e._indice[k] = l
	e._apunta(e._cajas.size() - 1, Rect2(x - ancho * 0.5, z - fondo * 0.5, ancho, fondo))
	_cuerpo = StaticBody3D.new()
	_cuerpo.collision_layer = Escenario.CAPA_PAREDES
	_cuerpo.collision_mask = 0
	var f := BoxShape3D.new()
	f.size = Vector3(ancho, ALTO, fondo)
	e._forma(_cuerpo, f, Transform3D(Basis.IDENTITY, Vector3(x, ALTO * 0.5, z)))
	e.add_child(_cuerpo)


func _quita() -> void:
	_cuerpo.free()
	var ultima := e._cajas.size() - 1
	e._cajas.remove_at(ultima)
	for k: Vector2i in e._indice:
		var l := PackedInt32Array()
		for n: int in e._indice[k]:
			if n != ultima:
				l.append(n - 1 if n > ultima else n)
		e._indice[k] = l
