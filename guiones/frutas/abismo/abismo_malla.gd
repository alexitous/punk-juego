class_name AbismoMalla
extends RefCounted
## Cuerpos del fondo del mar, barridos por secciones: una fila de elipses a lo largo de un eje que el sombreador dobla.
## El contorno de tinta va en la misma malla, como una copia con las caras al reves que el sombreador hincha: cada cuerpo es una llamada de dibujo.
##
## VERTEX: costado (x), avance desde su seccion (y) y lomo (z). El vientre mira a -z.
## CUSTOM0: parte del largo donde nace (x), 1 si es tinta (y), numero de pieza (z), lo que aletea (w)
## UV: donde cae en la piel: x de -1 a 1 alrededor (0 el vientre), y a lo largo en metros. COLOR.a: 1 si lleva el dibujo de la piel

const PIEL := Color(0.055, 0.265, 0.305)
const OSCURO := Color(0.030, 0.150, 0.185)
const VIENTRE := Color(0.66, 0.86, 0.76)
const LUZ := Color(0.55, 0.98, 0.80)
const TINTA := Color(0.015, 0.055, 0.075)

const LARGO_BALLENA := 9.0
const LARGO_TENTACULO := 4.4

static var _medusa: ArrayMesh
static var _tentaculo: ArrayMesh
static var _ballena: ArrayMesh
static var _corona: ArrayMesh
static var _esfera: SphereMesh

var _v := PackedVector3Array()
var _recta := PackedVector3Array()    ## donde queda cada punto con el cuerpo estirado: para saber hacia donde mira cada cara
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _x := PackedFloat32Array()
var _i := PackedInt32Array()


func _punto(p: Vector3, recta: Vector3, n: Vector3, c: Color, uv: Vector2, s: float, pieza: float, aleta: float) -> int:
	_v.append(p)
	_recta.append(recta)
	_n.append(n.normalized() if n.length_squared() > 1e-12 else Vector3.UP)
	_c.append(c)
	_uv.append(uv)
	_x.append_array([s, 0.0, pieza, aleta])
	return _v.size() - 1


## Godot dibuja las caras que se ven en el sentido de las agujas del reloj
func _cara(a: int, b: int, c: int) -> void:
	var g := (_recta[b] - _recta[a]).cross(_recta[c] - _recta[a])
	if g.length_squared() < 1e-14:
		return
	_i.append_array([a, c, b] if g.dot(_n[a] + _n[b] + _n[c]) > 0.0 else [a, b, c])


## Filas de anillos ya colocados en recto: `anillos[i][k]`. Cose las caras y saca las normales de los vecinos
func _cose(anillos: Array, datos: Callable, cierra := true) -> void:
	var filas := anillos.size()
	var n: int = anillos[0].size()
	var fila := _v.size()
	for i in filas:
		for k in n:
			var ks := (k + 1) % n if cierra or k < n - 1 else k
			var ka := (k - 1 + n) % n if cierra or k > 0 else k
			if cierra and k == n - 1:   # el ultimo repite al primero, por la costura del dibujo
				ks = 1
			if cierra and k == 0:
				ka = n - 2
			var da: Vector3 = anillos[i][ks] - anillos[i][ka]
			var dl: Vector3 = anillos[mini(i + 1, filas - 1)][k] - anillos[maxi(i - 1, 0)][k]
			datos.call(i, k, anillos[i][k], da.cross(dl))
	for i in filas - 1:
		for k in n - 1:
			var a := fila + i * n + k
			_cara(a, a + n, a + 1)
			_cara(a + 1, a + n, a + n + 1)


