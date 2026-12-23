class_name GeodaCristal
extends RefCounted
## Construye cristales por codigo: prismas de cinco o seis caras planas con punta. Cada malla lleva dentro su contorno de tinta
## (las mismas caras del reves), asi que un racimo o un MultiMesh entero se dibuja de una sola vez.
## GeodaCristal.new().cristal(GeodaCristal.en(donde, eje), 0.05, 0.30).cristal(...).malla()
## COLOR: r de amatista a magenta, g roca, b a partir de que `encendido` se enciende, a 0 en las caras del contorno.
## UV y UV2: metros hasta los cantos de la cara. CUSTOM0: hacia donde crece el contorno y tono propio de la cara.

const AMATISTA := Color(0.0, 0.0, 0.0)
const MAGENTA := Color(1.0, 0.0, 0.0)
const ROCA := Color(0.0, 1.0, 0.0)
const COLOR_AMATISTA := Color(0.50, 0.27, 0.70)
const COLOR_CLARA := Color(0.78, 0.56, 0.93)
const COLOR_MAGENTA := Color(0.90, 0.35, 0.72)
const COLOR_ROCA := Color(0.36, 0.33, 0.36)

const LEJOS := 9.0             ## distancia de un canto que no lleva linea clara
const RADIO := 0.15            ## medidas de las mallas comunes: se estiran con talla()
const LARGO := 1.0

static var _pua: ArrayMesh
static var _trozo: ArrayMesh
static var _flor: ArrayMesh

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _k := PackedFloat32Array()


## Colocacion de un cristal: donde nace y hacia donde crece (+Y), con un giro sobre su eje
static func en(donde: Vector3, eje := Vector3.UP, giro := 0.0) -> Transform3D:
	var y := eje.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, giro), donde)


## Escala que lleva una malla comun a ese radio y ese largo
static func talla(radio: float, largo: float) -> Vector3:
	return Vector3(radio / RADIO, largo / LARGO, radio / RADIO)


## punta: parte del largo que ocupa. afila: radio en el hombro respecto a la base. doble: acaba en punta por los dos lados.
## hondo: metros que sigue por debajo del origen (para lo que sale del suelo)
func cristal(donde: Transform3D, radio: float, largo: float, punta := 0.30, lados := 6, semilla := 1, tinte := AMATISTA, afila := 0.86, doble := false, hondo := 0.0) -> GeodaCristal:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla * 7919 + 13
	var esquinas := PackedVector3Array()
	for i in lados:
		var a := TAU * (i + azar.randf_range(-0.17, 0.17)) / lados
		esquinas.append(Vector3(cos(a), 0.0, sin(a)) * radio * azar.randf_range(0.86, 1.08))
	var y0 := largo * punta * 0.7 if doble else -hondo
	var hombro := largo * (1.0 - punta)
	var sube := func(i: int, y: float) -> Vector3:
		# el radio cambia en linea recta: asi cada cara lateral es plana de verdad
		return esquinas[i] * lerpf(1.0, afila, (y - y0) / maxf(0.001, hombro - y0)) + Vector3.UP * y
	var abajo := PackedVector3Array()
	var arriba := PackedVector3Array()
	for i in lados:
		abajo.append(sube.call(i, y0 * (azar.randf_range(0.65, 1.35) if doble else 1.0)))
		arriba.append(sube.call(i, hombro + largo * punta * azar.randf_range(-0.30, 0.22)))
	var cima := Vector3(azar.randf_range(-0.34, 0.34) * radio * afila, largo, azar.randf_range(-0.34, 0.34) * radio * afila)
	var fondo := Vector3(azar.randf_range(-0.3, 0.3) * radio, 0.0, azar.randf_range(-0.3, 0.3) * radio)
	var caras: Array[PackedVector3Array] = []
	var cantos: Array[Array] = []
	for i in lados:
		var k := (i + 1) % lados
		caras.append(PackedVector3Array([abajo[k], abajo[i], arriba[i], arriba[k]]))
		cantos.append([doble, true, true, true])
		caras.append(PackedVector3Array([arriba[k], arriba[i], cima]))
		cantos.append([true, true, true])
		if doble:
			caras.append(PackedVector3Array([abajo[i], abajo[k], fondo]))
			cantos.append([true, true, true])
	return _anade(caras, cantos, donde, tinte, azar)


