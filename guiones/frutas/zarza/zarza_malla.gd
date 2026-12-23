class_name ZarzaMalla
extends RefCounted
## Construye plantas de la fruta Zarza en una sola malla: tallos que siguen una curva, espinas, hojas, flores y bulbos.
## Cada punto guarda en CUSTOM0 de donde brota (xyz) y cuando (w, de 0 a 1): el sombreador la hace crecer con un solo numero.
## ZarzaMalla.new().tallo(ZarzaMalla.curva([...]), 0.09, 0.03).flor(...).malla()
##
## Para un tallo flexible (ZarzaPlanta.dobla), `recto()`: los puntos se guardan respecto al eje y w es la parte del largo.

const TALLO := Color(0.16, 0.33, 0.17)
const HOJA := Color(0.42, 0.60, 0.22)
const ESPINA := Color(0.93, 0.86, 0.66)
const FLOR := Color(0.88, 0.26, 0.50)
const CENTRO := Color(0.98, 0.76, 0.22)
const GIRO := 2.39996             ## angulo de oro: las espinas no se alinean

var azar := RandomNumberGenerator.new()

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _b := PackedFloat32Array()
var _i := PackedInt32Array()


func _init(semilla := 3) -> void:
	azar.seed = semilla


## Curva suave que pasa por esos puntos
static func curva(puntos: Array, tramos := 16) -> PackedVector3Array:
	var r := PackedVector3Array()
	var n := puntos.size()
	for i in tramos + 1:
		var s := float(i) / tramos * (n - 1)
		var k := mini(int(s), n - 2)
		var a: Vector3 = puntos[k]
		var b: Vector3 = puntos[k + 1]
		r.append(a.cubic_interpolate(b, puntos[k - 1] if k > 0 else a * 2.0 - b, puntos[k + 2] if k + 2 < n else b * 2.0 - a, s - k))
	return r


## Un vector de lado para cada punto de la curva, sin que el tubo se retuerza
static func lados(c: PackedVector3Array, primero := Vector3.ZERO) -> PackedVector3Array:
	var r := PackedVector3Array()
	var antes := (c[1] - c[0]).normalized()
	var l := primero - antes * primero.dot(antes)
	if l.length_squared() < 0.0004:
		l = antes.cross(Vector3.RIGHT if absf(antes.x) < 0.8 else Vector3.UP)
	l = l.normalized()
	for i in c.size():
		var t := (c[mini(i + 1, c.size() - 1)] - c[maxi(i - 1, 0)]).normalized()
		var eje := antes.cross(t)
		if eje.length_squared() > 1e-8:
			l = l.rotated(eje.normalized(), antes.angle_to(t))
		l = (l - t * l.dot(t)).normalized()
		r.append(l)
		antes = t
	return r


func _punto(p: Vector3, n: Vector3, c: Color, base: Vector3, t: float) -> int:
	_v.append(p)
	_n.append(n.normalized() if n.length_squared() > 1e-10 else Vector3.UP)
	_c.append(c)
	_b.append_array([base.x, base.y, base.z, t])
	return _v.size() - 1


## Tubo a lo largo de `c`, con espinas. nace: cuando sale la base y cuando la punta
func tallo(c: PackedVector3Array, r0: float, r1: float, espinas := 0, larga := 0.12, nace := Vector2(0.0, 1.0), caras := 6, color := TALLO) -> ZarzaMalla:
	var l := lados(c)
	var n := c.size() - 1
	var fila := _v.size()
	for i in n + 1:
		var u := float(i) / n
		var t := (c[mini(i + 1, n)] - c[maxi(i - 1, 0)]).normalized()
		var r := lerpf(r0, r1, u) * (1.0 if i < n else 0.55)
		var m := t.cross(l[i])
		for k in caras:
			var a := TAU * k / caras
			var d := l[i] * cos(a) + m * sin(a)
			_punto(c[i] + d * r, d, color, c[i], lerpf(nace.x, nace.y, u))
	_enlaza(fila, n, caras)
	var fin := (c[n] - c[n - 1]).normalized()
	var p := _punto(c[n] + fin * r1 * 1.3, fin, color, c[n], nace.y)
	for k in caras:
		_i.append_array([fila + n * caras + k, p, fila + n * caras + (k + 1) % caras])
	for e in espinas:
		var u := (e + 0.6) / espinas * 0.97
		var s := u * n
		var k := mini(int(s), n - 1)
		var t := (c[k + 1] - c[k]).normalized()
		var g := GIRO * e + azar.randf() * 0.5
		var d := (l[k] * cos(g) + l[k].cross(t) * sin(g)).normalized()
		var o := c[k].lerp(c[k + 1], s - k)
		var r := lerpf(r0, r1, u)
		espina(o + d * r * 0.7, d + t * 0.35, larga * azar.randf_range(0.8, 1.15) * lerpf(1.0, 0.62, u), o, lerpf(nace.x, nace.y, u))
	return self