## Cuerpo principal. secciones: [s, medio ancho, lomo, vientre, centro en z]. largo: metros, para las pendientes
func cuerpo(secciones: Array, largo: float, caras: int, color := PIEL, dibujo := 1.0) -> AbismoMalla:
	var anillos := []
	for q: Array in secciones:
		var anillo := PackedVector3Array()
		for k in caras + 1:
			var a := TAU * k / caras - PI          # -PI: lomo; 0: vientre; PI: lomo otra vez
			var z := -cos(a)
			anillo.append(Vector3(sin(a) * float(q[1]), float(q[0]) * largo, float(q[4]) + z * float(q[2] if z > 0.0 else q[3])))
		anillos.append(anillo)
	var eje := Vector3(0.0, 0.0, 0.0)
	var pone := func(i: int, k: int, p: Vector3, n: Vector3) -> void:
		var q: Array = secciones[i]
		var y := float(q[0]) * largo
		var fuera := p - Vector3(eje.x, y, float(q[4]))
		if n.dot(fuera) < 0.0:
			n = -n
		if i == 0 or i == secciones.size() - 1:   # las puntas miran hacia fuera
			n = n.normalized() + Vector3(0.0, -1.2 if i == 0 else 1.2, 0.0)
		_punto(Vector3(p.x, 0.0, p.z), p, n, Color(color, dibujo), Vector2(float(k) / caras * 2.0 - 1.0, y), float(q[0]), 0.0, 0.0)
	_cose(anillos, pone)
	# tapas
	for punta: int in [0, secciones.size() - 1]:
		var q: Array = secciones[punta]
		var y := float(q[0]) * largo
		var s := 1.0 if punta > 0 else -1.0
		var saca := minf(float(q[1]), float(q[2])) * 0.55 * s
		var c := _punto(Vector3(0.0, saca, float(q[4])), Vector3(0.0, y + saca, float(q[4])), Vector3(0.0, s, 0.0), Color(color, dibujo), Vector2(0.0, y), float(q[0]), 0.0, 0.0)
		var primero := _v.size() - 1 - (caras + 1) if punta > 0 else _v.size() - 1 - secciones.size() * (caras + 1)
		if punta > 0:   # la tapa de atras: hay que saltarse el punto de la de delante
			primero = _v.size() - 2 - (caras + 1)
		for k in caras:
			_cara(primero + k, primero + k + 1, c)
	return self


## Aleta o brazo: secciones planas a lo largo de una curva propia, pegada a la seccion `s` del cuerpo.
## curva: puntos; medidas: [medio ancho, medio grueso] en cada uno; ancho: hacia donde se extiende; aletea: signo y fuerza
func aleta(s: float, largo: float, curva: Array, medidas: Array, ancho: Vector3, color: Color, reves := Color.BLACK, aletea := 0.0, pieza := 0.0, caras := 8, s_punta := -1.0) -> AbismoMalla:
	var n := curva.size()
	var anillos := []
	var ejes := []
	for i in n:
		var t: Vector3 = (curva[mini(i + 1, n - 1)] - curva[maxi(i - 1, 0)]).normalized()
		var a := (ancho - t * ancho.dot(t)).normalized()
		var g := t.cross(a).normalized()
		ejes.append([a, g])
		var anillo := PackedVector3Array()
		for k in caras + 1:
			var an := TAU * k / caras
			anillo.append((curva[i] as Vector3) + a * cos(an) * float(medidas[i][0]) + g * sin(an) * float(medidas[i][1]))
		anillos.append(anillo)
	var base := Vector3(0.0, s * largo, 0.0)
	var pone := func(i: int, k: int, p: Vector3, nn: Vector3) -> void:
		var fuera: Vector3 = p - curva[i]
		if nn.dot(fuera) < 0.0:
			nn = -nn
		var cara := fuera.dot(ejes[i][1])
		var u := float(i) / (n - 1)
		var c := color if reves == Color.BLACK or cara >= -0.001 else reves
		_punto(p, p + base, nn, Color(c, 0.0), Vector2(float(k) / caras * 2.0 - 1.0, u), lerpf(s, s_punta, u) if s_punta >= 0.0 else s, pieza, aletea * u)
	var fila := _v.size()
	_cose(anillos, pone)
	# punta
	var fin: Vector3 = (curva[n - 1] - curva[n - 2]).normalized()
	var p: Vector3 = curva[n - 1] + fin * float(medidas[n - 1][0]) * 0.7
	var c := _punto(p, p + base, fin, Color(color, 0.0), Vector2(0.0, 1.0), s_punta if s_punta >= 0.0 else s, pieza, aletea)
	for k in caras:
		_cara(fila + (n - 1) * (caras + 1) + k, fila + (n - 1) * (caras + 1) + k + 1, c)
	return self


