class_name Escenario
extends Node3D
## La villa: casas, suelo, cielo y pompas, y lo que el resto del juego necesita saber de sus paredes.
## Se pide siempre con `Escenario.actual`, que es null en el plano vacio de las pruebas:
##   var e := Escenario.actual
##   var c := e.corta(a, b, radio) if e else {}
## La malla, los mapas de luz y villa_datos.gd los escribe /root/punk-escenario/genera.py.

static var actual: Escenario = null

const CASILLA := 4.0          ## lado de las casillas en las que se buscan los choques
const HOLGURA := 0.42         ## hueco que se deja con las paredes al andar: el cuerpo mide 0.32
const POMPAS := 26
const DETALLE := 38.0         ## metros a los que se dejan de dibujar los adornos
const DETALLE_ALTO := 24.0    ## lo mismo cuando alguien vuela y la camara ve media villa a la vez
const OJO := 0.20             ## radio de la camara
const OJO_ANCHO := 0.55       ## con este nota las esquinas antes de llegar, y se acerca sin tirones
const TODO := (1 << 62) - 1   ## en VillaVistas.VE, las casillas a las que no se llega
const CAPA_PAREDES := 1       ## capa de fisica: la misma que el suelo

var _cajas: Array[PackedFloat32Array] = []       ## x, z, media anchura, medio fondo, coseno, seno, alto
var _cilindros: Array[PackedFloat32Array] = []   ## x, z, radio, alto
var _vuelos: Array[AABB] = []
var _nadie := PackedInt32Array()
var _indice := {}                                ## casilla -> numeros de caja; los cilindros, a partir de _cajas.size()
var _ruta := AStarGrid2D.new()
var _dentro := PackedByteArray()                 ## 1 si desde esa celda se llega andando a la plaza
var _rutas := {}
var _trozos: Array[MeshInstance3D] = []          ## en el orden de VillaVistas.TROZOS
var _ve := PackedInt64Array()
var mirilla := PackedVector3Array()              ## por donde se ve la villa con la camara metida en una pared (lo pone CamaraTercera); vacio, desde ella
var _mascara := 0
var _mat := ShaderMaterial.new()                 ## el de casas, torres y arboles
var _pared := Vector4.ZERO
var _pegado := Vector4.ZERO
var _piso := 0                                   ## altura de la camara, segun VillaVistas.ALTURAS
var _celdas := Vector2i(int(VillaDatos.SUELO[2] / VillaDatos.CELDA), int(VillaDatos.SUELO[3] / VillaDatos.CELDA))


func _enter_tree() -> void:
	actual = self


func _exit_tree() -> void:
	if actual == self:
		actual = null


func _ready() -> void:
	process_physics_priority = 100   # despues de que todos se hayan movido
	_levanta()
	_pon_suelo()
	_choques()
	_caminos()
	_suelta_pompas()


# ---------------------------------------------------------------- lo que se ve

func _levanta() -> void:
	var mat := _mat
	mat.shader = load("res://sombreadores/villa.gdshader")
	mat.set_shader_parameter("capas", load("res://escenario/capas.png"))
	mat.set_shader_parameter("luz", load("res://escenario/luz.png"))
	var villa: Node3D = load("res://escenario/villa.glb").instantiate()
	add_child(villa)
	for n in villa.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if m.name.ends_with("_d"):
			m.visibility_range_end = DETALLE
	for t: String in VillaVistas.TROZOS:
		_trozos.append(villa.find_child(t, true, false) as MeshInstance3D)
	_ve = Marshalls.base64_to_raw(VillaVistas.VE).decompress(VillaVistas.ANCHO * VillaVistas.FONDO * VillaVistas.ALTURAS.size() * 8, FileAccess.COMPRESSION_DEFLATE).to_int64_array()


