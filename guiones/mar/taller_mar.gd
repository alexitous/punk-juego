class_name TallerMar
extends RefCounted
## Monta por codigo mallas de dibujo plano para sombreadores/mar_pieza.gdshader: caras con su linea, torneados, macizos, bolas y palos. Con ella salen del contorno
## y del emblema de CartaDatos las islas que se ven desde el barco. Una malla, un material: un dibujo por isla.

const LADOS := 10              ## de un torneado

var m := Transform3D.IDENTITY  ## donde cae lo que se ponga desde ahora

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _l := PackedVector2Array()
static var _circulos := {}
static var _bola: Array[PackedVector3Array] = []


static func color(h: int) -> Color:
	return Color.hex((h << 8) | 0xff)


## El tono de la sombra del mapa: mas oscuro y hacia el violeta
static func oscuro(c: Color, cuanto := 0.17) -> Color:
	return (c * 0.86).lerp(Color(0.29, 0.24, 0.52), cuanto)


func triangulos() -> int:
	return _v.size() / 3


## Las cuatro esquinas, en contra del reloj vistas desde fuera. lados: que cantos llevan linea (1 ab, 2 bc, 4 cd, 8 da)
func cara(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, linea := 0.6, lados := 15) -> void:
	a = m * a
	b = m * b
	c = m * c
	d = m * d
	var n := (c - a).cross(d - b).normalized()
	var x0 := 0.0 if lados & 8 else 0.5
	var x1 := 1.0 if lados & 2 else 0.5
	var y0 := 0.0 if lados & 1 else 0.5
	var y1 := 1.0 if lados & 4 else 0.5
	var ua := Vector2(x0, y0)
	var uc := Vector2(x1, y1)
	var f := Vector2(linea, 0.0)
	_v.append_array([a, c, b, a, d, c])
	_n.append_array([n, n, n, n, n, n])
	_c.append_array([col, col, col, col, col, col])
	_u.append_array([ua, uc, Vector2(x1, y0), ua, Vector2(x0, y1), uc])
	_l.append_array([f, f, f, f, f, f])


func triangulo(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	a = m * a
	b = m * b
	c = m * c
	var n := (b - a).cross(c - a).normalized()
	var h := Vector2(0.5, 0.5)
	_v.append_array([a, c, b])
	_n.append_array([n, n, n])
	_c.append_array([col, col, col])
	_u.append_array([h, h, h])
	_l.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## Un poligono tumbado a esa altura, visto desde arriba. pts: x, z
func suelo(pts: PackedVector2Array, y: float, col: Color) -> void:
	var q := Geometry2D.triangulate_polygon(pts)
	for i in range(0, q.size(), 3):
		var a := pts[q[i]]
		var b := pts[q[i + 1]]
		var c := pts[q[i + 2]]
		if (b - a).cross(c - a) > 0.0:      # con z hacia abajo, en contra del reloj visto desde arriba es negativo
			var o := b
			b = c
			c = o
		triangulo(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), col)


## La pared que va de un contorno al otro, punto a punto. Los contornos dan la vuelta como en CartaDatos (area positiva)
func pared(abajo: PackedVector2Array, y0: float, arriba: PackedVector2Array, y1: float, col: Color, linea := 0.6) -> void:
	var n := abajo.size()
	for i in n:
		var j := (i + 1) % n
		cara(Vector3(abajo[j].x, y0, abajo[j].y), Vector3(abajo[i].x, y0, abajo[i].y), Vector3(arriba[i].x, y1, arriba[i].y), Vector3(arriba[j].x, y1, arriba[j].y), col, linea, 5)


## Una tira tumbada en el agua, de un borde (a, b) al otro (d, c), con un color en cada borde. Para mar_agua.gdshader. Da la cara hacia arriba venga como venga
func tira(a: Vector3, b: Vector3, c: Vector3, d: Vector3, uno: Color, otro: Color) -> void:
	var al_reves := (b - a).cross(c - a).y > 0.0
	_v.append_array([a, c, b, a, d, c] if al_reves else [a, b, c, a, c, d])
	_c.append_array([uno, otro, uno, uno, otro, otro] if al_reves else [uno, uno, otro, uno, otro, otro])
	for i in 6:
		_n.append(Vector3.UP)
		_u.append(Vector2.ZERO)
		_l.append(Vector2.ZERO)


func caja(c: Vector3, medida: Vector3, col: Color, linea := 0.6, arriba := Color.TRANSPARENT) -> void:
	var h := medida * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x * h.x, y * h.y, z * h.z)
	cara(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), col, linea)
	cara(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), col, linea)
	cara(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), col, linea)
	cara(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), col, linea)
	cara(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), arriba if arriba.a > 0.0 else col, linea)


