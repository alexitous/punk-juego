class_name PiezasOrbita
extends RefCounted
## Lo comun de la fruta Orbita: colores, la luna, la roca, el suelo y el disco que giran, y las cuentas de las curvas.

const COBALTO := Color(0.16, 0.28, 0.70)
const NOCHE := Color(0.06, 0.08, 0.24)
const NARANJA := Color(0.96, 0.50, 0.13)
const CREMA := Color(0.96, 0.89, 0.72)
const TINTA := Color(0.05, 0.04, 0.047)

## Colores de una copia de luna o roca: cuanto tiene de naranja (r) y de cobalto (g)
const DE_CREMA := Color(0.0, 0.0, 1.0, 1.0)
const DE_NARANJA := Color(1.0, 0.0, 1.0, 1.0)
const DE_COBALTO := Color(0.0, 1.0, 1.0, 1.0)
const DE_TIERRA := Color(0.55, 0.30, 1.0, 1.0)
const DE_ROCA: Array[Color] = [DE_COBALTO, DE_NARANJA, DE_CREMA, DE_TIERRA, DE_COBALTO, DE_NARANJA]

const PARED := 0.5           ## metros que se guardan con las paredes

static var _luna: ArrayMesh
static var _roca: ArrayMesh
static var _aro: ArrayMesh
static var _plano: PlaneMesh
static var _q_luna: ShaderMaterial
static var _q_roca: ShaderMaterial


# ---------------------------------------------------------------- mallas

## Bola lisa de radio 1. Los crateres los dibuja el sombreador
static func luna() -> ArrayMesh:
	if _luna == null:
		const LADOS := 20
		const ALTOS := 11
		var v := PackedVector3Array()
		for i in ALTOS + 1:
			var b := PI * i / ALTOS
			for k in LADOS:
				var a := TAU * k / LADOS
				v.append(Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)))
		var t: Array[PackedVector3Array] = []
		for i in ALTOS:
			for k in LADOS:
				var p := v[i * LADOS + k]
				var q := v[i * LADOS + (k + 1) % LADOS]
				var r := v[(i + 1) * LADOS + (k + 1) % LADOS]
				var s := v[(i + 1) * LADOS + k]
				if i > 0:
					t.append(PackedVector3Array([p, q, r]))
				if i < ALTOS - 1:
					t.append(PackedVector3Array([p, r, s]))
		_luna = _cierra(t, true)
	return _luna


## Pedrusco de ochenta caras planas, de radio 1 mas o menos. Girado y estirado, cada copia parece otra
static func roca() -> ArrayMesh:
	if _roca == null:
		var azar := RandomNumberGenerator.new()
		azar.seed = 23
		var g := (1.0 + sqrt(5.0)) * 0.5
		var v: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
		var c := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
		var bulto := {}
		var pon := func(p: Vector3) -> Vector3:
			var k := Vector3i((p.normalized() * 1000.0).round())
			if not bulto.has(k):
				bulto[k] = azar.randf_range(0.74, 1.12)
			return p.normalized() * float(bulto[k]) * Vector3(1.10, 0.86, 0.96)
		var t: Array[PackedVector3Array] = []
		for f: Array in c:
			var p := v[f[0]].normalized()
			var q := v[f[1]].normalized()
			var r := v[f[2]].normalized()
			for m: Array in [[p, p + q, p + r], [q, q + r, p + q], [r, p + r, q + r], [p + q, q + r, p + r]]:
				t.append(PackedVector3Array([pon.call(m[0]), pon.call(m[1]), pon.call(m[2])]))
		_roca = _cierra(t, false)
	return _roca


## Triangulos sueltos -> malla con su contorno de tinta dentro (las mismas caras del reves, con COLOR.a = 0)
static func _cierra(caras: Array[PackedVector3Array], lisa: bool) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var k := PackedFloat32Array()
	for t in caras:
		var plana := (t[1] - t[0]).cross(t[2] - t[0])
		if plana.length() < 1e-7:
			continue
		var medio := (t[0] + t[1] + t[2]) / 3.0
		var fuera := plana.dot(medio) > 0.0
		plana = plana.normalized() * (1.0 if fuera else -1.0)
		var tono := 1.0 if lisa else azar.randf_range(0.35, 1.0)
		# Godot dibuja las caras que van en el sentido de las agujas
		for cara in 2:
			for i: int in ([0, 2, 1] if fuera == (cara == 0) else [0, 1, 2]):
				v.append(t[i])
				n.append(t[i].normalized() if lisa else plana)
				c.append(Color(1.0, 1.0, tono, 1.0 if cara == 0 else 0.0))
				var h := t[i].normalized()
				k.append_array([h.x, h.y, h.z])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## Corona plana de radio `dentro` a 1, tumbada; UV.x la vuelta y UV.y de dentro a fuera