## Apaga los trozos que tapan otras casas desde donde esta la camara
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var piso := 0
	while piso < VillaVistas.ALTURAS.size() and p.y >= VillaVistas.ALTURAS[piso]:
		piso += 1
	var ve := 0
	if piso < VillaVistas.ALTURAS.size():
		if mirilla.is_empty():
			ve = _ve_desde(p, piso)
		else:
			# metida en una pared: lo que se ve por los sitios de la calle a los que da. Los que caen dentro de otra casa no saben nada
			for q in mirilla:
				var suyo := _ve_desde(q, piso)
				ve |= suyo if suyo != TODO else 0
	if ve == 0:
		ve = TODO
	if ve == _mascara and piso == _piso:
		return
	_mascara = ve
	if (piso > 1) != (_piso > 1):
		for m in _trozos:
			if m.visibility_range_end > 0.0:
				m.visibility_range_end = DETALLE_ALTO if piso > 1 else DETALLE
	_piso = piso
	for i in _trozos.size():
		_trozos[i].visible = (ve >> i) & 1 == 1


## Aplasta contra esa pared los marcos y zocalos que la camara, metida en ella, veria por detras. `c` como lo da `corta`; cuanto, de 0 a 1
func aplasta(c: Dictionary, cuanto: float) -> void:
	if c.is_empty() or cuanto <= 0.0:
		if _pegado.w > 0.0:
			_pegado.w = 0.0
			_mat.set_shader_parameter("pegado", _pegado)
		return
	var p: Vector3 = c["punto"]
	var n: Vector3 = c["normal"]
	var plano := Vector4(n.x, n.y, n.z, n.dot(p))
	if plano.distance_to(_pared) > 0.002:
		_pared = plano
		_mat.set_shader_parameter("pared", plano)
	if absf(_pegado.w - cuanto) > 0.02 or p.distance_to(Vector3(_pegado.x, _pegado.y, _pegado.z)) > 0.5:
		_pegado = Vector4(p.x, p.y, p.z, cuanto)
		_mat.set_shader_parameter("pegado", _pegado)


## Trozos que se ven desde la casilla de ese sitio, un bit por trozo; TODO si no se ha calculado
func _ve_desde(p: Vector3, piso: int) -> int:
	var x := floori((p.x - VillaDatos.SUELO[0]) / VillaVistas.LADO)
	var z := floori((p.z - VillaDatos.SUELO[1]) / VillaVistas.LADO)
	if x < 0 or z < 0 or x >= VillaVistas.ANCHO or z >= VillaVistas.FONDO:
		return TODO
	return _ve[(piso * VillaVistas.FONDO + z) * VillaVistas.ANCHO + x]


func _pon_suelo() -> void:
	var malla := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(150.0, 260.0)
	malla.mesh = plano
	malla.position = Vector3(0.0, 0.0, -20.0)
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_suelo.gdshader")
	for t: String in ["adoquin", "hierba"]:
		mat.set_shader_parameter(t, load("res://escenario/%s.png" % t))
	mat.set_shader_parameter("luz", load("res://escenario/suelo_luz.png"))
	mat.set_shader_parameter("zona", Vector4(VillaDatos.SUELO[0], VillaDatos.SUELO[1], VillaDatos.SUELO[2], VillaDatos.SUELO[3]))
	malla.material_override = mat
	add_child(malla)


## Pompas de jabon por la arboleda y alguna que se escapa a la plaza. Las mueve el sombreador
func _suelta_pompas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 12
	var sitios: Array[Vector3] = []
	while sitios.size() < POMPAS:
		var p := Vector3(azar.randf_range(-16.0, 16.0), -0.6, azar.randf_range(21.0, 54.0) if sitios.size() < POMPAS - 4 else azar.randf_range(6.0, 18.0))
		if libre(p, 1.2):
			sitios.append(p)
	if sitios.is_empty():
		return
	var pompas := _pompas(sitios, azar)
	pompas.custom_aabb = AABB(Vector3(-18.0, -1.0, 4.0), Vector3(36.0, 11.0, 52.0))
	add_child(pompas)