## Tejado a dos aguas sobre una planta de w x l, con la cumbrera a lo largo de z
func tejado(y: float, w: float, l: float, alto: float, col: Color) -> void:
	var a := w * 0.5
	var b := l * 0.5
	var e := Vector3(0.0, y + alto, 0.0)
	cara(Vector3(a, y, b), Vector3(a, y, -b), e + Vector3(0, 0, -b), e + Vector3(0, 0, b), col)
	cara(Vector3(-a, y, -b), Vector3(-a, y, b), e + Vector3(0, 0, b), e + Vector3(0, 0, -b), col)
	triangulo(Vector3(-a, y, b), Vector3(a, y, b), e + Vector3(0, 0, b), col.lightened(0.35))
	triangulo(Vector3(a, y, -b), Vector3(-a, y, -b), e + Vector3(0, 0, -b), col.lightened(0.35))


static func _circulo(lados: int) -> PackedVector2Array:
	if not _circulos.has(lados):
		var p := PackedVector2Array()
		for i in lados + 1:
			p.append(Vector2.from_angle(TAU * i / lados))
		_circulos[lados] = p
	return _circulos[lados]


## A cada altura una elipse: [y, centro x, radio x, y, centro x, radio x...]. fondo: lo que mide de delante atras, en partes de lo que mide de ancho
func torno(niveles: PackedFloat32Array, fondo: float, col: Color, linea := 0.5, lados := LADOS) -> void:
	var o := _circulo(lados)
	var gira := m.basis.orthonormalized()
	for i in range(0, niveles.size() - 3, 3):
		var y0 := niveles[i]
		var x0 := niveles[i + 1]
		var r0 := niveles[i + 2]
		var y1 := niveles[i + 3]
		var x1 := niveles[i + 4]
		var r1 := niveles[i + 5]
		if (r0 < 0.001 and r1 < 0.001) or (is_equal_approx(y0, y1) and is_equal_approx(r0, r1)):
			continue
		var cae := (r0 - r1) / maxf(absf(y1 - y0), 0.0001)
		var f := Vector2(linea, 0.0)
		var pa := m * Vector3(x0 + r0, y0, 0.0)
		var pb := m * Vector3(x1 + r1, y1, 0.0)
		var na := gira * Vector3(1.0, cae, 0.0).normalized()
		for k in range(1, lados + 1):
			var q := o[k]
			var qa := m * Vector3(x0 + q.x * r0, y0, q.y * r0 * fondo)
			var qb := m * Vector3(x1 + q.x * r1, y1, q.y * r1 * fondo)
			var nb := gira * Vector3(q.x * fondo, cae * fondo, q.y).normalized()
			_v.append_array([qa, pb, pa, qa, qb, pb])
			_n.append_array([nb, na, na, nb, nb, na])
			_c.append_array([col, col, col, col, col, col])
			_u.append_array([Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(0.5, 1.0)])
			_l.append_array([f, f, f, f, f, f])
			pa = qa
			pb = qb
			na = nb
	var u := niveles.size() - 3      # la tapa
	if niveles[u + 2] > 0.01:
		var c := Vector3(niveles[u + 1], niveles[u], 0.0)
		for k in lados:
			triangulo(c, c + Vector3(o[k + 1].x, 0.0, o[k + 1].y * fondo) * niveles[u + 2], c + Vector3(o[k].x, 0.0, o[k].y * fondo) * niveles[u + 2], col)


## Un poligono de pie (x, y) con ese medio fondo
func macizo(pts: PackedVector2Array, medio: float, col: Color, linea := 0.6) -> void:
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts.reverse()
	_placa(pts, medio, col)
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		cara(Vector3(p.x, p.y, -medio), Vector3(q.x, q.y, -medio), Vector3(q.x, q.y, medio), Vector3(p.x, p.y, medio), col, linea, 5)


## Solo las dos caras de delante y de detras: un dibujo pegado
func _placa(pts: PackedVector2Array, z: float, col: Color) -> void:
	var t := Geometry2D.triangulate_polygon(pts)
	for i in range(0, t.size(), 3):
		var a := pts[t[i]]
		var b := pts[t[i + 1]]
		var c := pts[t[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var o := b
			b = c
			c = o
		triangulo(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), col)
		triangulo(Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z), Vector3(c.x, c.y, -z), col)


