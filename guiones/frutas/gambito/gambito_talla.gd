class_name GambitoTalla
extends RefCounted
## Talla las piezas de ajedrez: los cuerpos a torno, la cabeza del caballo de perfil recortado con grosor, almenas, mitra con su corte y corona.
## Cada pieza es una sola malla con el contorno de tinta dentro (las mismas caras del reves): se dibuja de una vez.
## Miran hacia +Z y pisan en el origen. COLOR: r filo granate, g la madera contraria, a 0 en las caras del contorno. CUSTOM0: hacia donde crece el contorno.

const LADOS := 18
const SUAVE := 0.78            ## coseno: tramos que forman menos de unos 38 grados se ven como una curva
const CUERPO := Color(0.0, 0.0, 0.0)
const FILO := Color(1.0, 0.0, 0.0)
const OTRO := Color(0.0, 1.0, 0.0)
const TINTES := {"cuerpo": CUERPO, "filo": FILO, "otro": OTRO}

const ALTO := {"peon": 1.3, "alfil": 2.2, "caballo": 2.6, "torre": 3.5, "dama": 3.0}
const PISO := 2.92             ## altura del suelo de la torre, donde se pone de pie quien la usa
const PIE := {"peon": 0.45, "alfil": 0.60, "caballo": 0.80, "torre": 1.08, "dama": 0.74}   ## radio de la base

## Perfiles: radio, altura y, si no es la madera de la pieza, el material del tramo que empieza ahi
const PEON := [[0.0, 0.0], [0.43, 0.0], [0.45, 0.03], [0.45, 0.13], [0.42, 0.17, "filo"], [0.36, 0.195], [0.34, 0.25], [0.25, 0.31], [0.185, 0.43], [0.155, 0.58], [0.15, 0.72],
	[0.17, 0.765, "filo"], [0.275, 0.79, "filo"], [0.285, 0.825, "filo"], [0.20, 0.865], [0.15, 0.885], [0.215, 0.95], [0.245, 1.045], [0.235, 1.13], [0.185, 1.225], [0.10, 1.285], [0.0, 1.305]]
const TRONCO := [[0.0, 0.0], [0.57, 0.0], [0.60, 0.04], [0.60, 0.17], [0.56, 0.22, "filo"], [0.48, 0.25], [0.45, 0.33], [0.32, 0.42], [0.235, 0.60], [0.195, 0.84], [0.185, 1.04]]
const CUELLO_ALFIL := [[0.185, 1.04], [0.21, 1.09, "filo"], [0.36, 1.12, "filo"], [0.37, 1.165, "filo"], [0.25, 1.205], [0.19, 1.225], [0.245, 1.255, "otro"], [0.25, 1.29, "otro"], [0.17, 1.32]]
const MITRA := [[0.0, 1.31], [0.17, 1.32], [0.255, 1.40], [0.305, 1.50], [0.315, 1.60], [0.285, 1.72], [0.225, 1.84], [0.145, 1.95], [0.075, 2.02], [0.0, 2.05]]
const BOLA_ALFIL := [[0.0, 2.01], [0.06, 2.02], [0.095, 2.07], [0.10, 2.12], [0.075, 2.17], [0.0, 2.20]]
const TORRE := [[0.0, 0.0], [1.04, 0.0], [1.08, 0.06], [1.08, 0.30], [1.02, 0.38, "filo"], [0.90, 0.43], [0.86, 0.56], [0.74, 0.70], [0.665, 1.0], [0.63, 1.5], [0.64, 2.0], [0.68, 2.35],
	[0.72, 2.44, "filo"], [0.86, 2.50, "filo"], [0.90, 2.58, "filo"], [0.90, 2.64], [0.93, 2.72], [0.94, 2.94], [0.66, 2.94], [0.64, 2.90], [0.0, 2.90]]
