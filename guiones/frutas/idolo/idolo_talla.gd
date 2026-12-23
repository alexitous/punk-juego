class_name IdoloTalla
extends RefCounted
## Talla piezas de basalto por codigo: bloques de caras planas con los cantos comidos, remates de oro y vetas de lava, todo en una sola
## malla que lleva dentro su contorno de tinta (las mismas caras del reves). Cada bloque sabe de que dedo y de que falange es, y el
## sombreador idolo_piedra lo dobla por su articulacion: una mano entera, o la mascara, se dibuja de una vez.
## COLOR: r materia, a 0 en las caras del contorno. UV: dedo (0 indice .. 3 menique, 4 pulgar, -1 fijo, 5 parpado, 6 mandibula) y falange.
## CUSTOM0: hacia donde crece el contorno y tono de la cara. CUSTOM1: articulaciones (x, y0, y1, y2). CUSTOM2: centro del bloque y azar.

const PIEDRA := 0.0
const HONDO := 0.25            ## hueco en sombra
const ORO := 0.5
const LAVA := 1.0

var lado := 1.0                ## -1: todo sale en espejo (la mano izquierda)
var donde := Transform3D()     ## colocacion de lo siguiente que se talle
var _dedo := -1.0
var _falange := 0.0
var _juntas := Vector4.ZERO
var _azar := RandomNumberGenerator.new()
var _centro := Vector3.ZERO    ## del ultimo bloque: las vetas se rompen con el
var _suerte := 0.0

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _k0 := PackedFloat32Array()
var _k1 := PackedFloat32Array()
var _k2 := PackedFloat32Array()


func _init(lado_ := 1.0, semilla := 7) -> void:
	lado = lado_
	_azar.seed = semilla


## Lo siguiente pertenece a ese dedo y esa falange (0: no se dobla). juntas: x del dedo y altura de sus tres articulaciones
func hueso(dedo := -1, falange := 0, juntas := Vector4.ZERO) -> IdoloTalla:
	_dedo = dedo
	_falange = falange
	_juntas = juntas
	return self


## Seccion rectangular con las cuatro esquinas comidas, en el plano horizontal. cae: metros que baja por cada metro hacia -X
static func aro(ancho: float, fondo: float, y: float, chaflan := 0.06, x := 0.0, z := 0.0, cae := 0.0) -> PackedVector3Array:
	var a := ancho * 0.5
	var b := fondo * 0.5
	var c := minf(chaflan, minf(a, b) * 0.9)
	var r := PackedVector3Array()
	for p: Vector2 in [Vector2(a, b - c), Vector2(a - c, b), Vector2(c - a, b), Vector2(-a, b - c), Vector2(-a, c - b), Vector2(c - a, -b), Vector2(a - c, -b), Vector2(a, c - b)]:
		r.append(Vector3(x + p.x, y + p.x * cae, z + p.y))
	return r


## Seccion de falange: solo lleva comidas las dos esquinas del dorso (-Z)
static func teja(ancho: float, fondo: float, y: float, chaflan := 0.05, x := 0.0, z := 0.0) -> PackedVector3Array:
	var a := ancho * 0.5
	var b := fondo * 0.5
	var c := minf(chaflan, minf(a, b) * 0.9)
	var r := PackedVector3Array()
	for p: Vector2 in [Vector2(a, b), Vector2(-a, b), Vector2(-a, c - b), Vector2(c - a, -b), Vector2(a - c, -b), Vector2(a, c - b)]:
		r.append(Vector3(x + p.x, y, z + p.y))
	return r


## Seccion cuadrada: para lo que casi no se ve
static func cuadro(ancho: float, fondo: float, y: float, x := 0.0, z := 0.0) -> PackedVector3Array:
	var a := ancho * 0.5
	var b := fondo * 0.5
	return PackedVector3Array([Vector3(x + a, y, z + b), Vector3(x - a, y, z + b), Vector3(x - a, y, z - b), Vector3(x + a, y, z - b)])


## Seccion de columna de basalto: seis lados
static func seis(radio: float, y: float, x := 0.0, z := 0.0, giro := 0.0) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 6:
		var a := giro + TAU * i / 6.0
		r.append(Vector3(x + cos(a) * radio, y, z + sin(a) * radio))
	return r


## Seccion con la forma que se quiera, en el plano XY y a esa profundidad. encoge: hacia su centro
static func plancha(silueta: PackedVector2Array, z: float, encoge := 1.0) -> PackedVector3Array:
	var m := Vector2.ZERO
	for p in silueta:
		m += p
	m /= silueta.size()
	var r := PackedVector3Array()
	for p in silueta:
		var q := m + (p - m) * encoge
		r.append(Vector3(q.x, q.y, z))
	return r


## Bloque que pasa por esas secciones, todas con el mismo numero de esquinas. tinta: con contorno. tosco: metros que se tuerce cada esquina.
## tapas: 1 solo la primera, 2 solo la ultima, 3 las dos, 0 ninguna (lo que queda escondido dentro de otro bloque no se dibuja)
func bloque(secciones: Array, materia := PIEDRA, tinta := true, tosco := 0.0, tapas := 3) -> IdoloTalla:
	var s: Array[PackedVector3Array] = []
	for c: PackedVector3Array in secciones:
		var q := c.duplicate()
		if tosco > 0.0:
			for i in q.size():
				q[i] += Vector3(_azar.randf_range(-1.0, 1.0), _azar.randf_range(-1.0, 1.0), _azar.randf_range(-1.0, 1.0)) * tosco
		s.append(q)
	var caras: Array[PackedVector3Array] = []
	if tapas & 1:
		caras.append(s[0].duplicate())
	if tapas & 2:
		caras.append(s[-1].duplicate())
	var n := s[0].size()
	for i in s.size() - 1:
		for k in n:
			var m := (k + 1) % n
			caras.append(PackedVector3Array([s[i][k], s[i][m], s[i + 1][m], s[i + 1][k]]))
	return _anade(caras, materia, tinta)