func _enlaza(fila: int, n: int, caras: int) -> void:
	for i in n:
		for k in caras:
			var a := fila + i * caras + k
			var b := fila + i * caras + (k + 1) % caras
			_i.append_array([a, a + caras, b, b, a + caras, b + caras])


## Tallo flexible: tubo recto cuyos puntos van respecto al eje. Lo dobla ZarzaPlanta.dobla()
func recto(anillos: int, r0: float, r1: float, espinas: int, larga: float, caras := 6, color := TALLO) -> ZarzaMalla:
	var fila := _v.size()
	for i in anillos + 1:
		var u := float(i) / anillos
		var r := lerpf(r0, r1, pow(u, 0.8)) * (1.0 if i < anillos else 0.5)
		for k in caras:
			var a := TAU * k / caras
			var d := Vector3(cos(a), 0.0, -sin(a))
			_punto(d * r, d, color, Vector3.ZERO, u)
	_enlaza(fila, anillos, caras)
	for e in espinas:
		var u := (e + 0.6) / espinas * 0.96
		var g := GIRO * e
		var d := Vector3(cos(g), 0.0, sin(g))
		espina(d * lerpf(r0, r1, pow(u, 0.8)) * 0.7, d + Vector3.UP * 0.4, larga * azar.randf_range(0.8, 1.15) * lerpf(1.0, 0.55, u), Vector3.ZERO, u)
	return self


## Pincho curvo de cuatro caras
func espina(donde: Vector3, hacia: Vector3, largo: float, base: Vector3, t: float, color := ESPINA, grueso := 0.26, dobla := Vector3.ZERO) -> ZarzaMalla:
	var d := hacia.normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := d.cross(x)
	var fila := _v.size()
	for k in 5:
		var a := TAU * k / 5.0
		var o := x * cos(a) + y * sin(a)
		_punto(donde + o * largo * grueso, o + d * 0.2, color, base, t)
	var p := _punto(donde + d * largo + dobla * largo, d, color.lerp(Color(0.55, 0.34, 0.20), 0.35), base, t)
	for k in 5:
		_i.append_array([fila + k, p, fila + (k + 1) % 5])
	return self


## Lamina cerrada (hoja, petalo, brizna): contorno de puntos y lo que abulta por cada cara
func lamina(borde: PackedVector3Array, bulto: Vector3, color: Color, reves: Color, base: Vector3, t: float) -> ZarzaMalla:
	var c := Vector3.ZERO
	for p in borde:
		c += p
	c /= borde.size()
	var arriba := bulto.normalized()
	var fila := _v.size()
	for p in borde:
		var d := p - c
		_punto(p, d - arriba * d.dot(arriba), color.lerp(reves, 0.35), base, t)
	var a := _punto(c + bulto, arriba, color, base, t)
	var b := _punto(c - bulto * 0.6, -arriba, reves, base, t)
	var n := borde.size()
	var derecho := (borde[1] - borde[0]).cross(c - borde[0]).dot(arriba) > 0.0
	for k in n:
		var q := fila + k
		var s := fila + (k + 1) % n
		_i.append_array([q, a, s, q, s, b] if derecho else [q, s, a, q, b, s])
	return self