## Boton redondo que asoma de la piel: ventosa, verruga. donde y hacia, en los ejes de la seccion `s`
func boton(s: float, largo: float, donde: Vector3, hacia: Vector3, r: float, alto: float, color: Color, centro: Color, caras := 7) -> AbismoMalla:
	var d := hacia.normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := d.cross(x)
	var base := Vector3(0.0, s * largo, 0.0)
	var fila := _v.size()
	for q: Array in [[1.0, -0.4, color], [0.92, 1.0, color], [0.52, 0.86, centro]]:
		for k in caras:
			var a := TAU * k / caras
			var o := x * cos(a) + z * sin(a)
			var p := donde + o * r * float(q[0]) + d * alto * float(q[1])
			_punto(p, p + base, o * (1.0 if float(q[0]) > 0.6 else 0.1) + d * (0.35 if float(q[1]) < 0.0 else 1.0), Color(q[2], 0.0), Vector2.ZERO, s, 0.0, 0.0)
	for i in 2:
		for k in caras:
			var a := fila + i * caras + k
			var b := fila + i * caras + (k + 1) % caras
			_cara(a, a + caras, b)
			_cara(b, a + caras, b + caras)
	for k in range(1, caras - 1):
		_cara(fila + 2 * caras, fila + 2 * caras + k, fila + 2 * caras + k + 1)
	return self


## Anade el contorno: la misma malla con las caras al reves, marcada en CUSTOM0.y
func malla() -> ArrayMesh:
	var n := _v.size()
	_v.append_array(_v.duplicate())
	_n.append_array(_n.duplicate())
	_c.append_array(_c.duplicate())
	_uv.append_array(_uv.duplicate())
	var x := _x.duplicate()
	for k in n:
		x[k * 4 + 1] = 1.0
	_x.append_array(x)
	var reves := PackedInt32Array()
	for k in _i.size() / 3:
		reves.append_array([_i[k * 3] + n, _i[k * 3 + 2] + n, _i[k * 3 + 1] + n])
	_i.append_array(reves)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_CUSTOM0] = _x
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


# ---------------------------------------------------------------- los bichos

## Tentaculo gordo con dos filas de ventosas en el vientre. Una unidad de `s` son LARGO_TENTACULO metros
static func tentaculo() -> ArrayMesh:
	if _tentaculo == null:
		var m := AbismoMalla.new()
		var q := []
		for par: Array in [[0.0, 0.47], [0.05, 0.43], [0.12, 0.40], [0.20, 0.375], [0.28, 0.35], [0.36, 0.325], [0.44, 0.30], [0.52, 0.275], [0.60, 0.25], [0.68, 0.225], [0.76, 0.20], [0.83, 0.178], [0.89, 0.158], [0.94, 0.135], [0.98, 0.10], [1.0, 0.055]]:
			q.append([par[0], par[1], float(par[1]) * 0.98, float(par[1]) * 0.90, 0.0])
		m.cuerpo(q, LARGO_TENTACULO, 10)
		for i in 8:
			var s := 0.13 + 0.107 * i
			var r := lerpf(0.385, 0.125, (s - 0.12) / 0.86)
			for lado: float in [-1.0, 1.0]:
				var a := 0.52 * lado
				var d := Vector3(sin(a), 0.0, -cos(a))
				m.boton(s + 0.018 * lado, LARGO_TENTACULO, d * r * 0.90, d, r * 0.48, r * 0.30, VIENTRE, Color(0.20, 0.42, 0.42), 6)
		_tentaculo = m.malla()
	return _tentaculo