static func corona(dentro := 0.72) -> ArrayMesh:
	const LADOS := 48
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var k := PackedInt32Array()
	for i in LADOS + 1:
		var d := Vector3(cos(TAU * i / LADOS), 0.0, sin(TAU * i / LADOS))
		v.append_array([d * dentro, d])
		u.append_array([Vector2(float(i) / LADOS, 0.0), Vector2(float(i) / LADOS, 1.0)])
		if i < LADOS:
			k.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func pintura(de_luna: bool) -> ShaderMaterial:
	if _q_luna == null:
		_q_luna = ShaderMaterial.new()
		_q_luna.shader = load("res://sombreadores/orbita_astro.gdshader")
		_q_roca = ShaderMaterial.new()
		_q_roca.shader = _q_luna.shader
		_q_roca.set_shader_parameter("crateres", 0.0)
	return _q_luna if de_luna else _q_roca


## Varias lunas o rocas en una sola llamada de dibujo
static func copias(de_luna: bool, cuantas: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = luna() if de_luna else roca()
	mm.instance_count = cuantas
	for i in cuantas:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		mm.set_instance_color(i, DE_ROCA[i % DE_ROCA.size()])
		mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = pintura(de_luna)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	return n


## Pozo de gravedad en el suelo. Los ajustes son parametros de su sombreador
static func suelo(radio: float, ajustes := {}) -> MeshInstance3D:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.12, 2.12)
	var m := _tumbado(_plano, "orbita_suelo", radio, {"radio": radio}.merged(ajustes))
	m.material_override.render_priority = -1   # lo primero que se dibuja: si no, a ratos se pinta por encima de las cintas y las apaga
	return m


## Disco que gira, de radio 1 por fuera antes de escalarlo
static func disco(radio: float, ajustes := {}, dentro := 0.72) -> MeshInstance3D:
	if _aro == null:
		_aro = corona(0.72)
	return _tumbado(_aro if is_equal_approx(dentro, 0.72) else corona(dentro), "orbita_disco", radio, ajustes)


static func _tumbado(malla: Mesh, sombra: String, radio: float, ajustes: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.scale = Vector3(radio, 1.0, radio)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/%s.gdshader" % sombra)
	for k: String in ajustes:
		q.set_shader_parameter(k, ajustes[k])
	m.material_override = q
	return m


# ---------------------------------------------------------------- cuentas

## Curva que sale de `a` con impulso `ma` y llega a `b` con impulso `mb`
static func curva(a: Vector3, ma: Vector3, b: Vector3, mb: Vector3, s: float) -> Vector3:
	var s2 := s * s
	var s3 := s2 * s
	return a * (2.0 * s3 - 3.0 * s2 + 1.0) + ma * (s3 - 2.0 * s2 + s) + b * (3.0 * s2 - 2.0 * s3) + mb * (s3 - s2)


static func llano(d: Vector3) -> Vector3:
	return Vector3(d.x, 0.0, d.z)


## Hacia donde mira la camara de quien lanza
static func frente(j: Jugador) -> Vector3:
	return Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))


## Plano de una orbita: levantado por el lado de alla, para que desde la camara se vea la vuelta entera y no un canto
static func plano(guinada: float, inclina: float) -> Basis:
	return Basis(Vector3.UP, guinada) * Basis(Vector3.RIGHT, inclina)


## La guinada de la camara con la que se esta mirando
static func guinada(n: Node) -> float:
	var c := n.get_viewport().get_camera_3d()
	return atan2(c.global_basis.z.x, c.global_basis.z.z) if c else 0.0


## Los rivales en pie de `quien` a menos de `radio` metros de `centro`, medidos en el suelo
static func rivales(quien: Luchador, centro: Vector3, radio: float) -> Array[Luchador]:
	var l: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and not e.intocable and llano(e.global_position - centro).length() < radio:
			l.append(e)
	return l


## Hasta donde se puede llevar a alguien en linea recta de `a` a `b` sin meterlo en una pared
static func libre(n: Node3D, a: Vector3, b: Vector3) -> Vector3:
	var d := b - a
	if d.length() < 0.01:
		return b
	var alto := Vector3.UP * 0.9
	var rayo := PhysicsRayQueryParameters3D.create(a + alto, b + alto + d.normalized() * PARED, 1)
	var pared := n.get_world_3d().direct_space_state.intersect_ray(rayo)
	if pared.is_empty() or absf(pared["normal"].y) > 0.7:
		return b
	var cabe := maxf(0.0, (pared["position"] - a - alto).length() - PARED)
	return a + d.normalized() * minf(d.length(), cabe)


## Vuelve al jugador hacia ese angulo aunque ande hacia otro lado
static func mira(j: Jugador, angulo: float) -> float:
	j.apunta = angulo
	return angulo


## Deja de mirar hacia `angulo`, salvo que otra habilidad ya lo tenga vuelto hacia otro sitio
static func deja_de_mirar(j: Jugador, angulo: float) -> void:
	if is_instance_valid(j) and is_equal_approx(j.apunta, angulo):
		j.apunta = NAN