const ALMENAS := 6
const DAMA := [[0.0, 0.0], [0.70, 0.0], [0.74, 0.05], [0.74, 0.20], [0.69, 0.26, "filo"], [0.59, 0.30], [0.56, 0.40], [0.40, 0.52], [0.29, 0.80], [0.235, 1.15], [0.215, 1.52], [0.23, 1.68],
	[0.25, 1.73, "filo"], [0.44, 1.77, "filo"], [0.455, 1.825, "filo"], [0.31, 1.87], [0.23, 1.90], [0.30, 1.935, "otro"], [0.305, 1.975, "otro"], [0.225, 2.01],
	[0.25, 2.14], [0.33, 2.32], [0.455, 2.50], [0.48, 2.54], [0.36, 2.56], [0.27, 2.60], [0.16, 2.70], [0.075, 2.755]]
const BOLA_DAMA := [[0.0, 2.72], [0.075, 2.735], [0.125, 2.79], [0.135, 2.86], [0.105, 2.94], [0.05, 2.985], [0.0, 3.0]]
const PUNTAS := 8
const PEANA := [[0.0, 0.0], [0.76, 0.0], [0.80, 0.05], [0.80, 0.21], [0.75, 0.27, "filo"], [0.66, 0.31], [0.63, 0.42], [0.54, 0.50], [0.50, 0.58], [0.0, 0.62]]
## Cabeza del caballo de perfil, mirando a +X
const PERFIL := [Vector2(0.40, 0.52), Vector2(0.40, 0.74), Vector2(0.31, 0.96), Vector2(0.16, 1.16), Vector2(0.08, 1.33), Vector2(0.20, 1.42), Vector2(0.42, 1.37), Vector2(0.60, 1.25), Vector2(0.73, 1.20),
	Vector2(0.82, 1.27), Vector2(0.80, 1.37), Vector2(0.88, 1.42), Vector2(0.90, 1.56), Vector2(0.82, 1.70), Vector2(0.64, 1.86), Vector2(0.48, 2.06), Vector2(0.34, 2.27), Vector2(0.18, 2.36),
	Vector2(-0.06, 2.33), Vector2(-0.30, 2.20), Vector2(-0.49, 1.98), Vector2(-0.62, 1.68), Vector2(-0.67, 1.34), Vector2(-0.65, 1.00), Vector2(-0.58, 0.74), Vector2(-0.52, 0.52)]
const CRIN := [Vector2(0.12, 2.30), Vector2(0.10, 2.47), Vector2(-0.08, 2.40), Vector2(-0.18, 2.43), Vector2(-0.30, 2.28), Vector2(-0.44, 2.27), Vector2(-0.51, 2.07), Vector2(-0.66, 2.02), Vector2(-0.67, 1.79),
	Vector2(-0.80, 1.69), Vector2(-0.755, 1.45), Vector2(-0.86, 1.31), Vector2(-0.77, 1.10), Vector2(-0.82, 0.92), Vector2(-0.64, 0.80), Vector2(-0.50, 1.10), Vector2(-0.50, 1.50), Vector2(-0.34, 1.90), Vector2(-0.10, 2.14)]
const OREJA := [Vector2(-0.10, 0.0), Vector2(0.12, 0.0), Vector2(0.10, 0.16), Vector2(0.02, 0.36), Vector2(-0.08, 0.18)]

