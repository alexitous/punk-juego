class_name PliegoRestos
extends MultiMeshInstance3D
## Bolas de papel arrugado que saltan, botan en el suelo y al rato encogen. Se borra solo.

const GRAVEDAD := 13.0
const ENCOGE := 0.30

static var _pintura: ShaderMaterial

var dura := 1.3
var _t := 0.0
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _eje := PackedVector3Array()
var _giro := PackedFloat32Array()
var _radio := PackedFloat32Array()
var _base: Array[Basis] = []


## bolas: [[donde, velocidad, radio, color], ...]
static func lanza(padre: Node3D, bolas: Array, dura_ := 1.3) -> PliegoRestos:
	var g := _hazlo(bolas.size())
	g.dura = dura_
	for i in bolas.size():
		var b: Array = bolas[i]
		g._p.append(b[0])
		g._v.append(b[1])
		g._radio.append(b[2])
		g._eje.append(Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)).normalized())
		g._giro.append(randf_range(4.0, 11.0))
		g._base.append(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)))
		g.multimesh.set_instance_color(i, b[3])
		g.multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))
	g._coloca(0.0)
	padre.add_child(g)
	return g


## Unas cuantas hacia todos lados desde un punto, con un empuje comun
static func revienta(padre: Node3D, donde: Vector3, cuantas: int, fuerza: float, radio: float, colores: Array, hacia := Vector3.ZERO, dura_ := 1.3) -> void:
	var l := []
	for i in cuantas:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / cuantas
		l.append([donde, Vector3(cos(a), randf_range(0.5, 1.3), sin(a)) * fuerza * randf_range(0.6, 1.1) + hacia, radio * randf_range(0.65, 1.2), colores[i % colores.size()]])
	lanza(padre, l, dura_)


static func _hazlo(cuantas: int) -> PliegoRestos:
	if _pintura == null:
		_pintura = PliegoPapel.pintura({"grosor": 0.0055})
	var g := PliegoRestos.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = PliegoFiguras.bola()
	mm.instance_count = cuantas
	mm.custom_aabb = AABB(Vector3.ONE * -200.0, Vector3.ONE * 400.0)
	g.multimesh = mm
	g.material_override = _pintura
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return g


static func muestra(padre: Node3D) -> void:
	var g := _hazlo(1)
	g.multimesh.set_instance_transform(0, Transform3D())
	g.multimesh.set_instance_color(0, Color.WHITE)
	g.multimesh.set_instance_custom_data(0, Color(0, 0, 0, 0))
	padre.add_child(g)
	g.set_process(false)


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
		var r := _radio[i]
		if p.y < r * 0.8 and v.y < 0.0:
			p.y = r * 0.8
			v = Vector3(v.x * 0.55, -v.y * 0.42 if v.y < -1.2 else 0.0, v.z * 0.55)
			_giro[i] *= 0.55
		_p[i] = p
		_v[i] = v
		_base[i] = (Basis(_eje[i], _giro[i] * dt) * _base[i]).orthonormalized()
		var k := 1.0 - smoothstep(dura - ENCOGE - 0.02 * (i % 5), dura - 0.02 * (i % 5), _t)
		multimesh.set_instance_transform(i, Transform3D(_base[i].scaled_local(Vector3.ONE * r * maxf(0.001, k)), p))