## Losa de esa silueta entre dos profundidades: la cara de delante, mas pequena, deja un bisel
func losa(silueta: PackedVector2Array, z0: float, z1: float, encoge := 0.86, materia := PIEDRA, tinta := true, canto := 0.62) -> IdoloTalla:
	var s := [plancha(silueta, z0), plancha(silueta, z1, encoge)]
	if canto > 0.0:
		s.insert(1, plancha(silueta, lerpf(z0, z1, canto)))
	return bloque(s, materia, tinta, 0.0, 2)


## Veta de lava sobre una cara: tira que se afila en las puntas, con su borde hundido. hacia: normal de la cara
func veta(puntos: PackedVector3Array, ancho: float, hacia: Vector3, borde := true) -> IdoloTalla:
	for capa in (2 if borde else 1):
		var fuera := capa == 0 and borde
		var k := ancho * (0.5 if not fuera else 0.5 + 0.024 / maxf(ancho, 0.02))
		var alza := hacia.normalized() * (0.007 if fuera else 0.014)
		for i in puntos.size() - 1:
			var o := (puntos[i + 1] - puntos[i]).cross(hacia).normalized()
			var a := o * k * (0.12 if i == 0 else 1.0)
			var b := o * k * (0.0 if i == puntos.size() - 2 else 1.0)
			_cara(PackedVector3Array([puntos[i] - a + alza, puntos[i] + a + alza, puntos[i + 1] + b + alza, puntos[i + 1] - b + alza]), hacia, HONDO if fuera else LAVA)
	return self


## Una cara suelta, sin contorno
func _cara(c: PackedVector3Array, hacia: Vector3, materia: float) -> void:
	var q := _coloca(c)
	var h := (donde.basis * hacia) * Vector3(lado, 1.0, 1.0)
	if (q[1] - q[0]).cross(q[2] - q[0]).dot(h) < 0.0:
		q.reverse()
	_emite(q, h.normalized(), materia, [], 0.0)


func _coloca(c: PackedVector3Array) -> PackedVector3Array:
	var q := PackedVector3Array()
	for p in c:
		var d := donde * p
		q.append(Vector3(d.x * lado, d.y, d.z))
	return q


func _anade(caras: Array[PackedVector3Array], materia: float, tinta: bool) -> IdoloTalla:
	var centro := Vector3.ZERO
	var cuantos := 0
	for i in caras.size():
		caras[i] = _coloca(caras[i])
		for p in caras[i]:
			centro += p
			cuantos += 1
	centro /= maxi(1, cuantos)
	_centro = centro
	_suerte = _azar.randf()
	var hacia := {}     # esquina -> suma de las normales de sus caras: por ahi crece el contorno
	var normales := PackedVector3Array()
	for c in caras:
		var n := _normal(c)
		var medio := Vector3.ZERO
		for p in c:
			medio += p
		if n.dot(medio / c.size() - centro) < 0.0:   # el bloque es convexo: todas miran hacia fuera
			c.reverse()
			n = -n
		normales.append(n)
		for p in c:
			var id := Vector3i((p * 4000.0).round())
			hacia[id] = hacia.get(id, Vector3.ZERO) + n
	for f in caras.size():
		var c := caras[f]
		var bordes := []
		if tinta:
			for p in c:
				bordes.append((hacia[Vector3i((p * 4000.0).round())] as Vector3).normalized())
		_emite(c, normales[f], materia, bordes, _azar.randf_range(-0.10, 0.10))
	return self


## Aunque la cara este un poco alabeada: la media de sus dos diagonales
static func _normal(c: PackedVector3Array) -> Vector3:
	if c.size() == 3:
		return (c[1] - c[0]).cross(c[2] - c[0]).normalized()
	var n := Vector3.ZERO
	for i in c.size():
		var p := c[i]
		var q := c[(i + 1) % c.size()]
		n += Vector3((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y))
	return n.normalized()


func _emite(c: PackedVector3Array, n: Vector3, materia: float, bordes: Array, tono: float) -> void:
	for t in range(1, c.size() - 1):
		for i: int in [0, t + 1, t]:       # en el sentido de las agujas, vista desde fuera
			_punto(c[i], n, Color(materia, 0.0, 0.0, 1.0), n, tono)
		if not bordes.is_empty():
			for i: int in [0, t, t + 1]:   # la misma del reves: contorno
				_punto(c[i], n, Color(materia, 0.0, 0.0, 0.0), bordes[i], tono)


func _punto(p: Vector3, n: Vector3, c: Color, h: Vector3, tono: float) -> void:
	_v.append(p)
	_n.append(n)
	_c.append(c)
	_uv.append(Vector2(_dedo, _falange))
	_k0.append_array([h.x, h.y, h.z, tono])
	_k1.append_array([_juntas.x * lado, _juntas.y, _juntas.z, _juntas.w])
	_k2.append_array([_centro.x, _centro.y, _centro.z, _suerte])


func triangulos() -> int:
	return _v.size() / 3


func malla() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_CUSTOM0] = _k0
	a[Mesh.ARRAY_CUSTOM1] = _k1
	a[Mesh.ARRAY_CUSTOM2] = _k2
	var f := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (f << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	return m