static var _hechas := {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _k := PackedFloat32Array()


## Malla de esa pieza: "peon", "alfil", "caballo", "torre", "dama" o "trozo". Se talla una vez y se comparte
static func malla(cual: String) -> ArrayMesh:
	if not _hechas.has(cual):
		_hechas[cual] = _talla(cual)
	return _hechas[cual]


static func _talla(cual: String) -> ArrayMesh:
	var g := GambitoTalla.new()
	match cual:
		"peon":
			g.torno(PEON)
		"alfil":
			g.torno(TRONCO).torno(CUELLO_ALFIL).torno(BOLA_ALFIL, 10)
			g._mitra()
		"torre":
			g.torno(TORRE, 20)
			var f := Forjado.new()
			for i in ALMENAS:
				var a := TAU * (i + 0.5) / ALMENAS
				_gajo(f, "cuerpo", 0.66, 0.965, 2.98, 3.42, a, 0.30, 3)
				_gajo(f, "filo", 0.645, 0.98, 3.42, 3.50, a, 0.315, 3)
			g.suma(f)
		"dama":
			g.torno(DAMA).torno(BOLA_DAMA, 12)
			var f := Forjado.new()
			for i in PUNTAS:
				var a := TAU * (i + 0.5) / PUNTAS
				var hacia := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.30)
				f.torno("cuerpo", PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.125, -0.02), Vector2(0.09, 0.14), Vector2(0.035, 0.27), Vector2(0.0, 0.31)]), Transform3D(hacia, Vector3(cos(a) * 0.385, 2.53, sin(a) * 0.385)), 6)
				f.torno("filo", PackedVector2Array([Vector2(0.0, 0.25), Vector2(0.055, 0.29), Vector2(0.055, 0.345), Vector2(0.0, 0.385)]), Transform3D(hacia, Vector3(cos(a) * 0.385, 2.53, sin(a) * 0.385)), 6)
			g.suma(f)
		"caballo":
			g.torno(PEANA)
			g._caballo()
		"trozo":
			var f := Forjado.new()
			_gajo(f, "cuerpo", 0.35, 0.85, -0.22, 0.22, 0.0, 0.62, 3, Vector3(-0.6, 0.0, 0.0))
			g.suma(f)
	return g._junta()


# ---------------------------------------------------------------- torno

## Gira un perfil alrededor de Y, de abajo arriba por fuera
func torno(perfil: Array, lados := LADOS) -> GambitoTalla:
	var m := perfil.size()
	var tramo: Array[Vector2] = []     # normal de cada tramo, en (radio, alto)
	for i in m - 1:
		var d := Vector2(perfil[i + 1][0] - perfil[i][0], perfil[i + 1][1] - perfil[i][1])
		tramo.append(Vector2(d.y, -d.x).normalized())
	var junto: Array[Vector2] = []     # hacia donde crece el contorno en cada punto
	for i in m:
		var s := (tramo[i - 1] if i > 0 else tramo[0]) + (tramo[i] if i < m - 1 else tramo[m - 2])
		if perfil[i][0] < 0.0005:
			s.x = 0.0
		junto.append(s.normalized())
	var giros: Array[Vector2] = []
	for k in lados + 1:
		giros.append(Vector2.from_angle(TAU * (k % lados) / lados))
	for i in m - 1:
		var tinte: Color = TINTES[perfil[i][2]] if perfil[i].size() > 2 else CUERPO
		var p := Vector2(perfil[i][0], perfil[i][1])
		var q := Vector2(perfil[i + 1][0], perfil[i + 1][1])
		var np := junto[i] if (i > 0 and tramo[i - 1].dot(tramo[i]) > SUAVE) or p.x < 0.0005 else tramo[i]
		var nq := junto[i + 1] if (i < m - 2 and tramo[i].dot(tramo[i + 1]) > SUAVE) or q.x < 0.0005 else tramo[i]
		for k in lados:
			var a := giros[k]
			var b := giros[k + 1]
			if p.x > 0.0005:
				_cara([_g(p, a), _g(q, a), _g(p, b)], [_g(np, a), _g(nq, a), _g(np, b)], [_g(junto[i], a), _g(junto[i + 1], a), _g(junto[i], b)], tinte)
			if q.x > 0.0005:
				_cara([_g(p, b), _g(q, a), _g(q, b)], [_g(np, b), _g(nq, a), _g(nq, b)], [_g(junto[i], b), _g(junto[i + 1], a), _g(junto[i + 1], b)], tinte)
	return self


static func _g(p: Vector2, a: Vector2) -> Vector3:
	return Vector3(p.x * a.x, p.y, p.x * a.y)