func _pompas(sitios: Array[Vector3], azar: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * azar.randf_range(0.28, 0.95)), sitios[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_pompa.gdshader")
	n.material_override = mat
	return n


## Lo que no se ve al empezar, dibujado una vez en la carga para que no de un tiron al llegar
func muestra(padre: Node3D) -> void:
	var p := _pompas([Vector3.ZERO] as Array[Vector3], RandomNumberGenerator.new())
	padre.add_child(p)


## Material del cielo, para el entorno de la escena
static func cielo() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://sombreadores/villa_cielo.gdshader")
	mat.set_shader_parameter("fondo", load("res://escenario/fondo.png"))
	return mat


# ---------------------------------------------------------------- choques

func _choques() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = CAPA_PAREDES
	cuerpo.collision_mask = 0
	add_child(cuerpo)
	for c: Array in VillaDatos.CAJAS:
		_cajas.append(PackedFloat32Array([c[0], c[1], c[2], c[3], cos(c[4]), sin(c[4]), c[5]]))
		var f := BoxShape3D.new()
		f.size = Vector3(c[2] * 2.0, c[5] + 1.0, c[3] * 2.0)
		_forma(cuerpo, f, Transform3D(Basis(Vector3.UP, c[4]), Vector3(c[0], (c[5] - 1.0) * 0.5, c[1])))
		var ancho := absf(c[2] * cos(c[4])) + absf(c[3] * sin(c[4]))
		var fondo := absf(c[2] * sin(c[4])) + absf(c[3] * cos(c[4]))
		_apunta(_cajas.size() - 1, Rect2(c[0] - ancho, c[1] - fondo, ancho * 2.0, fondo * 2.0))
	for c: Array in VillaDatos.CILINDROS:
		_cilindros.append(PackedFloat32Array(c))
		var f := CylinderShape3D.new()
		f.radius = c[2]
		f.height = c[3] + 1.0
		_forma(cuerpo, f, Transform3D(Basis.IDENTITY, Vector3(c[0], (c[3] - 1.0) * 0.5, c[1])))
		_apunta(_cajas.size() + _cilindros.size() - 1, Rect2(c[0] - c[2], c[1] - c[2], c[2] * 2.0, c[2] * 2.0))
	var m := Muralla.new()
	m.name = "Muralla"
	m.casa = self
	add_child(m)
	for v: Array in VillaDatos.VUELOS:
		_vuelos.append(AABB(Vector3(v[0] - v[2], v[4], v[1] - v[3]), Vector3(v[2] * 2.0, v[5] - v[4], v[3] * 2.0)).grow(OJO * 0.7))


func _forma(cuerpo: StaticBody3D, f: Shape3D, donde: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = f
	c.transform = donde
	cuerpo.add_child(c)


func _apunta(i: int, r: Rect2) -> void:
	for x in range(floori(r.position.x / CASILLA), floori(r.end.x / CASILLA) + 1):
		for z in range(floori(r.position.y / CASILLA), floori(r.end.y / CASILLA) + 1):
			var k := Vector2i(x, z)
			if not _indice.has(k):
				_indice[k] = PackedInt32Array()
			_indice[k].append(i)


## Numeros de los obstaculos que hay en ese rectangulo, sin repetir
func _cercanos(x0: float, z0: float, x1: float, z1: float) -> PackedInt32Array:
	var c0 := floori(x0 / CASILLA)
	var c1 := floori(x1 / CASILLA)
	var f0 := floori(z0 / CASILLA)
	var f1 := floori(z1 / CASILLA)
	if c0 == c1 and f0 == f1:   # lo normal en un disparo: lo que avanza en un paso cabe en una casilla
		return _indice.get(Vector2i(c0, f0), _nadie)
	var vistos := PackedInt32Array()
	for x in range(c0, c1 + 1):
		for z in range(f0, f1 + 1):
			for i: int in _indice.get(Vector2i(x, z), _nadie):
				if not vistos.has(i):
					vistos.append(i)
	return vistos


## Primer punto en que algo de ese radio que va de `a` a `b` toca una pared: {} o {"punto", "normal"}, como en Barrera.corta.
## `punto` esta en la pared; el centro de lo que choca queda en punto + normal * radio. Lo que sale de pegado a una pared no choca con ella
func corta(a: Vector3, b: Vector3, radio: float) -> Dictionary:
	var c := _choque(a, b, radio)
	if c.w > 1.0:
		return {}
	var n := Vector3(c.x, c.y, c.z)
	return {"punto": a.lerp(b, c.w) - n * radio, "normal": n}


## Hay una pared entre esos dos puntos
func tapa(a: Vector3, b: Vector3, radio := 0.1) -> bool:
	return _choque(a, b, radio).w <= 1.0


## Normal en xyz y, en w, la parte del tramo recorrida hasta tocar (2 si no toca nada)
func _choque(a: Vector3, b: Vector3, radio: float) -> Vector4:
	var mejor := Vector4(0.0, 0.0, 0.0, 2.0)
	for i: int in _cercanos(minf(a.x, b.x) - radio, minf(a.z, b.z) - radio, maxf(a.x, b.x) + radio, maxf(a.z, b.z) + radio):
		var c := _con_caja(_cajas[i], a, b, radio) if i < _cajas.size() else _con_cilindro(_cilindros[i - _cajas.size()], a, b, radio)
		if c.w < mejor.w:
			mejor = c
	return mejor


func _con_caja(c: PackedFloat32Array, a: Vector3, b: Vector3, radio: float) -> Vector4:
	var nada := Vector4(0.0, 0.0, 0.0, 2.0)
	# en los ejes de la caja: x a lo ancho, z a lo hondo
	var dx := a.x - c[0]
	var dz := a.z - c[1]
	var p := Vector3(dx * c[4] - dz * c[5], a.y, dx * c[5] + dz * c[4])
	dx = b.x - a.x
	dz = b.z - a.z
	var d := Vector3(dx * c[4] - dz * c[5], b.y - a.y, dx * c[5] + dz * c[4])
	var fuera := Vector3(signf(p.x) * maxf(absf(p.x) - c[2], 0.0), maxf(p.y - c[6], 0.0), signf(p.z) * maxf(absf(p.z) - c[3], 0.0))
	var n := Vector3.ZERO
	var t := 0.0
	if fuera == Vector3.ZERO:   # el centro ya esta dentro: por la cara mas cercana
		n = Vector3(signf(p.x), 0.0, 0.0) if c[2] - absf(p.x) < c[3] - absf(p.z) else Vector3(0.0, 0.0, signf(p.z))
		if d.dot(n) > 0.0:      # lo que estalla en la pared tambien da a los de fuera
			return nada
	elif fuera.length_squared() < radio * radio:
		n = fuera.normalized()
		if d.dot(n) >= 0.0:
			return nada
	else:
		var sale := 1.0
		for e in 3:
			var tope: float = [c[2], c[6], c[3]][e] + radio
			var bajo := -INF if e == 1 else -tope
			if absf(d[e]) < 1e-7:
				if p[e] > tope or p[e] < bajo:
					return nada
				continue
			var t0 := ((bajo if d[e] > 0.0 else tope) - p[e]) / d[e]
			var t1 := ((tope if d[e] > 0.0 else bajo) - p[e]) / d[e]
			if t0 > t:
				t = t0
				n = Vector3.ZERO
				n[e] = -signf(d[e])
			sale = minf(sale, t1)
			if t > sale:
				return nada
		# en los cantos lo que choca es redondo: avanza a saltos de lo que falta para tocar
		var q := p + d * t
		if int(absf(q.x) > c[2] + 0.001) + int(absf(q.z) > c[3] + 0.001) + int(q.y > c[6] + 0.001) > 1:
			var largo := d.length()
			var s := t * largo
			n = Vector3.ZERO
			while s <= sale * largo:
				q = p + d * (s / largo)
				fuera = Vector3(signf(q.x) * maxf(absf(q.x) - c[2], 0.0), maxf(q.y - c[6], 0.0), signf(q.z) * maxf(absf(q.z) - c[3], 0.0))
				var falta := fuera.length() - radio
				if falta < 0.004:
					n = fuera.normalized()
					t = s / largo
					break
				s += maxf(falta, 0.01)
			if n == Vector3.ZERO:
				return nada
	return Vector4(n.x * c[4] + n.z * c[5], n.y, n.z * c[4] - n.x * c[5], t)


## Normal en xy y parte del tramo en z (2 si no lo toca) contra un circulo en el origen
func _con_circulo(p: Vector2, d: Vector2, r: float) -> Vector3:
	var aa := d.length_squared()
	var bb := p.dot(d)
	var cc := p.length_squared() - r * r
	if cc <= 0.0:
		return Vector3(2.0, 0.0, 2.0) if bb >= 0.0 else Vector3(p.normalized().x, p.normalized().y, 0.0)
	var k := bb * bb - aa * cc
	if aa < 1e-12 or k < 0.0 or bb >= 0.0:
		return Vector3(0.0, 0.0, 2.0)
	var t := (-bb - sqrt(k)) / aa
	var n := (p + d * t).normalized()
	return Vector3(n.x, n.y, t)


func _con_cilindro(c: PackedFloat32Array, a: Vector3, b: Vector3, radio: float) -> Vector4:
	var nada := Vector4(0.0, 0.0, 0.0, 2.0)
	var p := Vector2(a.x - c[0], a.z - c[1])
	var d := Vector2(b.x - a.x, b.z - a.z)
	if p.length() < c[2] and a.y < c[3]:
		var m := p.normalized() if p.length() > 0.001 else Vector2.RIGHT
		return nada if d.dot(m) > 0.0 else Vector4(m.x, 0.0, m.y, 0.0)
	var r := _con_circulo(p, d, c[2] + radio)
	if r.z <= 1.0:
		var largo := a.distance_to(b)
		var s := r.z * largo
		while s <= largo:   # el canto de arriba tambien es redondo
			var q := p + d * (s / largo)
			var y := a.y + (b.y - a.y) * s / largo
			var fuera := Vector2(q.length() - c[2], maxf(y - c[3], 0.0))
			if fuera.y == 0.0 or fuera.max(Vector2.ZERO).length() < radio + 0.004:
				var m := q.normalized() * maxf(fuera.x, 0.0)
				var n := Vector3(m.x, fuera.y, m.y).normalized() if m != Vector2.ZERO or fuera.y > 0.0 else Vector3(q.x, 0.0, q.y).normalized()
				return Vector4(n.x, n.y, n.z, s / largo)
			if q.dot(d) > 0.0 and q.length() > c[2] + radio:
				break
			s += maxf(fuera.max(Vector2.ZERO).length() - radio, 0.01)
		return nada
	# por arriba: cae sobre la tapa
	if a.y > c[3] + radio and b.y < c[3] + radio:
		var t := (c[3] + radio - a.y) / (b.y - a.y)
		if (p + d * t).length() < c[2] + radio:
			return Vector4(0.0, 1.0, 0.0, t)
	return nada


## Distancia en el suelo hasta el obstaculo mas cercano, negativa dentro. Mira solo a `hasta` metros
func _despejado(p: Vector3, hasta: float) -> float:
	var falta := hasta
	for i: int in _cercanos(p.x - hasta, p.z - hasta, p.x + hasta, p.z + hasta):
		if i < _cajas.size():
			var c := _cajas[i]
			var dx := p.x - c[0]
			var dz := p.z - c[1]
			var q := Vector2(absf(dx * c[4] - dz * c[5]) - c[2], absf(dx * c[5] + dz * c[4]) - c[3])
			falta = minf(falta, q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0))
		else:
			var c := _cilindros[i - _cajas.size()]
			falta = minf(falta, Vector2(p.x - c[0], p.z - c[1]).length() - c[2])
	return falta


## Ahi cabe alguien de ese radio: ni toca una pared ni esta fuera de la villa
func libre(p: Vector3, radio: float) -> bool:
	var k := _celda(p)
	if k.x < 0 or k.y < 0 or k.x >= _celdas.x or k.y >= _celdas.y or _dentro[k.y * _celdas.x + k.x] == 0:
		return false
	return _despejado(p, radio + 0.01) >= radio


## El sitio libre mas cercano a ese punto, a su misma altura
func sitio_libre(p: Vector3, radio: float) -> Vector3:
	if libre(p, radio):
		return p
	var r := 0.0
	while r < 60.0:
		r += 0.12 if r < 3.0 else 0.4
		var n := clampi(int(TAU * r / 0.25), 12, 90)
		var mejor := p
		var hueco := -1.0
		for i in n:
			var a := TAU * i / n
			var q := p + Vector3(sin(a), 0.0, cos(a)) * r
			if libre(q, radio):
				var h := _despejado(q, radio + 0.6)
				if h > hueco:
					hueco = h
					mejor = q
		if hueco >= 0.0:
			return mejor
	return Vector3(0.0, p.y, 0.0)


## Alguien puede acabar dentro de una casa (lo arrastran, lo empuja una barrera, vuelve atras en el tiempo): sale por donde este mas cerca
func _physics_process(_dt: float) -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var l := n as Luchador
		var cabe := l.radio * 0.8   # algo menos que el cuerpo: rozar una pared no cuenta
		if not libre(l.global_position, cabe):
			l.global_position = sitio_libre(l.global_position, l.radio)


# ---------------------------------------------------------------- caminos

func _celda(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - VillaDatos.SUELO[0]) / VillaDatos.CELDA), floori((p.z - VillaDatos.SUELO[1]) / VillaDatos.CELDA))