func bola(c: Vector3, r: Vector3, col: Color, fina := false) -> void:
	if _bola.is_empty():
		for q: Array in [[7, 4], [10, 6]]:
			var nx: int = q[0]
			var ny: int = q[1]
			var p := PackedVector3Array()
			var f := func(a: float, b: float) -> Vector3: return Vector3(cos(a) * cos(b), sin(a), cos(a) * sin(b))
			for j in ny:
				var a0 := PI * j / ny - PI * 0.5
				var a1 := PI * (j + 1) / ny - PI * 0.5
				for i in nx:
					var b0 := TAU * i / nx
					var b1 := TAU * (i + 1) / nx
					if j > 0:
						p.append_array([f.call(a0, b0), f.call(a0, b1), f.call(a1, b1)])
					if j < ny - 1:
						p.append_array([f.call(a0, b0), f.call(a1, b1), f.call(a1, b0)])
			# en el sentido en que Godot da la cara
			for k in range(0, p.size(), 3):
				if (p[k + 1] - p[k]).cross(p[k + 2] - p[k]).dot(p[k]) > 0.0:
					var o := p[k + 1]
					p[k + 1] = p[k + 2]
					p[k + 2] = o
			_bola.append(p)
	var gira := m.basis.orthonormalized()
	for p in _bola[1 if fina else 0]:
		_v.append(m * (c + p * r))
		_n.append(gira * (p / r).normalized())
		_c.append(col)
		_u.append(Vector2(0.5, 0.5))
		_l.append(Vector2.ZERO)


## Las dos alas de una gaviota que vuela hacia -Z: la punta sube y baja mas que el codo
func alas(blanco: Color, gris: Color) -> void:
	for s: float in [1.0, -1.0]:
		var raiz := [Vector3(0.0, 0.05, -0.20), Vector3(0.0, 0.05, 0.16)]
		var codo := [Vector3(0.62 * s, 0.16, -0.30), Vector3(0.60 * s, 0.16, 0.05)]
		var punta := Vector3(1.35 * s, 0.08, 0.16)
		for q: Array in [[raiz[0], codo[0], codo[1], blanco, 0.0, 0.22, 0.22], [raiz[0], codo[1], raiz[1], blanco, 0.0, 0.22, 0.0], [codo[0], punta, codo[1], gris, 0.22, 0.62, 0.22]]:
			for cara_ in 2:
				var n := _l.size()
				if cara_ == 0:
					triangulo(q[0], q[1], q[2], q[3])
					_l[n] = Vector2(0.0, q[4])
					_l[n + 1] = Vector2(0.0, q[6])
					_l[n + 2] = Vector2(0.0, q[5])
				else:
					triangulo(q[1], q[0], q[2], q[3])
					_l[n] = Vector2(0.0, q[5])
					_l[n + 1] = Vector2(0.0, q[6])
					_l[n + 2] = Vector2(0.0, q[4])


## Un palo de seccion cuadrada, de medio grueso g
func palo(a: Vector3, b: Vector3, g: float, col: Color) -> void:
	var t := (b - a).normalized()
	var w := t.cross(Vector3.BACK if absf(t.z) < 0.8 else Vector3.UP).normalized() * g
	var h := w.cross(t).normalized() * g
	for q: Array in [[w, h], [h, -w], [-w, -h], [-h, w]]:
		var s: Vector3 = q[0] + q[1]
		var r: Vector3 = q[0] - q[1]
		if (s - r).cross(t).dot(q[0]) > 0.0:
			cara(a + r, a + s, b + s, b + r, col, 0.4, 0)
		else:
			cara(a + s, a + r, b + r, b + s, col, 0.4, 0)


## Un emblema de CartaDatos: la miniatura del mapa, con bulto. En centesimas de lo que mide
func emblema(formas: Array) -> void:
	for f: Array in formas:
		var col := color(f[1])
		var pts := PackedVector2Array()
		if f[0] in [0, 2]:
			for i in range(3, f.size(), 2):
				pts.append(Vector2(f[i], f[i + 1]))
		match int(f[0]):
			0:
				macizo(pts, f[2], col)
			1:
				torno(PackedFloat32Array(f.slice(3)), f[2] * 0.01, col, 0.6, 12)
			2:
				_placa(pts, f[2], col)
			3:
				bola(Vector3(f[3], f[4], 0.0), Vector3(f[5], f[6], f[2]), col, true)
			4:
				for i in range(3, f.size(), 3):
					bola(Vector3(f[i], f[i + 1], 0.0), Vector3.ONE * f[i + 2], col)
			5:
				for i in range(3, f.size() - 2, 2):
					palo(Vector3(f[i], f[i + 1], 0.0), Vector3(f[i + 2], f[i + 3], 0.0), f[2], col)


## Todo mira hacia arriba: siempre le da la luz
func al_sol() -> void:
	_n.fill(Vector3.UP)


func malla(material: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _u
	a[Mesh.ARRAY_TEX_UV2] = _l
	var r := ArrayMesh.new()
	if _v.size() > 0:
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		r.surface_set_material(0, material)
	return r