## Un triangulo que se ve desde fuera y su copia del reves, que hace de contorno
func _cara(p: Array, n: Array, h: Array, tinte: Color) -> void:
	for i: int in [0, 2, 1]:
		_v.append(p[i])
		_n.append(n[i])
		_c.append(tinte)
		_k.append_array([h[i].x, h[i].y, h[i].z])
	var borde := Color(0.0, 0.0, 0.0, 0.0)
	for i in 3:
		_v.append(p[i])
		_n.append(n[i])
		_c.append(borde)
		_k.append_array([h[i].x, h[i].y, h[i].z])


## Anade lo hecho con Forjado (placas, cajas, gajos). El material se elige por nombre: "cuerpo", "filo" u "otro"
func suma(f: Forjado) -> GambitoTalla:
	for metal: String in f._capas:
		var v: PackedVector3Array = f._capas[metal][0]
		var n: PackedVector3Array = f._capas[metal][1]
		var k: PackedFloat32Array = f._capas[metal][2]
		for i in range(0, v.size(), 3):
			var h := [Vector3(k[i * 3], k[i * 3 + 1], k[i * 3 + 2]), Vector3(k[i * 3 + 3], k[i * 3 + 4], k[i * 3 + 5]), Vector3(k[i * 3 + 6], k[i * 3 + 7], k[i * 3 + 8])]
			_cara([v[i], v[i + 2], v[i + 1]], [n[i], n[i + 2], n[i + 1]], [h[0], h[2], h[1]], TINTES[metal])
	return self


func _junta() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_CUSTOM0] = _k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## Trozo de anillo: almena o pedazo roto. medio: la mitad del angulo que abarca
static func _gajo(f: Forjado, metal: String, r0: float, r1: float, y0: float, y1: float, angulo: float, medio: float, pasos: int, mueve := Vector3.ZERO) -> void:
	var t := PackedVector3Array()
	var en := func(r: float, y: float, k: int) -> Vector3:
		var a := angulo + medio * (2.0 * k / pasos - 1.0)
		return Vector3(r * cos(a), y, r * sin(a)) + mueve
	for k in pasos:
		var medio_ := angulo + medio * ((2.0 * k + 1.0) / pasos - 1.0)
		var fuera := Vector3(cos(medio_), 0.0, sin(medio_))
		Forjado._poli(t, PackedVector3Array([en.call(r1, y0, k), en.call(r1, y0, k + 1), en.call(r1, y1, k + 1), en.call(r1, y1, k)]), fuera)
		Forjado._poli(t, PackedVector3Array([en.call(r0, y0, k), en.call(r0, y0, k + 1), en.call(r0, y1, k + 1), en.call(r0, y1, k)]), -fuera)
		Forjado._poli(t, PackedVector3Array([en.call(r0, y1, k), en.call(r0, y1, k + 1), en.call(r1, y1, k + 1), en.call(r1, y1, k)]), Vector3.UP)
		Forjado._poli(t, PackedVector3Array([en.call(r0, y0, k), en.call(r0, y0, k + 1), en.call(r1, y0, k + 1), en.call(r1, y0, k)]), Vector3.DOWN)
	for k: int in [0, pasos]:
		var a := angulo + medio * (2.0 * k / pasos - 1.0)
		var lado := Vector3(-sin(a), 0.0, cos(a)) * (1.0 if k > 0 else -1.0)
		Forjado._poli(t, PackedVector3Array([en.call(r0, y0, k), en.call(r1, y0, k), en.call(r1, y1, k), en.call(r0, y1, k)]), lado)
	f._funde({metal: t}, Transform3D())


# ---------------------------------------------------------------- caballo