func _caminos() -> void:
	_dentro = Marshalls.base64_to_raw(VillaDatos.DENTRO).decompress(_celdas.x * _celdas.y, FileAccess.COMPRESSION_DEFLATE)
	var anda := Marshalls.base64_to_raw(VillaDatos.ANDA).decompress(_celdas.x * _celdas.y, FileAccess.COMPRESSION_DEFLATE)
	_ruta.region = Rect2i(Vector2i.ZERO, _celdas)
	_ruta.cell_size = Vector2.ONE * VillaDatos.CELDA
	_ruta.offset = Vector2(VillaDatos.SUELO[0], VillaDatos.SUELO[1]) + Vector2.ONE * VillaDatos.CELDA * 0.5
	_ruta.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_ruta.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_ruta.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_ruta.update()
	for z in _celdas.y:
		for x in _celdas.x:
			if anda[z * _celdas.x + x] == 0:
				_ruta.set_point_solid(Vector2i(x, z))


## Celda por la que se puede andar mas cercana a ese punto
func _celda_libre(p: Vector3) -> Vector2i:
	var k := _celda(p).clamp(Vector2i.ZERO, _celdas - Vector2i.ONE)
	for r in 12:
		var mejor := Vector2i(-1, -1)
		var lejos := INF
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var q := k + Vector2i(x, z)
				if _ruta.is_in_boundsv(q) and not _ruta.is_point_solid(q):
					var d := _ruta.get_point_position(q).distance_squared_to(Vector2(p.x, p.z))
					if d < lejos:
						lejos = d
						mejor = q
		if mejor.x >= 0:
			return mejor
	return Vector2i(-1, -1)


