class_name IslasMar
extends Node3D
## Las islas y los islotes de un mar como se ven desde el barco, sacados de CartaDatos: playa, tierra con su altura y su color y, encima, el emblema del mapa con bulto.
## Sus hijos van en metros del mundo: Mar mueve este nodo para poner el origen donde haga falta. Tambien responde por la orilla: por donde no se pasa, donde se atraca y por donde se va.

const HOLGURA := 5.0           ## lo que se queda el centro del barco de cualquier orilla
const AIRE := 0.02             ## y lo que se deja al apartarlo de ella
const SOMERA := 110.0          ## y del borde de su mar, que ya es agua de no flotar
const ALTURA := 0.62           ## los cortados del mapa son mas altos que los de verdad
const EMBLEMA := 0.50          ## y los emblemas, enormes
const ORILLA := 24.0           ## ancho del agua clara que rodea cada isla
const CELDA := 32.0            ## del mapa de caminos
const APARTE := 24.0           ## lo que se aparta de las orillas un rumbo trazado
const MENUDA := 8.0            ## casillas para entrar y salir de las calas...
const CERCA := 200.0           ## ...en este cuadro alrededor de cada punta...
const JUSTO := 6.4             ## ...y lo que se aparta ahi
const VELERO := 6              ## tipo de estorbo, a continuacion de los islotes
const ISLOTE := [[0xfef0ca, 0xe2c8a0], [0xb8de96, 0xc6aa90], [0xe2aa80, 0xa0665a], [0xecbe7e, 0xa0665a], [0x7e709c, 0x423860], [0xc6bcce, 0x6e6286]]      ## suelo y canto de cada tipo

var zona := 0
var agua: AguaMar
var paso: Bisagra
var estorbos: Array[Dictionary] = []      ## {id, c, r, forma, gorda, borde}: islas; y {c, r}: islotes. En metros del mundo, menos borde, que va desde c
var limite := PackedVector2Array()        ## hasta donde se navega
var _mat := ShaderMaterial.new()
var _mat_orilla: ShaderMaterial
var _obra: Array[Callable] = []           ## lo que falta por montar, en pasos cortos (_process)
var _costas := 0                          ## cuantos de ellos, los primeros, son de saber por donde no se pasa
var _faltan := 0                          ## islas sin hacer
var _alturas := {}                        ## isla ya hecha -> lo que levanta del agua
var _caminos: AStarGrid2D
var _camina: Array[Callable] = []         ## lo que falta del mapa de caminos
var _atraques := {}                       ## muelle -> donde se queda el barco y hacia donde sale
var _charcas := {}                        ## casilla -> si esta en un corro sin salida
var _menudos := {}                        ## los de casillas menudas ya hechos, por su centro
var _suyas := Vecindad.new()              ## lo que tiene a mano el barco de quien juega
static var _contornos := {}


## Las orillas que tiene a mano un barco: se miran solo cuando se mueve. Cada uno, la suya
class Vecindad:
	var visto := Vector2.INF
	var al_lado: Array[Dictionary] = []
	var al_borde := true



## a_trozos: no hace nada mas que apuntar lo que hay que hacer; se va montando mientras se navega
func _init(cual: int, el_agua: AguaMar, bisagra: Bisagra = null, a_trozos := false) -> void:
	zona = cual
	agua = el_agua
	paso = bisagra
	_mat = material(zona)
	_mat_orilla = agua.hermano()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	limite = _mayor(Geometry2D.offset_polygon(poligono(CartaDatos.ZONAS[zona]["poligono"]), -SOMERA))
	if bisagra != null:      # y su mitad del canal
		limite = _mayor(Geometry2D.merge_polygons(limite, bisagra.canal(zona)))
	for id in suyas():
		_obra.append(_costa.bind(id))
	_obra.append(_sueltos)
	_costas = _obra.size()
	_faltan = _costas - 1
	if not a_trozos:
		acaba_las_costas()


func suyas() -> Array[String]:
	var r: Array[String] = []
	for id: String in CartaDatos.ISLAS:
		if CartaDatos.ISLAS[id]["zona"] == zona:
			r.append(id)
	return r


## Sin ellas no se puede navegar: si hace falta ya, se hacen de una vez
func acaba_las_costas() -> void:
	while _costas > 0:
		_paso_de_obra()


func _paso_de_obra() -> void:
	_costas -= 1
	(_obra.pop_front() as Callable).call()