func _caballo() -> void:
	var f := Forjado.new()
	var gira := Basis(Vector3.UP, -PI * 0.5)      # el perfil va en XY y la pieza mira a +Z
	var en := func(z: float, giro := 0.0, p := Vector2.ZERO) -> Transform3D:
		return Transform3D(gira * Basis(Vector3.BACK, giro), gira * Vector3(p.x, p.y, z))
	f.placa("cuerpo", PackedVector2Array(PERFIL), 0.46, en.call(0.0), 0.085, 0.24)
	f.placa("filo", PackedVector2Array(CRIN), 0.24, en.call(0.0), 0.035, 0.12)
	for s: float in [-1.0, 1.0]:
		f.placa("cuerpo", PackedVector2Array(OREJA), 0.11, en.call(s * 0.13, 0.10, Vector2(0.17, 2.29)), 0.025, 0.05)
		# quijada redonda, ojo y ollar, en relieve por los dos lados
		f.placa("cuerpo", _disco(0.235, 12), 0.09, en.call(s * 0.235, 0.0, Vector2(0.16, 1.63)), 0.04, 0.02)
		f.placa("otro", _disco(0.098, 9), 0.05, en.call(s * 0.245, 0.0, Vector2(0.32, 1.93)), 0.012, 0.03)
		f.placa("filo", _disco(0.050, 7), 0.05, en.call(s * 0.262, 0.0, Vector2(0.342, 1.922)), 0.008, 0.03)
		f.placa("filo", _disco(0.042, 7), 0.05, en.call(s * 0.215, 0.0, Vector2(0.75, 1.53)), 0.008, 0.03)
	suma(f)


