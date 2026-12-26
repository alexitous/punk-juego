class_name ComunTrozos
extends MultiMeshInstance3D
## Los pedazos de lo que se rompe: salen despedidos, rebotan, se paran y encogen. Cada uno de su color. Una sola llamada de dibujo, y se borra sola.
## ComunTrozos.revienta(mundo, punto, "cascara", [VERDE, ROJO], 12, 0.25, 5.0)

const GRAVEDAD := 16.0
const ENCOGE := 0.30

var dura := 1.1
var _t := 0.0
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _eje := PackedVector3Array()
var _giro := PackedFloat32Array()
var _talla := PackedFloat32Array()
var _base: Array[Basis] = []


## cascote: un pedrusco; cascara: un trozo de algo hueco; astilla: larga y fina; gota: redonda
static func malla(que: String) -> ArrayMesh:
	return ComunMalla.una("trozo_" + que, func() -> ArrayMesh:
		var m := ComunMalla.new()
		m.pinta(Color.WHITE)
		match que:
			"cascara":
				m.placa(PackedVector2Array([Vector2(-0.50, -0.30), Vector2(0.10, -0.46), Vector2(0.52, -0.12), Vector2(0.30, 0.40), Vector2(-0.28, 0.44)]), 0.16, Transform3D(), 0.05)
			"astilla":
				m.placa(PackedVector2Array([Vector2(-0.62, -0.04), Vector2(-0.30, -0.13), Vector2(0.44, -0.10), Vector2(0.66, 0.02), Vector2(0.30, 0.11), Vector2(-0.40, 0.12)]), 0.16, Transform3D(), 0.04)
			"gota":
				m.pinta(Color.WHITE, ComunMalla.PULIDO)
				m.bola(0.46, Transform3D(), 10, 6)
			"pepita":
				m.pinta(Color.WHITE, ComunMalla.PULIDO)
				m.torno(PackedVector2Array([Vector2(0.0, -0.44), Vector2(0.20, -0.33), Vector2(0.27, -0.10), Vector2(0.17, 0.20), Vector2(0.0, 0.56)]), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3.ZERO), 8)
			_:
				m.icosfera_tosca(0.5, 7)
		return m.malla())


## trozos: [[donde, velocidad, talla en metros, color], ...]
static func lanza(mundo: Node3D, que: String, trozos: Array, dura_ := 1.1) -> ComunTrozos:
	var g := ComunTrozos.new()
	g.dura = dura_
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = malla(que)
	m.instance_count = trozos.size()
	m.custom_aabb = AABB(Vector3(-12.0, -1.0, -12.0), Vector3(24.0, 16.0, 24.0))
	g.multimesh = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.material_override = ComunMalla.tinta_de(0.0050)
	var centro := Vector3.ZERO
	for t: Array in trozos:
		centro += t[0]
	centro /= maxf(1.0, trozos.size())
	centro.y = 0.0
	g.position = mundo.to_local(centro)
	for i in trozos.size():
		var t: Array = trozos[i]
		g._p.append(t[0] - centro)
		g._v.append(t[1])
		g._talla.append(t[2])
		g._eje.append(Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0)).normalized())
		g._giro.append(randf_range(5.0, 13.0))
		g._base.append(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)))
		m.set_instance_color(i, t[3])
		m.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	g._coloca(0.0)
	mundo.add_child(g)
	return g


## Algo revienta ahi: pedazos en corro, de esos colores por turno. va: velocidad que llevaba
static func revienta(mundo: Node3D, punto: Vector3, que: String, tonos: Array, cuantos: int, talla: float, fuerza: float, va := Vector3.ZERO, ancho := 0.3, alto := 0.0) -> ComunTrozos:
	var l := []
	for i in cuantos:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / cuantos
		var d := Vector3(cos(a), 0.0, sin(a))
		l.append([punto + d * ancho + Vector3.UP * alto * (i % 4) / 3.0, d * fuerza * randf_range(0.45, 1.0) + Vector3.UP * fuerza * randf_range(0.45, 1.15) + va, talla * randf_range(0.65, 1.30), tonos[i % tonos.size()]])
	return lanza(mundo, que, l)


func _exit_tree() -> void:
	material_override = null


func _process(dt: float) -> void:
	_t += dt
	if _t > dura:
		queue_free()
		return
	_coloca(dt)


func _coloca(dt: float) -> void:
	for i in _p.size():
		var v := _v[i]
		v.y -= GRAVEDAD * dt
		var p := _p[i] + v * dt
		var suelo := _talla[i] * 0.28
		if p.y < suelo and v.y < 0.0:
			p.y = suelo
			v = Vector3(v.x * 0.5, -v.y * 0.32 if v.y < -1.6 else 0.0, v.z * 0.5)
			_giro[i] *= 0.4
		_p[i] = p
		_v[i] = v
		_base[i] = (Basis(_eje[i], _giro[i] * dt) * _base[i]).orthonormalized()
		var k := 1.0 - smoothstep(dura - ENCOGE - 0.012 * (i % 12), dura - 0.012 * (i % 12), _t)
		multimesh.set_instance_transform(i, Transform3D(_base[i].scaled_local(Vector3.ONE * _talla[i] * maxf(0.001, k)), p))