## Punto hacia el que hay que andar en linea recta para llegar de `desde` a `hasta` rodeando las paredes.
## Es `hasta` si no hay nada en medio; si no, la siguiente esquina
func camino(desde: Vector3, hasta: Vector3) -> Vector3:
	var alto := Vector3.UP * 0.5
	if not tapa(desde + alto, hasta + alto, HOLGURA):
		return hasta
	var a := _celda_libre(desde)
	var b := _celda_libre(hasta)
	if a.x < 0 or b.x < 0:
		return hasta
	var clave := Vector4i(a.x, a.y, b.x, b.y)
	if not _rutas.has(clave):
		if _rutas.size() > 400:
			_rutas.clear()
		_rutas[clave] = _ruta.get_point_path(a, b)
	var r: PackedVector2Array = _rutas[clave]
	if r.size() < 2:
		return hasta
	# la mas lejana a la que se llega en linea recta
	for i in range(mini(r.size() - 1, 26), 1, -1):
		var p := Vector3(r[i].x, desde.y, r[i].y)
		if not tapa(desde + alto, p + alto, HOLGURA):
			return p
	return Vector3(r[1].x, desde.y, r[1].y)


# ---------------------------------------------------------------- camara

## Metros que puede alejarse la camara desde `foco` hacia `pos` sin meterse en una pared ni en un toldo.
## x: lo que cabe de verdad; y: lo que conviene, que empieza a acortarse antes de que una esquina se cruce
func vista(foco: Vector3, pos: Vector3) -> Vector2:
	var largo := foco.distance_to(pos)
	var duro := minf(1.0, _choque(foco, pos, OJO).w)
	for v in _vuelos:
		if v.has_point(foco):
			continue
		var q: Variant = v.intersects_segment(foco, pos)
		if q != null:
			duro = minf(duro, foco.distance_to(q) / maxf(largo, 0.001))
	var ancho := minf(duro, _choque(foco, pos, OJO_ANCHO).w)
	return Vector2(duro, maxf(ancho, minf(duro, 0.35))) * largo