static func _disco(r: float, lados: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in lados:
		p.append(Vector2.from_angle(TAU * i / lados) * r)
	return p


# ---------------------------------------------------------------- alfil

## Cabeza del alfil con su corte en diagonal: se quita la cunna que hay entre dos planos y se tapan las paredes de granate
func _mitra() -> void:
	var t := PackedVector3Array()
	for i in MITRA.size() - 1:
		for k in LADOS:
			var a := Vector2.from_angle(TAU * k / LADOS)
			var b := Vector2.from_angle(TAU * ((k + 1) % LADOS) / LADOS)
			var p := Vector2(MITRA[i][0], MITRA[i][1])
			var q := Vector2(MITRA[i + 1][0], MITRA[i + 1][1])
			if p.x > 0.0005:
				t.append_array([_g(p, a), _g(q, a), _g(p, b)])
			if q.x > 0.0005:
				t.append_array([_g(p, b), _g(q, a), _g(q, b)])
	# el corte entra desde delante (+Z) y baja hacia dentro
	var n := Vector3(0.0, 1.0, -0.95).normalized()
	var medio := n.dot(Vector3(0.0, 1.70, 0.05))
	var planos: Array[Plane] = [Plane(n, medio - 0.045), Plane(-n, -(medio + 0.045)), Plane(Vector3(0.0, 0.62, 0.78).normalized(), Vector3(0.0, 0.62, 0.78).normalized().dot(Vector3(0.0, 1.64, -0.02)))]
	var queda := PackedVector3Array()
	var resto := t
	for p in planos:
		queda.append_array(_corta(resto, p, false))
		resto = _corta(resto, p, true)
	var f := Forjado.new()
	var muros := PackedVector3Array()
	for p in planos:
		# pared: lo que el trozo quitado toca de ese plano
		var u := p.normal.cross(Vector3.RIGHT).normalized()
		var w := p.normal.cross(u)
		var puntos := PackedVector2Array()
		for v in resto:
			if absf(p.distance_to(v)) < 0.0004:
				puntos.append(Vector2(v.dot(u), v.dot(w)))
		if puntos.size() < 3:
			continue
		var borde := Geometry2D.convex_hull(puntos)
		var c := PackedVector3Array()
		for i in borde.size() - 1:
			c.append(u * borde[i].x + w * borde[i].y + p.normal * p.d)
		if c.size() >= 3:
			Forjado._poli(muros, c, p.normal)
	f._funde({"cuerpo": queda, "filo": muros}, Transform3D())
	suma(f)


## Parte de la malla que queda a un lado del plano
static func _corta(t: PackedVector3Array, p: Plane, encima: bool) -> PackedVector3Array:
	var r := PackedVector3Array()
	var s := 1.0 if encima else -1.0
	for i in range(0, t.size(), 3):
		var poli: Array[Vector3] = []
		for k in 3:
			var a := t[i + k]
			var b := t[i + (k + 1) % 3]
			var da := p.distance_to(a) * s
			var db := p.distance_to(b) * s
			if da >= 0.0:
				poli.append(a)
			if (da >= 0.0) != (db >= 0.0):
				poli.append(a.lerp(b, da / (da - db)))
		for k in range(1, poli.size() - 1):
			r.append_array([poli[0], poli[k], poli[k + 1]])
	return r


# ---------------------------------------------------------------- iconos

## Silueta de la pieza para los botones, dentro de un circulo de radio r. fondo: color de lo que va calado
static func dibuja(lienzo: CanvasItem, cual: String, c: Vector2, r: float, col: Color, fondo: Color) -> void:
	var alto: float = ALTO[cual]
	var e := r * 2.0 / alto
	var pie := c + Vector2(0.0, r)
	var pon := func(p: Vector2) -> Vector2:
		return pie + Vector2(p.x, -p.y) * e
	match cual:
		"peon":
			_silueta(lienzo, PEON, pon, col)
		"alfil":
			_silueta(lienzo, TRONCO + CUELLO_ALFIL, pon, col)
			_silueta(lienzo, MITRA, pon, col)
			_silueta(lienzo, BOLA_ALFIL, pon, col)
			lienzo.draw_line(pon.call(Vector2(0.02, 1.58)), pon.call(Vector2(0.34, 1.88)), fondo, e * 0.10, true)
		"torre":
			_silueta(lienzo, TORRE.slice(0, 18), pon, col)
			for x: float in [-0.94, -0.26, 0.42]:
				lienzo.draw_rect(Rect2(pon.call(Vector2(x, 3.52)), Vector2(0.52, 0.56) * e), col)
		"dama":
			_silueta(lienzo, DAMA.slice(0, 24), pon, col)
			for i in 5:
				var x := -0.52 + 0.26 * i
				lienzo.draw_colored_polygon(PackedVector2Array([pon.call(Vector2(x * 0.8 - 0.14, 2.44)), pon.call(Vector2(x * 0.8 + 0.14, 2.44)), pon.call(Vector2(x * 1.25, 2.92))]), col)
				lienzo.draw_circle(pon.call(Vector2(x * 1.25, 2.94)), e * 0.085, col)
		"caballo":
			_silueta(lienzo, PEANA.slice(0, 9), pon, col)
			var p := PackedVector2Array()
			for q: Vector2 in PERFIL:
				p.append(pon.call(q))
			lienzo.draw_colored_polygon(p, col)
			lienzo.draw_colored_polygon(PackedVector2Array([pon.call(Vector2(0.06, 2.28)), pon.call(Vector2(0.32, 2.24)), pon.call(Vector2(0.20, 2.64))]), col)
			lienzo.draw_circle(pon.call(Vector2(0.32, 1.94)), e * 0.085, fondo)


static func _silueta(lienzo: CanvasItem, perfil: Array, pon: Callable, col: Color) -> void:
	# de tramo en tramo: asi no hay que triangular un poligono con entrantes
	for i in perfil.size() - 1:
		var p: Array = perfil[i]
		var q: Array = perfil[i + 1]
		if q[1] - p[1] < 0.0005:
			continue
		lienzo.draw_colored_polygon(PackedVector2Array([pon.call(Vector2(-p[0] - 0.001, p[1])), pon.call(Vector2(p[0] + 0.001, p[1])), pon.call(Vector2(q[0] + 0.001, q[1] + 0.004)), pon.call(Vector2(-q[0] - 0.001, q[1] + 0.004))]), col)