## Ballena de los fondos: morro redondo, garganta con pliegues, aletas largas, giba y cola ancha. s: 0 en el morro, 1 en la cola
static func ballena() -> ArrayMesh:
	if _ballena == null:
		var m := AbismoMalla.new()
		m.cuerpo([
			[0.004, 0.30, 0.16, 0.26, -0.10], [0.022, 0.55, 0.29, 0.50, -0.08], [0.055, 0.76, 0.42, 0.74, -0.06], [0.10, 0.92, 0.55, 0.95, -0.03],
			[0.16, 1.05, 0.70, 1.12, 0.0], [0.23, 1.15, 0.84, 1.22, 0.0], [0.31, 1.20, 0.95, 1.22, 0.0], [0.40, 1.16, 1.00, 1.12, 0.0],
			[0.49, 1.04, 0.96, 0.95, 0.0], [0.58, 0.87, 0.85, 0.75, 0.0], [0.67, 0.67, 0.71, 0.57, 0.0], [0.75, 0.49, 0.57, 0.43, 0.0],
			[0.83, 0.34, 0.44, 0.33, 0.0], [0.90, 0.24, 0.34, 0.27, 0.0], [0.96, 0.20, 0.25, 0.22, 0.0], [1.0, 0.16, 0.14, 0.13, 0.0]], LARGO_BALLENA, 16)
		for l: float in [-1.0, 1.0]:
			# aletas del pecho: un tercio del cuerpo, claras por debajo
			m.aleta(0.29, LARGO_BALLENA, [Vector3(0.80 * l, 0.0, -0.62), Vector3(1.45 * l, 0.28, -0.86), Vector3(2.10 * l, 0.72, -1.02), Vector3(2.62 * l, 1.26, -1.06), Vector3(2.98 * l, 1.86, -1.0), Vector3(3.14 * l, 2.36, -0.92)],
				[[0.42, 0.17], [0.47, 0.15], [0.45, 0.12], [0.38, 0.10], [0.27, 0.07], [0.12, 0.05]], Vector3(0.0, 1.0, 0.0), PIEL, VIENTRE.lerp(PIEL, 0.12), l, 1.0, 8)
			# cola: dos lobulos anchos con la punta hacia atras
			m.aleta(0.985, LARGO_BALLENA, [Vector3(0.0, -0.02, 0.0), Vector3(0.48 * l, 0.14, 0.02), Vector3(1.02 * l, 0.26, 0.04), Vector3(1.56 * l, 0.50, 0.06), Vector3(1.98 * l, 0.88, 0.08), Vector3(2.16 * l, 1.20, 0.08)],
				[[0.30, 0.13], [0.56, 0.12], [0.60, 0.10], [0.46, 0.08], [0.24, 0.05], [0.08, 0.03]], Vector3(0.0, 1.0, 0.0), PIEL, VIENTRE.lerp(PIEL, 0.35), 0.35 * l, 2.0, 8)
		# giba
		m.aleta(0.655, LARGO_BALLENA, [Vector3(0.0, 0.0, 0.60), Vector3(0.0, 0.16, 0.88), Vector3(0.0, 0.38, 1.10), Vector3(0.0, 0.58, 1.18)], [[0.44, 0.13], [0.30, 0.10], [0.17, 0.06], [0.06, 0.03]], Vector3(0.0, 1.0, 0.0), PIEL, Color.BLACK, 0.0, 3.0, 8)
		_ballena = m.malla()
	return _ballena


## Medusa de 0,8 m: campana con el borde ondulado y cuatro brazos. s: 0 en la campana, de 0 a 1 a lo largo de los brazos
static func medusa() -> ArrayMesh:
	if _medusa == null:
		var m := AbismoMalla.new()
		var caras := 16
		var anillos := []
		var perfil := [[0.05, 0.300], [0.16, 0.285], [0.265, 0.235], [0.345, 0.155], [0.392, 0.055], [0.402, -0.045], [0.375, -0.105], [0.31, -0.075], [0.12, -0.015]]
		for i in perfil.size():
			var q: Array = perfil[i]
			var anillo := PackedVector3Array()
			for k in caras + 1:
				var a := TAU * k / caras
				var onda := 1.0 + 0.055 * cos(a * 8.0) * smoothstep(3.0, 5.0, float(i))
				anillo.append(Vector3(cos(a) * float(q[0]) * onda, float(q[1]) - 0.030 * cos(a * 8.0) * smoothstep(3.5, 6.0, float(i)), sin(a) * float(q[0]) * onda))
			anillos.append(anillo)
		var pone := func(i: int, k: int, p: Vector3, n: Vector3) -> void:
			var fuera := p - Vector3(0.0, 0.02 if i < 6 else 0.14, 0.0)
			if i < 6 and n.dot(fuera) < 0.0:
				n = -n
			elif i >= 6:
				n = n if n.y < 0.0 else -n
			_pon_medusa(m, p, n, Color(PIEL if i < 6 else OSCURO, 1.0 if i < 6 else 0.0), Vector2(float(k) / caras * 2.0 - 1.0, float(i) / 5.0), clampf(float(i) / 5.0, 0.0, 1.0))
		m._cose(anillos, pone)
		var cima := m._punto(Vector3(0.0, 0.304, 0.0), Vector3(0.0, 0.304, 0.0), Vector3.UP, Color(PIEL, 1.0), Vector2.ZERO, 0.0, 0.0, 0.0)
		for k in caras:
			m._cara(k, k + 1, cima)
		for i in 5:   # brazos gordos y rizados
			var a := TAU * i / 5.0 + 0.3
			var d := Vector3(cos(a), 0.0, sin(a))
			var largo := 0.74 if i % 2 == 0 else 0.60
			m.aleta(0.0, 0.0, [d * 0.13 + Vector3(0, 0.03, 0), d * 0.16 + Vector3(0, -largo * 0.22, 0), d * 0.17 + Vector3(0, -largo * 0.45, 0), d * 0.155 + Vector3(0, -largo * 0.70, 0), d * 0.15 + Vector3(0, -largo, 0)],
				[[0.075, 0.050], [0.088, 0.042], [0.076, 0.036], [0.055, 0.030], [0.022, 0.018]], d.cross(Vector3.UP), VIENTRE.lerp(LUZ, 0.35), Color.BLACK, 0.0, 1.0 + i, 6, 1.0)
		_medusa = m.malla()
	return _medusa