## Bloque de roca o placa de cristal: caja de lados torcidos con los cantos comidos
func bloque(donde: Transform3D, tam: Vector3, semilla := 1, tinte := ROCA, tuerce := 0.16) -> GeodaCristal:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla * 6271 + 5
	var aro := PackedVector2Array()
	for p: Vector2 in [Vector2(1.0, 0.45), Vector2(0.55, 1.0), Vector2(-0.5, 1.0), Vector2(-1.0, 0.5), Vector2(-1.0, -0.55), Vector2(-0.45, -1.0), Vector2(0.6, -1.0), Vector2(1.0, -0.4)]:
		aro.append(p * azar.randf_range(1.0 - tuerce, 1.0 + tuerce * 0.4))
	var caras: Array[PackedVector3Array] = []
	var cantos: Array[Array] = []
	var base := PackedVector3Array()
	var tapa := PackedVector3Array()
	for p in aro:
		base.append(Vector3(p.x * tam.x * 0.5, 0.0, p.y * tam.z * 0.5))
		tapa.append(Vector3(p.x * tam.x * 0.36, tam.y, p.y * tam.z * 0.36))
	var medio := Vector3(0.0, tam.y * 1.18, 0.0)   # la tapa es una piramide muy baja, como una gema tallada
	for i in aro.size():
		var k := (i + 1) % aro.size()
		caras.append(PackedVector3Array([base[k], base[i], tapa[i], tapa[k]]))
		cantos.append([false, true, true, true])
		caras.append(PackedVector3Array([tapa[k], tapa[i], medio]))
		cantos.append([true, i % 2 == 0, i % 2 == 1])
	return _anade(caras, cantos, donde, tinte, azar)


## caras: poligonos planos de tres o cuatro esquinas, en orden contrario a las agujas vistos desde fuera
func _anade(caras: Array[PackedVector3Array], cantos: Array[Array], donde: Transform3D, tinte: Color, azar: RandomNumberGenerator) -> GeodaCristal:
	var normales := PackedVector3Array()
	var hacia := {}   # esquina -> suma de las normales de sus caras: por ahi crece el contorno
	for c in caras:
		for i in c.size():
			c[i] = donde * c[i]
	for c in caras:
		var n := (c[1] - c[0]).cross(c[2] - c[0]).normalized()
		normales.append(n)
		for p in c:
			var id := Vector3i((p * 5000.0).round())
			hacia[id] = hacia.get(id, Vector3.ZERO) + n
	var cara := Color(tinte.r, tinte.g, tinte.b, 1.0)
	var borde := Color(tinte.r, tinte.g, tinte.b, 0.0)
	var eje := donde.basis.y.normalized()
	for f in caras.size():
		var c := caras[f]
		var m := c.size()
		# las caras de la punta cogen algo mas de luz de la que les toca: se separan de los lados
		var alza := 0.5 if m == 3 else 0.0
		var n := (normales[f] + eje * alza * signf(normales[f].dot(eje) + 0.001)).normalized()
		var tono := azar.randf_range(-0.16, 0.16)
		var lejos: Array[PackedFloat32Array] = []
		for p in c:
			var d := PackedFloat32Array([LEJOS, LEJOS, LEJOS, LEJOS])
			for i in m:
				if cantos[f][i]:
					var e := (c[(i + 1) % m] - c[i]).normalized()
					# los cantos de los lados, en UV; los de abajo y arriba, en UV2
					var j: int = [2, 0, 3, 1][i] if m == 4 else [2, 0, 1][i]
					d[j] = (p - c[i]).cross(e).length()
			lejos.append(d)
		for t in range(1, m - 1):
			for i: int in [0, t + 1, t]:      # hacia fuera, en el sentido de las agujas
				_punto(c[i], n, cara, lejos[i], n, tono)
			for i: int in [0, t, t + 1]:      # la misma cara del reves: contorno
				_punto(c[i], n, borde, lejos[i], hacia[Vector3i((c[i] * 5000.0).round())].normalized(), tono)
	return self