func _costa(id: String) -> void:
	var formas: Array[PackedVector2Array] = []
	var gordas: Array[PackedVector2Array] = []
	var bordes: Array[PackedVector2Array] = []
	var r := 0.0
	for a: PackedVector2Array in contornos(id):
		for g in Geometry2D.offset_polygon(a, HOLGURA, Geometry2D.JOIN_ROUND):
			if Geometry2D.is_polygon_clockwise(g) == Geometry2D.is_polygon_clockwise(a):
				bordes.append(g)
		var q := Transform2D(0.0, sitio(id)) * a
		formas.append(q)
		for g in Geometry2D.offset_polygon(q, HOLGURA, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(g) == Geometry2D.is_polygon_clockwise(q):
				continue
			gordas.append(g)
		for p in a:
			r = maxf(r, p.length())
	estorbos.append({"id": id, "c": sitio(id), "r": r + HOLGURA, "forma": formas, "gorda": gordas, "borde": bordes})


## Los islotes y los veleros de otros
func _sueltos() -> void:
	var s := CartaDatos.ISLOTES
	for i in range(0, s.size(), 4):
		var p := Vector2(s[i], s[i + 1])
		if Geometry2D.is_point_in_polygon(p, limite) or _al_borde(p) < 900.0:
			estorbos.append({"id": "", "c": p, "r": s[i + 2] * 0.5 + HOLGURA, "tipo": int(s[i + 3])})
	for d: Array in CartaDatos.DECORADO:
		var p := Vector2(d[1], d[2])
		if d[0] == "velero" and Geometry2D.is_point_in_polygon(p, limite):
			estorbos.append({"id": "", "c": p, "r": 8.0 + HOLGURA, "tipo": VELERO})


static func material(cual: int) -> ShaderMaterial:
	var r := ShaderMaterial.new()
	r.shader = load("res://sombreadores/mar_pieza.gdshader")
	var a := AguaMar.aire(cual)
	r.set_shader_parameter("aire", Vector3(a.r, a.g, a.b))
	return r


# ---------------------------------------------------------------- los datos, con tipos

static func sitio(id: String) -> Vector2:
	var p: Array = CartaDatos.ISLAS[id]["pos"]
	return Vector2(p[0], p[1])


static func poligono(a: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in range(0, a.size(), 2):
		r.append(Vector2(a[i], a[i + 1]))
	return r


## Los anillos de su costa, en metros de la isla
static func contornos(id: String) -> Array:
	if not _contornos.has(id):
		_contornos[id] = CartaDatos.ISLAS[id]["contorno"].map(func(a: Array) -> PackedVector2Array: return poligono(a))
	return _contornos[id]


static func _mayor(a: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p: PackedVector2Array in a:
		if p.size() > r.size():
			r = p
	return r


func _al_borde(p: Vector2) -> float:
	return p.distance_to(_cerca(p, limite))


## El punto de ese contorno que queda mas cerca
static func _cerca(p: Vector2, forma: PackedVector2Array) -> Vector2:
	var mejor := p
	var d := INF
	for i in forma.size():
		var q := Geometry2D.get_closest_point_to_segment(p, forma[i], forma[(i + 1) % forma.size()])
		if q.distance_squared_to(p) < d:
			d = q.distance_squared_to(p)
			mejor = q
	return mejor


# ---------------------------------------------------------------- por donde no se pasa

## Geometry2D.is_point_in_polygon se equivoca muy de vez en cuando: si su raya pasa justo por una esquina la cuenta dos veces o ninguna. Una de esas bastaba para creer que el
## barco se habia salido del mar y llevarlo al borde, a dos kilometros. Cuando lo que diga vaya a mover el barco, se confirma asi, que en las esquinas no falla
static func dentro(p: Vector2, forma: PackedVector2Array) -> bool:
	var si := false
	var a := forma[forma.size() - 1]
	for b in forma:
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			si = not si
		a = b
	return si


## Lo mismo y casi tan rapido como Geometry2D: lo suyo descarta casi siempre, y `dentro` solo confirma cuando dice que si
static func esta_en(p: Vector2, forma: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, forma) and dentro(p, forma)


## Donde queda el barco si se mete en una orilla o se sale de su mar: justo fuera. Si no toca nada, donde esta.
## Se mide desde el centro de cada isla y se deja AIRE de por medio: a miles de metros los decimales no dan para mas, y sin eso la orilla lo retiene
func aparta(p: Vector2, a_mano := _suyas) -> Vector2:
	if a_mano.visto.distance_squared_to(p) > 2500.0:
		a_mano.visto = p
		a_mano.al_lado = estorbos.filter(func(e: Dictionary) -> bool: return p.distance_to(e["c"]) < float(e["r"]) + 60.0)
		a_mano.al_borde = _al_borde(p) < 60.0 or not Geometry2D.is_point_in_polygon(p, limite)
	if a_mano.al_borde and not Geometry2D.is_point_in_polygon(p, limite) and not dentro(p, limite):
		var q := _cerca(p, limite)
		p = q + (q - p).normalized() * AIRE * 3.0
	for e in a_mano.al_lado:
		var c: Vector2 = e["c"]
		var r: float = e["r"]
		var d := p - c
		if d.length_squared() > r * r:
			continue
		if e["id"] == "":
			p = c + (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT) * (r + AIRE)
			continue
		for g: PackedVector2Array in e["borde"]:
			if esta_en(d, g):
				var q := _cerca(d, g)
				d = q + (q - d).normalized() * AIRE
				p = c + d
	return p


## Lo que hay de su centro a la punta mas saliente
func radio(id: String) -> float:
	for e in estorbos:
		if e["id"] == id:
			return e["r"]
	return 0.0


## A que altura queda el suelo de una isla
static func alto_de(id: String) -> float:
	return (maxf(2.2, float(CartaDatos.ISLAS[id]["alto"]) * ALTURA) if id != Islas.PRIMERA else 1.5) + 0.9      # Albada es llana, a un metro del agua


## Lo alto que tiene que ponerse quien mira desde `de` para ver el barco, que esta en `a`, por encima de la tierra que haya en medio
func por_encima(a: Vector2, de: Vector2, mira: float) -> float:
	var alto := 0.0
	var largo := a.distance_to(de)
	for e in _suyas.al_lado:
		var suelo := alto_de(e["id"]) if e["id"] != "" else 2.0
		var r: float = e["r"]
		if (e["c"] as Vector2).distance_to(a) > r + largo:
			continue
		var playa: float = CartaDatos.ISLAS[e["id"]]["playa"] if e["id"] != "" else 0.0
		for i in range(1, 9):
			var p := a.lerp(de, i / 8.0) - (e["c"] as Vector2)
			if p.length() > r:
				continue
			var tierra := p.length() < r - HOLGURA if e["id"] == "" else false
			for g: PackedVector2Array in e.get("borde", []):
				if esta_en(p, g) and p.distance_to(_cerca(p, g)) > HOLGURA + playa:
					tierra = true
			if tierra:
				alto = maxf(alto, mira + (suelo + 1.5 - mira) * 8.0 / i)
	return alto


## Si ese sitio es tierra de verdad, sin holgura. Para las pruebas
func en_tierra(p: Vector2) -> bool:
	for e in estorbos:
		var c: Vector2 = e["c"]
		if e["id"] == "":
			if p.distance_to(c) < float(e["r"]) - HOLGURA:
				return true
		elif p.distance_to(c) < float(e["r"]):
			for f: PackedVector2Array in e["forma"]:
				if esta_en(p, f):
					return true
	return false


## Donde se queda el barco al atracar y hacia donde se sale de ahi: [punto, sentido]. En las hechas, frente a su muelle; en las demas, la orilla que caiga mas cerca de `desde`
func atraque(id: String, ficha: Dictionary, desde: Vector2) -> Array:
	var e: Dictionary = {}
	for q in estorbos:
		if q["id"] == id:
			e = q
	var c := sitio(id)
	if not ficha.is_empty():
		var muelle: Vector3 = ficha["muelle"]
		if _atraques.has(muelle):      # se pregunta diez veces por segundo
			return _atraques[muelle]
		var mira: float = ficha["mira"]
		var va := Vector2(sin(mira), cos(mira))
		var p := c + Vector2(muelle.x, muelle.z)
		for i in 200:
			if aparta(p).distance_to(p) < 0.01:
				break
			p += va
		_atraques[muelle] = [p + va * 1.5, va]
		return _atraques[muelle]
	var mejor := c
	for g: PackedVector2Array in e.get("gorda", []):
		var q := _cerca(desde, g)
		if mejor == c or q.distance_to(desde) < mejor.distance_to(desde):
			mejor = q
	var sale := (desde - mejor).normalized()
	if mejor.distance_to(desde) < 1.0:
		sale = (mejor - c).normalized()
	elif (e.get("gorda", []) as Array).any(func(g: PackedVector2Array) -> bool: return esta_en(desde, g)):
		sale = -sale      # se mira desde dentro de la isla: se sale hacia fuera
	return [mejor + sale * 26.0, sale]


## Delante de un muelle, donde ya se puede virar: por ahi se le entra
func boca(fin: Vector2, sale: Vector2) -> Vector2:
	for d: float in [70.0, 50.0, 35.0, 20.0]:
		if libre(fin, fin + sale * d, HOLGURA + 0.2):
			return fin + sale * d
	return fin


## Va haciendo, poco a poco, el mapa menudo de donde se atraca en esa isla viniendo de `de`
func adelanta(id: String, ficha: Dictionary, de: Vector2) -> void:
	_obra.append(func() -> void:
		var a := atraque(id, ficha, de)
		var b := boca(a[0], a[1]) if not ficha.is_empty() else a[0] as Vector2
		if not _menudos.has(Vector2i(b.round())):
			_obra.append_array(_pasos_de_menudo(b, CERCA)))
	set_process(true)


## La isla que queda mas a mano y a cuantos metros de su orilla: [id, metros]
func cercana(p: Vector2) -> Array:
	var id := ""
	var d := INF
	for e in estorbos:
		if e["id"] == "" or p.distance_to(e["c"]) - float(e["r"]) > d:
			continue
		for g: PackedVector2Array in e["gorda"]:
			var q := 0.0 if esta_en(p, g) else p.distance_to(_cerca(p, g))
			if q < d:
				d = q
				id = e["id"]
	return [id, d]


# ---------------------------------------------------------------- por donde se va

## Si en linea recta no hay tierra a menos de `holgura` ni se sale de su mar, que por algunos sitios hace recodo
func libre(a: Vector2, b: Vector2, holgura := APARTE) -> bool:
	for e in estorbos:
		var c: Vector2 = e["c"]
		var r := float(e["r"]) - HOLGURA + holgura
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_squared_to(c) > r * r:
			continue
		if e["id"] == "":
			return false
		for f: PackedVector2Array in e["forma"]:
			if esta_en(a, f) or esta_en(b, f):
				return false
			for i in f.size():
				var q := Geometry2D.get_closest_points_between_segments(a, b, f[i], f[(i + 1) % f.size()])
				if q[0].distance_squared_to(q[1]) < holgura * holgura:
					return false
	var antes := limite[limite.size() - 1]
	for q in limite:
		if Geometry2D.segment_intersects_segment(a, b, antes, q) != null:
			return false
		antes = q
	return true


## Si el barco puede llegar a ella: Tropezon y Cuenco Negro caen fuera del agua por la que se navega
func alcanza(id: String) -> bool:
	return dentro(sitio(id), limite)


## Los puntos por los que hay que pasar para ir de un sitio a otro sin tocar tierra: [puntos, estrechos], con un 1 en los que quedan cerca de una orilla.
## Los muelles estan metidos en calas que en el mapa grande no caben: cerca de cada punta se busca con casillas menudas hasta el mar abierto, y de ahi a ahi, con las grandes
func ruta(a: Vector2, b: Vector2) -> Array:
	if libre(a, b):
		return [PackedVector2Array([a, b]), PackedByteArray([0, 0])]
	if a.distance_to(b) < CERCA * 1.3:
		var m := _menudo((a + b) * 0.5, CERCA)
		var corto := _estira(_paso(m, a, b), JUSTO)
		if corto.size() > 1:
			return [corto, _todos(corto.size(), 1)]
	_acaba_los_caminos()
	var ida := _a_mar_abierto(a, b)
	var vuelta := _a_mar_abierto(b, a)
	vuelta.reverse()
	var medio := _estira(_grande(ida[ida.size() - 1], vuelta[0]), APARTE * 0.85)
	var r := ida.duplicate()
	r.append_array(medio.slice(1))
	r.append_array(vuelta.slice(1))
	var estrechos := _todos(ida.size() - 1, 1)
	estrechos.append_array(_todos(medio.size(), 0))
	estrechos.append_array(_todos(vuelta.size() - 1, 1))
	return [r, estrechos]


static func _todos(n: int, cual: int) -> PackedByteArray:
	var r := PackedByteArray()
	r.resize(n)
	r.fill(cual)
	return r


func _grande(a: Vector2, b: Vector2) -> PackedVector2Array:
	var p := _caminos.get_point_path(_casilla(a), _casilla(b), true)
	if p.size() < 2:
		return PackedVector2Array([a, b])
	p[0] = a
	if p[p.size() - 1].distance_to(b) < CELDA * 3.0:
		p[p.size() - 1] = b
	else:
		p.append(b)
	return p


## De esquina en esquina: se salta todo lo que se pueda ver en linea recta
func _estira(p: PackedVector2Array, holgura: float) -> PackedVector2Array:
	if p.size() < 3:
		return p
	var r := PackedVector2Array([p[0]])
	var k := 0
	while k < p.size() - 1:
		var n := p.size() - 1
		while n > k + 1 and not libre(p[k], p[n], holgura):
			n -= maxi(1, (n - k) / 8)
		r.append(p[n])
		k = n
	return r


## Desde un sitio metido entre tierra, por donde se sale a mar abierto yendo hacia `rumbo_a`. Si ya esta en mar abierto, el sitio y nada mas
func _a_mar_abierto(p: Vector2, rumbo_a: Vector2) -> PackedVector2Array:
	var i := Vector2i(((p - _caminos.offset) / CELDA).round())
	if _abierta(i) and libre(p, _caminos.offset + Vector2(i) * CELDA, JUSTO):
		return PackedVector2Array([p])
	var m := _menudo(p, CERCA)
	var mejor := PackedVector2Array([p])
	var cuesta := INF
	for k in 24:
		var va := Vector2.from_angle(TAU * k / 24.0)
		for d in range(24, int(CERCA) - 8, 12):
			var q := p + va * d
			if not _abierta(Vector2i(((q - _caminos.offset) / CELDA).round())):
				continue
			var c := _paso(m, p, q)
			if c.size() > 1:
				var largo := q.distance_to(rumbo_a)
				for n in c.size() - 1:
					largo += c[n].distance_to(c[n + 1])
				if largo < cuesta:
					cuesta = largo
					mejor = c
			break
	return _estira(mejor, JUSTO)


const CHARCA := 260            ## con mas casillas juntas que estas, ya es mar

func _abierta(i: Vector2i) -> bool:
	return _pasa(i) and not _es_charca(i)


func _pasa(i: Vector2i) -> bool:
	return _caminos.region.has_point(i) and not _caminos.is_point_solid(i)


## Si es de un corro de casillas sin salida, entre una isla y sus islotes: no es mar abierto, que desde ahi no se va a ninguna parte
func _es_charca(i: Vector2i) -> bool:
	if _charcas.has(i):
		return _charcas[i]
	var vistas := {i: true}
	var cola: Array[Vector2i] = [i]
	while not cola.is_empty() and vistas.size() < CHARCA:
		var c: Vector2i = cola.pop_back()
		for va: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not vistas.has(c + va) and _pasa(c + va):
				vistas[c + va] = true
				cola.append(c + va)
	for c: Vector2i in vistas:
		_charcas[c] = cola.is_empty()
	return _charcas[i]


## Casillas menudas alrededor de un sitio: por donde cabe el barco, y mas caro cuanto mas pegado a la orilla
func _menudo(c: Vector2, medio: float) -> AStarGrid2D:
	var cual := Vector2i(c.round())
	if not _menudos.has(cual):      # el del muelle de destino sirve para todo el viaje: al soltar el joystick no hay que rehacerlo
		for p in _pasos_de_menudo(c, medio):
			p.call()
	return _menudos[cual]


func _pasos_de_menudo(c: Vector2, medio: float) -> Array[Callable]:
	if _menudos.size() > 5:
		_menudos.clear()
	var m := AStarGrid2D.new()
	var n := ceili(medio * 2.0 / MENUDA)
	m.region = Rect2i(0, 0, n, n)
	m.cell_size = Vector2.ONE * MENUDA
	m.offset = c - Vector2.ONE * n * MENUDA * 0.5
	m.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	m.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	m.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	m.update()
	var duras: Array[PackedVector2Array] = []
	var caras: Array[PackedVector2Array] = []
	var redondos: Array[Vector3] = []
	var r: Array[Callable] = [_lo_de_alrededor.bind(c, medio, duras, caras, redondos)]
	var orilla := _al_borde(c) < medio * 1.5
	for y in range(0, n, 5):
		r.append(_menudo_filas.bind(m, y, mini(y + 5, n), duras, caras, redondos, orilla))
	r.append(func() -> void: _menudos[Vector2i(c.round())] = m)
	return r


func _lo_de_alrededor(c: Vector2, medio: float, duras: Array[PackedVector2Array], caras: Array[PackedVector2Array], redondos: Array[Vector3]) -> void:
	for e in estorbos:
		if c.distance_to(e["c"]) > float(e["r"]) + medio * 1.42 + 20.0:
			continue
		if e["id"] == "":
			redondos.append(Vector3(e["c"].x, e["c"].y, float(e["r"]) - HOLGURA))
			continue
		for f: PackedVector2Array in e["forma"]:
			duras.append_array(Geometry2D.offset_polygon(f, JUSTO + 0.6, Geometry2D.JOIN_ROUND))
			caras.append_array(Geometry2D.offset_polygon(f, 17.0, Geometry2D.JOIN_ROUND))


func _menudo_filas(m: AStarGrid2D, de_y: int, a_y: int, duras: Array[PackedVector2Array], caras: Array[PackedVector2Array], redondos: Array[Vector3], orilla: bool) -> void:
	for y in range(de_y, a_y):
		for x in m.region.size.x:
			var p := m.offset + Vector2(x, y) * MENUDA
			var i := Vector2i(x, y)
			if duras.any(func(g: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, g)) or redondos.any(func(q: Vector3) -> bool: return p.distance_to(Vector2(q.x, q.y)) < q.z + JUSTO + 0.6) or orilla and not Geometry2D.is_point_in_polygon(p, limite):
				m.set_point_solid(i)
			elif caras.any(func(g: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, g)):
				m.set_point_weight_scale(i, 3.0)


## El camino por esas casillas, con sus puntas en su sitio; vacio si no lo hay
func _paso(m: AStarGrid2D, a: Vector2, b: Vector2) -> PackedVector2Array:
	var r := m.get_point_path(_libre_de(m, a), _libre_de(m, b))
	if r.is_empty():
		return r
	r[0] = a
	if r.size() > 1:
		r[r.size() - 1] = b
	else:
		r.append(b)
	return r


## El mapa de caminos, en pasos cortos
func _traza() -> void:
	var q := Rect2(limite[0], Vector2.ZERO)
	for p in limite:
		q = q.expand(p)
	_caminos = AStarGrid2D.new()
	_caminos.region = Rect2i(0, 0, ceili(q.size.x / CELDA), ceili(q.size.y / CELDA))
	_caminos.cell_size = Vector2.ONE * CELDA
	_caminos.offset = q.position + Vector2.ONE * CELDA * 0.5
	_caminos.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_caminos.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_caminos.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_caminos.update()
	_camina.clear()
	for y in range(0, _caminos.region.size.y, 24):
		_camina.append(_traza_filas.bind(y, mini(y + 24, _caminos.region.size.y)))
	for i in range(0, estorbos.size(), 9):
		_camina.append(_traza_orillas.bind(i, mini(i + 9, estorbos.size())))


## Lo que quede, ahora mismo: hace falta para trazar un rumbo
func _acaba_los_caminos() -> void:
	if _caminos == null:
		acaba_las_costas()
		_traza()
	while not _camina.is_empty():
		(_camina.pop_front() as Callable).call()


func _camina_un_poco() -> void:
	if _caminos == null:
		_traza()
	elif not _camina.is_empty():
		(_camina.pop_front() as Callable).call()
	if not _camina.is_empty():
		_obra.append(_camina_un_poco)


func _traza_filas(de_y: int, a_y: int) -> void:
	var s := _caminos.region.size
	for y in range(de_y, a_y):      # fuera de su mar: por filas, donde corta el borde
		var z := _caminos.offset.y + y * CELDA
		var xs: Array[float] = []
		for i in limite.size():
			var a := limite[i]
			var b := limite[(i + 1) % limite.size()]
			if (a.y > z) != (b.y > z):
				xs.append(a.x + (b.x - a.x) * (z - a.y) / (b.y - a.y))
		xs.sort()
		var desde := 0
		for i in xs.size() + 1:
			var x := ceili((xs[i] - _caminos.offset.x) / CELDA) if i < xs.size() else s.x
			if i % 2 == 0 and x > desde:
				_caminos.fill_solid_region(Rect2i(desde, y, mini(x, s.x) - desde, 1))
			desde = maxi(0, x)


func _traza_orillas(de_i: int, a_i: int) -> void:
	var s := _caminos.region.size
	for e: Dictionary in estorbos.slice(de_i, a_i):
		var r := float(e["r"]) - HOLGURA + APARTE * 1.15
		var c: Vector2 = e["c"]
		var gordas: Array[PackedVector2Array] = []
		if e["id"] != "":
			for f: PackedVector2Array in e["forma"]:
				gordas.append_array(Geometry2D.offset_polygon(f, APARTE * 1.15))
		var de := Vector2i(((c - Vector2.ONE * r - _caminos.offset) / CELDA).floor())
		var a := Vector2i(((c + Vector2.ONE * r - _caminos.offset) / CELDA).ceil())
		for y in range(maxi(0, de.y), mini(s.y - 1, a.y) + 1):
			for x in range(maxi(0, de.x), mini(s.x - 1, a.x) + 1):
				var p := _caminos.offset + Vector2(x, y) * CELDA
				var dentro := p.distance_to(c) < r if gordas.is_empty() else gordas.any(func(g: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, g))
				if dentro:
					_caminos.set_point_solid(Vector2i(x, y))


func _casilla(p: Vector2) -> Vector2i:
	return _libre_de(_caminos, p)


## La casilla libre mas cercana
static func _libre_de(m: AStarGrid2D, p: Vector2) -> Vector2i:
	var s := m.region.size
	var c := Vector2i(((p - m.offset) / m.cell_size).round()).clamp(Vector2i.ZERO, s - Vector2i.ONE)
	if not m.is_point_solid(c):
		return c
	for r in range(1, 14):
		var mejor := Vector2i(-1, -1)
		var d := INF
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != r or not m.region.has_point(q) or m.is_point_solid(q):
					continue
				var e := (m.offset + Vector2(q) * m.cell_size).distance_to(p)
				if e < d:
					d = e
					mejor = q
		if d < INF:
			return mejor
	return c


# ---------------------------------------------------------------- lo que se ve

const ISLAS_YA := 2            ## las que estan hechas antes de levantar el telon
const TRABAJA := 2500          ## microsegundos por cuadro que se dedican a lo demas

## Apunta todo lo que hay que montar, la isla mas cercana primero. De entrada, lo que se ve al zarpar; lo demas, unos milisegundos por cuadro: a quien navega le da igual que
## la ultima isla tarde un par de segundos, y no se nota ningun tiron
func prepara(cerca: Vector2, a_trozos := false) -> void:
	var ids := suyas()
	ids.sort_custom(func(a: String, b: String) -> bool: return sitio(a).distance_squared_to(cerca) < sitio(b).distance_squared_to(cerca))
	if a_trozos:      # aun no se sabe cuantos estorbos hay: se apuntan cuando se sepa
		_obra.append(func() -> void:
			var pasos := _pasos_de_islotes()
			pasos.append_array(_obra)
			_obra = pasos)
	else:
		_obra.append_array(_pasos_de_islotes())
	for k in 3:
		_obra.append(_borde.bind(k))
	var tablas := TallerMar.new()
	for id in ids:
		if Mar.hecha(id):
			_obra.append(_embarcadero.bind(id, tablas))
	_obra.append(func() -> void:
		if tablas.triangulos() > 0:
			_cuelga(self, tablas.malla(_mat)))
	for id in ids:
		var t := TallerMar.new()
		_obra.append_array(pasos_de(id, t))
		_obra.append(_pon_isla.bind(id, t))
	_obra.append(_camina_un_poco)      # lo ultimo, para tenerlo ya al elegir rumbo
	if not a_trozos:
		while not _obra.is_empty() and _alturas.size() < ISLAS_YA:
			_paso_de_obra()
	set_process(true)


func _process(_dt: float) -> void:
	var hasta := Time.get_ticks_usec() + TRABAJA
	while not _obra.is_empty() and Time.get_ticks_usec() < hasta:
		_paso_de_obra()
	if _obra.is_empty():
		set_process(false)


## Las del otro mar salen del horizonte segun se acerca el paso, primero las cercanas, y al alejarse se hunden en el: nunca aparecen de golpe. hasta: metros a los que se ven
func asoma(p: Vector2, hasta: float) -> void:
	for id: String in _alturas:
		var n: Node3D = get_node(NodePath(id))
		var d := p.distance_to(sitio(id))
		n.visible = d < hasta
		n.position.y = -float(_alturas[id]) * smoothstep(hasta * 0.62, hasta, d) if hasta < INF else 0.0


func pendientes() -> int:
	return _faltan


func _pon_isla(id: String, t: TallerMar) -> void:
	_faltan -= 1
	var c := sitio(id)
	var nodo := Node3D.new()
	nodo.name = id
	nodo.position = Vector3(c.x, 0.0, c.y)
	var m := t.malla(_mat)
	_alturas[id] = m.get_aabb().end.y
	_cuelga(nodo, m)
	add_child(nodo)


func _cuelga(donde: Node3D, malla: ArrayMesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	donde.add_child(m)
	return m


## Agua clara alrededor de una orilla: COLOR.r, 1 en tierra y 0 donde vuelve a ser mar; COLOR.g, que va encima
func _orla(t: TallerMar, f: PackedVector2Array, ancho: float) -> void:
	var fuera := _abre(f, ancho)
	var dentro := _abre(f, -2.0)
	for i in f.size():
		var j := (i + 1) % f.size()
		t.tira(Vector3(dentro[i].x, 0.0, dentro[i].y), Vector3(dentro[j].x, 0.0, dentro[j].y), Vector3(fuera[j].x, 0.0, fuera[j].y), Vector3(fuera[i].x, 0.0, fuera[i].y), Color(1, 1, 0), Color(0, 1, 0))


## El mismo contorno con cada punto llevado hacia fuera
static func _abre(f: PackedVector2Array, d: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	var n := f.size()
	for i in n:
		var t := (f[(i + 1) % n] - f[(i + n - 1) % n]).normalized()
		r.append(f[i] + Vector2(t.y, -t.x) * d)
	return r


static func isla(id: String) -> TallerMar:
	var t := TallerMar.new()
	for p in pasos_de(id, t):
		p.call()
	return t


## Lo que hay que hacer para tener esa isla en `t`, en orden y en trozos de pocos milisegundos
static func pasos_de(id: String, t: TallerMar) -> Array[Callable]:
	var f: Dictionary = CartaDatos.ISLAS[id]
	var suelos: Array[PackedVector2Array] = []
	var r: Array[Callable] = [_tierra.bind(t, id, suelos)]
	var y := alto_de(id)
	var azar := RandomNumberGenerator.new()
	if id == Islas.PRIMERA:
		azar.seed = 12
		for k in 4:
			r.append(_albada.bind(t, y, azar, k))
		return r
	azar.seed = f["semilla"]
	var puestos: Array[Vector2] = []
	for a: Array in f["adornos"]:
		r.append(_adorna.bind(t, id, suelos, y, a, azar, puestos))
	var en: Array = f["en"]
	var k: float = f["mide"] * EMBLEMA * 0.01
	var formas: Array = CartaDatos.EMBLEMAS[f["emblema"]]
	for i in range(0, formas.size(), 7):
		r.append(func() -> void:
			t.m = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(en[0], y - 1.3, en[1] * 0.6))
			t.emblema(formas.slice(i, i + 7)))
	return r


static func _tierra(t: TallerMar, id: String, suelos: Array[PackedVector2Array]) -> void:
	var f: Dictionary = CartaDatos.ISLAS[id]
	var b: Array = CartaDatos.BIOMAS[f["bioma"]]
	var tierra := TallerMar.color(b[0])
	var otra := TallerMar.color(b[1])
	var arena := TallerMar.color(b[2])
	var corte := TallerMar.color(b[3])
	var playa: float = f["playa"]
	var alto := alto_de(id) - 0.9
	for a: PackedVector2Array in contornos(id):
		if playa > 0.0:
			t.pared(_abre(a, 5.0), -1.3, a, 0.75, arena, 0.3)
			t.suelo(a, 0.75, arena)
			for q: PackedVector2Array in Geometry2D.offset_polygon(a, -playa, Geometry2D.JOIN_ROUND):
				_losa(t, q, 0.75, alto, corte, tierra, suelos)
		else:
			_losa(t, a, -1.3, alto, corte, tierra, suelos)
	for a in suelos.duplicate():
		for q: PackedVector2Array in Geometry2D.offset_polygon(a, -11.0):
			if q.size() > 2:
				t.pared(q, alto, q, alto + 0.9, otra, 0.4)
				t.suelo(q, alto + 0.9, otra)


## El emblema de Albada es un mapa visto desde arriba, asi que su silueta se hace aqui: el monte y el cuartel al norte, la villa, el puerto al oeste y los molinos y los arboles gigantes al sur
static func _albada(t: TallerMar, y: float, r: RandomNumberGenerator, parte: int) -> void:
	var pon := func(x: float, z: float, gira := 0.0) -> void: t.m = Transform3D(Basis(Vector3.UP, gira), Vector3(x, y - 0.4, z))
	if parte == 0:
		_monte_y_cuartel(t, pon)
	elif parte < 3:
		for fila: int in ([0, 1, 2] if parte == 1 else [3, 4]):
			for i in 8:
				var x := -50.0 + 15.5 * i + r.randf_range(-2.5, 2.5)
				var z := -40.0 + 17.0 * fila + r.randf_range(-2.0, 2.0)
				if absf(x) < 13.0 and absf(z) < 11.0 or x < -40.0 and fila < 3 or _estorba(Islas.PRIMERA, Vector2(x, z), 7.0):
					continue
				pon.call(x, z, (PI * 0.5 if (i + fila) % 2 else 0.0) + r.randf_range(-0.1, 0.1))
				adorno(t, "casa", r.randf_range(12.0, 17.5), Color.TRANSPARENT, r)
	else:
		_molinos_y_arboles(t, pon, r, y)
	t.m = Transform3D.IDENTITY


static func _monte_y_cuartel(t: TallerMar, pon: Callable) -> void:
	pon.call(-8.0, -88.0)
	t.torno(PackedFloat32Array([0.0, 0.0, 46.0, 14.0, 1.0, 36.0, 28.0, 0.0, 22.0, 38.0, 2.0, 9.0, 41.0, 3.0, 0.0]), 0.62, TallerMar.color(0xa4dc76), 0.0, 14)
	pon.call(38.0, -86.0)
	t.torno(PackedFloat32Array([0.0, 0.0, 28.0, 12.0, 1.0, 20.0, 21.0, 0.0, 9.0, 24.0, 0.0, 0.0]), 0.70, TallerMar.color(0x92d078), 0.0, 12)
	pon.call(0.0, -58.0)
	var muro := TallerMar.color(0xeef0f8)
	var pizarra := TallerMar.color(0x7884b0)
	t.caja(Vector3(0.0, 5.0, 0.0), Vector3(76.0, 10.0, 9.0), muro, 0.8)
	for x: float in [-36.0, 36.0]:
		t.torno(PackedFloat32Array([0.0, x, 6.0, 14.0, x, 5.6, 14.0, x, 7.0, 21.0, x, 0.0]), 1.0, pizarra if x > 0.0 else TallerMar.color(0x7a90c8), 0.8, 10)
	t.caja(Vector3(10.0, 13.0, 0.0), Vector3(8.0, 26.0, 8.0), muro, 0.8)
	t.torno(PackedFloat32Array([26.0, 10.0, 7.0, 38.0, 10.0, 0.0]), 1.0, pizarra, 0.8, 8)
	for s: float in [1.0, -1.0]:
		t.bola(Vector3(10.0, 20.0, 4.0 * s), Vector3(2.4, 2.4, 0.3), TallerMar.color(0xfff9ea))


static func _molinos_y_arboles(t: TallerMar, pon: Callable, r: RandomNumberGenerator, _y: float) -> void:
	pon.call(-79.0, -44.0, PI * 0.5)      # la goleta del puerto, en la arena: al muelle se llega libre
	velero(t, 27.0, TallerMar.color(0xfff4e8))
	for p: Array in [[-44.0, 76.0], [52.0, 74.0], [6.0, 62.0]]:
		pon.call(p[0], p[1], r.randf_range(-0.6, 0.6))
		t.torno(PackedFloat32Array([0.0, 0.0, 4.6, 15.0, 0.0, 3.0, 15.0, 0.0, 3.8, 20.0, 0.0, 0.0]), 1.0, TallerMar.color(0xfff9ea), 0.8, 9)
		for k in 4:
			var va := Vector3(cos(0.5 + PI * 0.5 * k), sin(0.5 + PI * 0.5 * k), 0.0)
			t.palo(Vector3(0.0, 15.5, 4.2) + va, Vector3(0.0, 15.5, 4.2) + va * 11.0, 0.7, TallerMar.color(0xffffff))
	for p: Array in [[-24.0, 96.0, 40.0], [24.0, 98.0, 42.0], [1.0, 110.0, 47.0]]:
		pon.call(p[0], p[1])
		var h: float = p[2]
		t.torno(PackedFloat32Array([0.0, 0.0, 4.2, 6.0, 0.0, 2.6, h * 0.7, 0.0, 2.0]), 1.0, TallerMar.color(0xdeecd8), 0.6, 8)
		for q: Array in [[-0.22, 0.66, 0.05, 0.22], [0.22, 0.68, -0.04, 0.22], [0.0, 0.84, 0.0, 0.29]]:
			t.bola(Vector3(q[0], q[1], q[2]) * h, Vector3(1.0, 0.86, 1.0) * float(q[3]) * h, TallerMar.color(0xb2e6a4), true)
	for i in 6:
		pon.call(-34.0 + 13.0 * i, 80.0 + 3.0 * (i % 2))
		t.caja(Vector3(0.0, 0.7, 0.0), Vector3(11.0, 0.5, 8.0), TallerMar.color([0xfcdc82, 0x8ed080, 0xfac496, 0xace2c2, 0xaaba68, 0xfcdc82][i]), 0.6)


static func _losa(t: TallerMar, q: PackedVector2Array, y0: float, y1: float, corte: Color, tierra: Color, suelos: Array[PackedVector2Array]) -> void:
	if q.size() < 3:
		return
	t.pared(q, y0, _abre(q, -1.6), y1, corte, 0.7)
	t.suelo(_abre(q, -1.6), y1, tierra)
	suelos.append(q)


## Si eso queda delante o detras del muelle de una isla hecha: ahi estan el barco y la camara al zarpar
static func _estorba(id: String, p: Vector2, r: float) -> bool:
	if not Mar.hecha(id):
		return false
	var f := Mar._ficha(id)
	var muelle: Vector3 = f["muelle"]
	var mira: float = f["mira"]
	var va := Vector2(sin(mira), cos(mira))
	var m := Vector2(muelle.x, muelle.z)
	return Geometry2D.get_closest_point_to_segment(p, m - va * 34.0, m + va * 60.0).distance_to(p) < r + 9.0


## Un grupo de arboles, casas o rocas repartido por la isla, sin pisar el emblema ni lo ya puesto
static func _adorna(t: TallerMar, id: String, suelos: Array[PackedVector2Array], y: float, a: Array, r: RandomNumberGenerator, puestos: Array[Vector2]) -> void:
	if suelos.is_empty():
		return
	var f: Dictionary = CartaDatos.ISLAS[id]
	var en: Array = f["en"]
	var centro := Vector2(en[0], en[1] * 0.6)
	var hueco: float = f["mide"] * EMBLEMA * 0.42
	var h: float = a[2] * 0.46
	for i: int in a[1]:
		for intento in 14:
			var s: PackedVector2Array = suelos[r.randi() % suelos.size()]
			var p := s[r.randi() % s.size()].lerp(s[r.randi() % s.size()], r.randf_range(0.12, 0.88))
			if not Geometry2D.is_point_in_polygon(p, s) or p.distance_to(centro) < hueco or _estorba(id, p, h * 0.4) or puestos.any(func(o: Vector2) -> bool: return o.distance_to(p) < h * 0.75):
				continue
			puestos.append(p)
			t.m = Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, y - 0.6, p.y))
			adorno(t, a[0], h * r.randf_range(0.85, 1.15), TallerMar.color(a[3]) if a.size() > 3 else Color.TRANSPARENT, r)
			break
	t.m = Transform3D.IDENTITY


static func adorno(t: TallerMar, que: String, h: float, col: Color, r: RandomNumberGenerator) -> void:
	var de := func(otro: int) -> Color: return col if col.a > 0.0 else TallerMar.color(otro)
	match que:
		"pino":
			t.torno([0.0, 0.0, h * 0.05, h * 0.2, 0.0, h * 0.05], 1.0, TallerMar.color(0x966c5a), 0.0, 5)
			for q: Array in [[0.14, 0.27, 0.56], [0.40, 0.21, 0.78], [0.64, 0.15, 1.0]]:
				t.torno([h * q[0], 0.0, h * q[1], h * q[2], 0.0, 0.0], 1.0, de.call(0x5eaa7e), 0.3, 7)
		"arbol":
			t.torno([0.0, 0.0, h * 0.06, h * 0.45, 0.0, h * 0.04], 1.0, TallerMar.color(0xc4946c), 0.0, 5)
			for q: Array in [[0.05, 0.70, 0.0, 0.28], [-0.14, 0.52, 0.05, 0.23]]:
				t.bola(Vector3(q[0], q[1], q[2]) * h, Vector3.ONE * q[3] * h, de.call(0x8ed080))
		"palmera":
			var alto := Vector3(h * 0.14, h * 0.72, 0.0)
			t.palo(Vector3.ZERO, alto * Vector3(0.35, 0.5, 1.0), h * 0.032, TallerMar.color(0xc4946c))
			t.palo(alto * Vector3(0.35, 0.5, 1.0), alto, h * 0.026, TallerMar.color(0xc4946c))
			for i in 7:
				var va := Vector3(cos(TAU * i / 7.0), 0.0, sin(TAU * i / 7.0)) * h
				var w := va.cross(Vector3.UP) * 0.09
				var medio := alto + va * 0.22 + Vector3.UP * h * 0.07
				var fin := alto + va * 0.42 - Vector3.UP * h * 0.09
				var v: Color = de.call(0x8ed080) if i % 2 else de.call(0x5eaa7e)
				for s: float in [1.0, -1.0]:
					t.triangulo(alto, medio + w * s, medio - w * s, v)
					t.triangulo(medio - w * s, medio + w * s, fin, v)
		"casa", "molino":
			var w := h * 0.72
			var pared := TallerMar.color([0xfac8b0, 0xf6b4b0, 0xcebeec, 0xb2ded0, 0xfce8b0, 0xfaf6ec][r.randi() % 6])
			t.caja(Vector3(0.0, h * 0.26, 0.0), Vector3(w, h * 0.54, w * 1.2), pared, 0.7)
			t.tejado(h * 0.53, w * 1.18, w * 1.36, h * 0.42, de.call([0xe27e5c, 0x7082ba, 0x967ab0, 0x6cb092, 0xd66868][r.randi() % 5]))
			t.caja(Vector3(0.0, h * 0.16, w * 0.61), Vector3(w * 0.24, h * 0.32, 0.1), TallerMar.color(0x966c5a), 0.4)
		"roca":
			t.bola(Vector3(0.0, h * 0.18, 0.0), Vector3(0.52, 0.52, 0.40) * h, de.call(0xaeb2c8))
			t.bola(Vector3(h * 0.38, h * 0.08, h * 0.1), Vector3(0.26, 0.28, 0.24) * h, de.call(0xaeb2c8))
		"aguja", "cristal":
			t.torno([0.0, 0.0, h * 0.20, h * 0.55, h * 0.04, h * 0.13, h * 1.15, h * 0.12, 0.0], 0.8, de.call(0x4c426c if que == "aguja" else 0xa482d0), 0.7, 5)
		"tronco":
			t.palo(Vector3.ZERO, Vector3(0.0, h * 0.9, 0.0), h * 0.03, de.call(0xeee8ec))
			t.palo(Vector3(0.0, h * 0.45, 0.0), Vector3(h * 0.22, h * 0.75, 0.0), h * 0.02, de.call(0xeee8ec))
			t.palo(Vector3(0.0, h * 0.55, 0.0), Vector3(-h * 0.2, h * 0.92, 0.0), h * 0.02, de.call(0xeee8ec))
		"mata", "flor":
			t.bola(Vector3(0.0, h * 0.25, 0.0), Vector3(0.45, 0.42, 0.45) * h, de.call(0x5eaa7e if que == "mata" else [0xf6b8be, 0xfcdc82, 0xffffff][r.randi() % 3]))
		"poza", "era", "campo", "surco":
			var w := h * (0.9 if que != "surco" else 1.2)
			var z := h * (0.6 if que != "surco" else 0.35)
			t.caja(Vector3(0.0, 0.62, 0.0), Vector3(w, 0.4, z), de.call([0xe2d88c, 0xbece7e, 0xfcdc82][r.randi() % 3]), 0.6)


## Un velero de otros, fondeado: solo se ve de lejos
static func velero(t: TallerMar, l: float, vela: Color) -> void:
	t.torno(PackedFloat32Array([-0.02 * l, 0.0, 0.34 * l, 0.10 * l, 0.0, 0.46 * l, 0.13 * l, 0.0, 0.47 * l]), 0.30, TallerMar.color(0xc4946c), 0.7, 10)
	t.palo(Vector3(0.0, 0.1 * l, 0.0), Vector3(0.0, 1.05 * l, 0.0), 0.012 * l, TallerMar.color(0x966c5a))
	for q: Array in [[0.03, 1.0, 0.03, 0.22, 0.44, 0.24, vela], [-0.03, 0.86, -0.40, 0.24, -0.03, 0.24, TallerMar.color(0xee827a)]]:
		t.triangulo(Vector3(q[0], q[1], 0.0) * l, Vector3(q[2], q[3], 0.0) * l, Vector3(q[4], q[5], 0.05) * l, q[6])
		t.triangulo(Vector3(q[2], q[3], 0.0) * l, Vector3(q[0], q[1], 0.0) * l, Vector3(q[4], q[5], 0.05) * l, q[6])


## Una tarima con su farol donde se puede desembarcar, para que se vea a donde hay que ir
func _embarcadero(id: String, t: TallerMar) -> void:
	var a := atraque(id, Mar._ficha(id), Vector2.ZERO)
	var va: Vector2 = a[1]
	var p: Vector2 = a[0] - va * 3.2 + va.orthogonal() * 2.6      # al costado del barco
	var largo := 14.0
	for i in 40:      # hasta pisar tierra firme
		if en_tierra(p - va * (largo - 7.0)):
			break
		largo += 2.0
	t.m = Transform3D(Basis(Vector3.UP, atan2(va.x, va.y)), Vector3(p.x, 0.0, p.y))      # +Z, mar adentro
	var tabla := TallerMar.color(0xd4a478)
	for i in ceili(largo / 1.6):
		t.caja(Vector3(0.0, 1.05, 2.4 - i * 1.6), Vector3(2.3, 0.16, 1.54), tabla if i % 2 else tabla.darkened(0.06), 0.8)
		if i % 3 == 0:
			for x: float in [-1.05, 1.05]:
				t.caja(Vector3(x, 0.4, 2.2 - i * 1.6), Vector3(0.22, 2.8 if i == 0 else 2.0, 0.22), TallerMar.color(0x966c5a), 0.7)
	t.caja(Vector3(1.05, 2.9, 2.2), Vector3(0.14, 2.6, 0.14), TallerMar.color(0x966c5a), 0.5)
	t.caja(Vector3(0.75, 4.1, 2.2), Vector3(0.75, 0.12, 0.12), TallerMar.color(0x966c5a), 0.5)
	t.torno(PackedFloat32Array([3.30, 0.45, 0.0, 3.32, 0.45, 0.20, 3.80, 0.45, 0.22, 3.84, 0.45, 0.28, 4.06, 0.45, 0.04]), 1.0, TallerMar.color(0xffe896), 0.8, 8)
	# el gallardete, que se vea de lejos
	t.caja(Vector3(-1.05, 4.6, 2.2), Vector3(0.12, 7.0, 0.12), TallerMar.color(0x966c5a), 0.5)
	for s: float in [1.0, -1.0]:
		var q := [Vector3(-1.05, 8.0, 2.2), Vector3(-1.05, 6.5, 2.2), Vector3(-1.05, 6.8, 5.6), Vector3(-1.05, 7.7, 5.6)]
		if s > 0.0:
			t.cara(q[0], q[1], q[2], q[3], TallerMar.color(0xee827a), 0.7)
		else:
			t.cara(q[1], q[0], q[3], q[2], TallerMar.color(0xee827a), 0.7)


const CASILLA := 3100.0        ## los islotes van juntos por casillas de este lado: de las que no se miran no se dibuja ninguno
const ISLOTE_SE_VE := 4300.0   ## mas lejos, un islote es una mota entre la calima

## Los islotes y los veleros de otros, una malla por casilla; y la orilla de todo, en otra
func _pasos_de_islotes() -> Array[Callable]:
	var r: Array[Callable] = []
	var o := TallerMar.new()
	var medio := Vector2.ZERO
	for q in limite:
		medio += q / limite.size()
	var por := {}      # casilla -> los suyos
	for e in estorbos:
		var cual := Vector2i(((Vector2(e["c"]) - medio) / CASILLA).round().clampf(-1.0, 1.0)) if e["id"] == "" else Vector2i(9, 9)
		if not por.has(cual):
			por[cual] = []
		por[cual].append(e)
	for cual: Vector2i in por:
		var t := TallerMar.new()
		var suyos: Array = por[cual]
		for i in range(0, suyos.size(), 3):
			r.append(_islotes.bind(t, o, suyos.slice(i, i + 3)))
		if cual != Vector2i(9, 9):
			r.append(func() -> void:
				var m := _cuelga(self, t.malla(_mat))
				m.visibility_range_end = ISLOTE_SE_VE + m.get_aabb().size.length() * 0.5)
	r.append(func() -> void: _cuelga(self, o.malla(_mat_orilla)))
	return r


func _islotes(t: TallerMar, o: TallerMar, suyos: Array) -> void:
	var r := RandomNumberGenerator.new()
	for e: Dictionary in suyos:
		if e["id"] != "":
			for f: PackedVector2Array in e["forma"]:
				_orla(o, f, ORILLA)
			continue
		var c: Vector2 = e["c"]
		r.seed = int(c.x * 7.0 + c.y)
		var tipo: int = e["tipo"]
		if tipo == VELERO:
			t.m = Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(c.x, 0.0, c.y))
			velero(t, 15.0, TallerMar.color([0xfff9ea, 0xf8c9cf, 0xffe0a0, 0xf6b98c, 0xd9cfee, 0xf4a08a][r.randi() % 6]))
			continue
		var ancho := float(e["r"]) - HOLGURA
		var f := PackedVector2Array()
		for i in 9:
			f.append(c + Vector2.from_angle(TAU * i / 9.0) * ancho * r.randf_range(0.80, 1.0))
		var alto := 0.9 if tipo == 0 else 2.0
		t.m = Transform3D.IDENTITY
		t.pared(_abre(f, 2.0), -1.3, _abre(f, -1.2), alto, TallerMar.color(ISLOTE[tipo][1]), 0.6)
		t.suelo(_abre(f, -1.2), alto, TallerMar.color(ISLOTE[tipo][0]))
		_orla(o, f, ORILLA * 0.55)
		var que: Array = [["palmera", 1 + r.randi() % 2, 0.42], ["pino", 3, 0.36], ["roca", 2, 0.34], ["arbol", 1 + r.randi() % 2, 0.38], ["aguja", 3, 0.44], ["tronco", 1, 0.42]][tipo]
		for i: int in que[1]:
			var p := c + Vector2.from_angle(r.randf() * TAU) * ancho * r.randf_range(0.05, 0.45)
			t.m = Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, alto - 0.2, p.y))
			adorno(t, que[0], ancho * 2.0 * que[2] * r.randf_range(0.85, 1.15), [Color.TRANSPARENT, Color.TRANSPARENT, TallerMar.color(0xd69676), TallerMar.color(0xe26852), TallerMar.color(0x605488), Color.TRANSPARENT][tipo], r)