## Hoja en punta que sale de `donde` hacia `hacia`; cae: cuanto se vence la punta
func hoja(donde: Vector3, hacia: Vector3, largo: float, ancho: float, t: float, color := HOJA, base := Vector3.INF, arriba := Vector3.UP, cae := 0.25) -> ZarzaMalla:
	var d := hacia.normalized()
	var x := d.cross(arriba)
	x = x.normalized() if x.length() > 0.05 else d.cross(Vector3.RIGHT).normalized()
	var y := x.cross(d).normalized()
	var p := PackedVector3Array()
	for q: Vector2 in [Vector2(0.0, 0.0), Vector2(0.24, 0.40), Vector2(0.55, 0.46), Vector2(0.82, 0.22), Vector2(1.0, 0.0), Vector2(0.82, -0.22), Vector2(0.55, -0.46), Vector2(0.24, -0.40)]:
		p.append(donde + d * q.x * largo + x * q.y * ancho + y * largo * (0.10 * sin(q.x * PI) - cae * q.x * q.x + absf(q.y) * 0.16))
	return lamina(p, y * maxf(0.012, largo * 0.05), color, color.darkened(0.25), donde if base == Vector3.INF else base, t)


## Flor abierta de cinco petalos con el centro amarillo, mirando hacia `hacia`
func flor(donde: Vector3, hacia: Vector3, r: float, t: float, base := Vector3.INF, color := FLOR, petalos := 5) -> ZarzaMalla:
	var d := hacia.normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := d.cross(x)
	var o := donde if base == Vector3.INF else base
	for k in petalos:
		var a := TAU * k / petalos
		var s := x * cos(a) + y * sin(a)
		var m := d.cross(s)
		var p := PackedVector3Array()
		for q: Vector2 in [Vector2(0.08, 0.0), Vector2(0.45, 0.30), Vector2(0.85, 0.34), Vector2(1.0, 0.0), Vector2(0.85, -0.34), Vector2(0.45, -0.30)]:
			p.append(donde + (s * q.x + m * q.y + d * 0.26 * q.x * q.x) * r)
		lamina(p, d * r * 0.07, color, color.darkened(0.3), o, t)
	return torno(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.27, 0.02), Vector2(0.22, 0.17), Vector2(0.0, 0.24)]), Transform3D(Basis(x, d, x.cross(d)) * r, donde), [CENTRO], o, t, 6)


## Perfil (radio, altura) que gira alrededor de Y. colores: uno, o uno por punto del perfil
func torno(perfil: PackedVector2Array, donde: Transform3D, colores: Array, base := Vector3.INF, t := 0.0, caras := 10) -> ZarzaMalla:
	var fila := _v.size()
	var n := perfil.size() - 1
	var o := donde.origin if base == Vector3.INF else base
	for i in n + 1:
		var tan := perfil[mini(i + 1, n)] - perfil[maxi(i - 1, 0)]
		var fuera := Vector2(tan.y, -tan.x).normalized()
		if perfil[i].x < 0.0001:
			fuera = Vector2(0.0, 1.0 if i == n else -1.0)
		for k in caras:
			var a := TAU * k / caras
			var d := Vector3(cos(a), 0.0, -sin(a))
			_punto(donde * (d * perfil[i].x + Vector3.UP * perfil[i].y), donde.basis * (d * fuera.x + Vector3.UP * fuera.y), colores[mini(i, colores.size() - 1)], o, t)
	_enlaza(fila, n, caras)
	return self


## Triangulo suelto entre puntos ya puestos, y su numero: para piezas a medida (las valvas de Fauces)
func punto(p: Vector3, n: Vector3, c: Color, base := Vector3.ZERO, t := 0.0) -> int:
	return _punto(p, n, c, base, t)


func cara(a: int, b: int, c: int) -> void:
	_i.append_array([a, b, c])


func triangulos() -> int:
	return _i.size() / 3


func malla() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_CUSTOM0] = _b
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