func _punto(p: Vector3, n: Vector3, c: Color, d: PackedFloat32Array, h: Vector3, tono: float) -> void:
	_v.append(p)
	_n.append(n)
	_c.append(c)
	_uv.append(Vector2(d[0], d[1]))
	_uv2.append(Vector2(d[2], d[3]))
	_k.append_array([h.x, h.y, h.z, tono])


func malla() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


func pieza(q: ShaderMaterial = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = q if q else pintura()
	return n


## Material de cristal. Uno por efecto: cada cual lleva su reloj, su encendido y sus grietas
static func pintura(grosor := 0.0042) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/geoda_cristal.gdshader")
	q.set_shader_parameter("grosor", grosor)
	return q


## Pinta de cristal una pieza que se cuelga de un hueso. Va en la superficie y no en material_override: transforma.pon() ya le ha
## puesto ahi los metales de Forja y, con las dos cosas a la vez, Godot da un error al borrarla
static func viste(raiz: Node, q: ShaderMaterial) -> void:
	for n in raiz.find_children("*", "MeshInstance3D", true, false) + ([raiz] if raiz is MeshInstance3D else []):
		(n as MeshInstance3D).set_surface_override_material(0, q)


## Cristal suelto que sale del suelo: radio RADIO y largo LARGO
static func pua() -> ArrayMesh:
	if _pua == null:
		_pua = GeodaCristal.new().cristal(Transform3D(), RADIO, LARGO, 0.34, 6, 4, AMATISTA, 0.80, false, 0.22).malla()
	return _pua


## Pedazo con punta por los dos lados, centrado en el origen
static func trozo() -> ArrayMesh:
	if _trozo == null:
		_trozo = GeodaCristal.new().cristal(Transform3D(Basis(), Vector3(0.0, -LARGO * 0.5, 0.0)), RADIO, LARGO, 0.36, 5, 9, AMATISTA, 0.92, true).malla()
	return _trozo


## Ramillete que se abre en el punto de un golpe: mira hacia +Y y mide un metro
static func flor() -> ArrayMesh:
	if _flor == null:
		var g := GeodaCristal.new()
		g.cristal(en(Vector3.ZERO, Vector3.UP, 0.4), 0.13, 0.95, 0.45, 5, 2, MAGENTA)
		for i in 7:
			var a := TAU * i / 7.0
			var abre: float = [1.0, 1.35, 0.85, 1.2, 1.45, 0.9, 1.25][i]
			var largo: float = [0.92, 0.66, 1.0, 0.72, 0.86, 0.62, 0.96][i]
			g.cristal(en(Vector3.ZERO, Vector3(cos(a) * abre, 0.75, sin(a) * abre), a), 0.10, largo, 0.5, 5, 20 + i, MAGENTA if i % 3 == 0 else AMATISTA)
		_flor = g.malla()
	return _flor


## Cristal para los iconos: de `base` a `cima`, con media cara en sombra
static func dibuja(lienzo: CanvasItem, base: Vector2, cima: Vector2, ancho: float, col: Color, hombro := 0.66) -> void:
	var o := (cima - base).orthogonal().normalized() * ancho * 0.5
	var h := base.lerp(cima, hombro)
	lienzo.draw_colored_polygon(PackedVector2Array([base - o * 0.8, base + o * 0.12, h + o * 0.12, cima, h - o]), col)
	lienzo.draw_colored_polygon(PackedVector2Array([base + o * 0.32, base + o * 0.8, h + o, cima + (h - cima) * 0.10 + o * 0.12, h + o * 0.32]), Color(col, col.a * 0.62))