## Donde se acaba su mar: el agua se aclara hasta La Somera, que no se navega
func _borde(k: int) -> void:
	var p := poligono(CartaDatos.ZONAS[zona]["poligono"])
	if Geometry2D.is_polygon_clockwise(p):      # que de la vuelta como las islas, y hacia fuera sea hacia fuera
		p.reverse()
	var o := TallerMar.new()
	var anchos := [-SOMERA * 1.6, 0.0, 260.0, 4200.0]
	var tonos := [0.0, 0.50, 0.70, 0.70]
	var c := Vector2.ZERO
	for q in p:
		c += q / p.size()
	for i in p.size():
		var j := (i + 1) % p.size()
		if paso != null and Bisagra.es_lomo(p[i]) and Bisagra.es_lomo(p[j]):
			continue      # la frontera con el otro mar la pone Bisagra
		var v := func(n: int, w: float) -> Vector3:
			var q := p[n] + (p[n] - c).normalized() * w
			return Vector3(q.x, 0.0, q.y)
		o.tira(v.call(i, anchos[k]), v.call(j, anchos[k]), v.call(j, anchos[k + 1]), v.call(i, anchos[k + 1]), Color(tonos[k], 1, 0), Color(tonos[k + 1], 1, 0))
	_cuelga(self, o.malla(_mat_orilla))