static func _pon_medusa(m: AbismoMalla, p: Vector3, n: Vector3, c: Color, uv: Vector2, borde: float) -> void:
	m._punto(p, p, n, c, uv, 0.0, 0.0, borde)


static func esfera() -> SphereMesh:
	if _esfera == null:
		_esfera = SphereMesh.new()
		_esfera.radius = 1.0
		_esfera.height = 2.0
		_esfera.radial_segments = 28
		_esfera.rings = 16
	return _esfera


## Pared de agua en redondo, sin forma propia: la hace el sombreador. UV.x alrededor, UV.y de abajo arriba
static func corona() -> ArrayMesh:
	if _corona == null:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var ind := PackedInt32Array()
		var filas := 6
		var caras := 56
		for f in filas + 1:
			for k in caras + 1:
				var a := TAU * k / caras
				v.append(Vector3(cos(a), float(f) / filas, sin(a)))
				uv.append(Vector2(float(k) / caras, float(f) / filas))
		for f in filas:
			for k in caras:
				var a := f * (caras + 1) + k
				ind.append_array([a, a + caras + 1, a + 1, a + 1, a + caras + 1, a + caras + 2])
		var datos := []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = v
		datos[Mesh.ARRAY_TEX_UV] = uv
		datos[Mesh.ARRAY_INDEX] = ind
		_corona = ArrayMesh.new()
		_corona.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		_corona.custom_aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5.0, 4.0, 5.0))
	return _corona


# ---------------------------------------------------------------- pintura

enum { TENTACULO, MEDUSA, BALLENA }

## Material de un cuerpo. grosor: el de la tinta, en metros a 3,6 m de la camara
static func piel(forma: int, grosor := 0.012) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/abismo_cuerpo.gdshader")
	q.set_shader_parameter("forma", forma)
	q.set_shader_parameter("grosor", grosor)
	q.set_shader_parameter("largo", LARGO_BALLENA if forma == BALLENA else LARGO_TENTACULO)
	return q


## Varios iguales en una sola llamada. INSTANCE_CUSTOM, segun el bicho (esta explicado en el sombreador)
static func banco(malla_: Mesh, forma: int, cuantos: int, grosor := 0.012) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true        # sin esto, con datos propios, los colores de la malla salen negros
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = malla_
	m.multimesh.instance_count = cuantos
	for i in cuantos:
		m.multimesh.set_instance_color(i, Color.WHITE)
		m.multimesh.set_instance_transform(i, Transform3D())
		m.multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	m.material_override = piel(forma, grosor)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # los coloca y dobla el sombreador
	return m


static func agua(datos := {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = esfera()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.extra_cull_margin = 1.0
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/abismo_agua.gdshader")
	q.render_priority = 1
	for k: String in datos:
		q.set_shader_parameter(k, datos[k])
	m.material_override = q
	return m


## Primera pared del escenario entre dos puntos, con esa holgura por delante: {} si no hay
static func pared(donde: Node3D, a: Vector3, b: Vector3, holgura := 0.0) -> Dictionary:
	var d := b - a
	if d.length_squared() < 1e-10:
		return {}
	return donde.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b + d.normalized() * holgura, 1))
