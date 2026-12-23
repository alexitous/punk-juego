class_name TrozosOrbita
extends MultiMeshInstance3D
## Pedruscos que salen despedidos girando: su camino se dobla, caen, botan y encogen al final. Se borra solo.

const GRAVEDAD := 15.0
const ENCOGE := 0.30

var dura := 1.1
var _t := 0.0
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _eje := PackedVector3Array()
var _giro := PackedFloat32Array()
var _dobla := PackedFloat32Array()
var _talla := PackedVector3Array()
var _base: Array[Basis] = []


## trozos: [[donde, velocidad, talla, Color de PiezasOrbita, radianes por segundo que se dobla su camino], ...]
static func lanza(padre: Node3D, trozos: Array, dura_ := 1.1) -> TrozosOrbita:
	var g := TrozosOrbita.new()
	g.dura = dura_
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = PiezasOrbita.roca()
	m.instance_count = trozos.size()
	g.multimesh = m
	g.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	g.material_override = PiezasOrbita.pintura(false)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in trozos.size():
		var t: Array = trozos[i]
		g._p.append(padre.to_local(t[0]))
		g._v.append(t[1])
		var k: float = t[2]
		g._talla.append(Vector3(k * randf_range(0.8, 1.25), k * randf_range(0.8, 1.1), k * randf_range(0.8, 1.25)))
		g._eje.append(Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0) + 0.01).normalized())
		g._giro.append(randf_range(4.0, 11.0))
		g._dobla.append(t[4])
		g._base.append(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)))
		m.set_instance_color(i, t[3])
		m.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	g._coloca(0.0)
	padre.add_child(g)
	return g


## Algo que se rompe en `cuantos` pedazos. hacia: empuje comun
static func revienta(padre: Node3D, donde: Vector3, cuantos: int, fuerza: float, talla: float, color: Color, hacia := Vector3.ZERO, dura_ := 0.9) -> TrozosOrbita:
	var l := []
	for i in cuantos:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / cuantos
		var d := Vector3(cos(a), randf_range(0.0, 0.9), sin(a)).normalized()
		l.append([donde + d * talla * 0.6, d * fuerza * randf_range(0.6, 1.1) + Vector3.UP * fuerza * 0.4 + hacia, talla * randf_range(0.6, 1.15), color, randf_range(2.0, 4.5)])
	return lanza(padre, l, dura_)


func _process(dt: float) -> void:
	_t += dt
	if _t > dura:
		queue_free()
		return
	_coloca(dt)


func _coloca(dt: float) -> void:
	for i in _p.size():
		var v := _v[i].rotated(Vector3.UP, _dobla[i] * dt)
		v.y -= GRAVEDAD * dt
		var p := _p[i] + v * dt
		var suelo := _talla[i].y * 0.7
		if p.y < suelo and v.y < 0.0:
			p.y = suelo
			v = Vector3(v.x * 0.55, -v.y * 0.32 if v.y < -1.6 else 0.0, v.z * 0.55)
			_giro[i] *= 0.5
		_p[i] = p
		_v[i] = v
		_base[i] = (Basis(_eje[i], _giro[i] * dt) * _base[i]).orthonormalized()
		var k := 1.0 - smoothstep(dura - ENCOGE - 0.010 * i, dura - 0.010 * i, _t)
		multimesh.set_instance_transform(i, Transform3D(_base[i].scaled_local(_talla[i] * maxf(0.001, k)), p))
