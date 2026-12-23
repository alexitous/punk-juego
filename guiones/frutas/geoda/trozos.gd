class_name GeodaTrozos
extends MultiMeshInstance3D
## Pedazos grandes de cristal que salen despedidos, caen, rebotan en el suelo y encogen al final. Se borra solo.

const GRAVEDAD := 15.0
const ENCOGE := 0.32          ## segundos que tarda en desaparecer cada pedazo, al final

var dura := 1.2
var _t := 0.0
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _eje := PackedVector3Array()
var _giro := PackedFloat32Array()
var _talla := PackedVector3Array()
var _base: Array[Basis] = []


## trozos: [[donde, velocidad, radio, largo, Color del tinte], ...]
static func lanza(padre: Node3D, trozos: Array, dura_ := 1.2, encendido := 0.0) -> GeodaTrozos:
	var g := GeodaTrozos.new()
	g.dura = dura_
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = GeodaCristal.trozo()
	m.instance_count = trozos.size()
	m.custom_aabb = AABB(Vector3(-9.0, -1.0, -9.0), Vector3(18.0, 12.0, 18.0))
	g.multimesh = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := GeodaCristal.pintura()
	q.set_shader_parameter("encendido", encendido)
	g.material_override = q
	var centro := Vector3.ZERO
	for t: Array in trozos:
		centro += t[0]
	centro = centro / maxf(1.0, trozos.size())
	centro.y = 0.0
	g.position = padre.to_local(centro)
	for i in trozos.size():
		var t: Array = trozos[i]
		g._p.append(t[0] - centro)
		g._v.append(t[1])
		g._talla.append(GeodaCristal.talla(t[2], t[3]))
		g._eje.append(Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0)).normalized())
		g._giro.append(randf_range(5.0, 12.0))
		g._base.append(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)))
		m.set_instance_color(i, Color(t[4].r, t[4].g, t[4].b, 1.0))
		m.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	g._coloca(0.0)
	padre.add_child(g)
	return g


## Revienta en `cuantos` pedazos alrededor de un punto. hacia: empuje comun que se suma a la explosion
static func revienta(padre: Node3D, donde: Vector3, cuantos: int, radio: float, fuerza: float, tam: float, hacia := Vector3.ZERO, magenta := 0.3, dura_ := 1.2) -> GeodaTrozos:
	var lista := []
	for i in cuantos:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / cuantos
		var alto := randf_range(-0.25, 0.9)
		var d := Vector3(cos(a), alto, sin(a)).normalized()
		var k := randf_range(0.6, 1.2)
		lista.append([donde + d * radio * randf_range(0.5, 1.0), d * fuerza * randf_range(0.7, 1.15) + Vector3.UP * fuerza * 0.42 + hacia, tam * 0.30 * k, tam * k * randf_range(0.8, 1.3), GeodaCristal.MAGENTA if randf() < magenta else GeodaCristal.AMATISTA])
	return lanza(padre, lista, dura_)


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
		var suelo := _talla[i].x * GeodaCristal.RADIO * 0.7
		if p.y < suelo and v.y < 0.0:
			p.y = suelo
			v = Vector3(v.x * 0.5, -v.y * 0.30 if v.y < -1.6 else 0.0, v.z * 0.5)
			_giro[i] *= 0.4
		_p[i] = p
		_v[i] = v
		_base[i] = (Basis(_eje[i], _giro[i] * dt) * _base[i]).orthonormalized()
		var k := 1.0 - smoothstep(dura - ENCOGE - 0.012 * i, dura - 0.012 * i, _t)
		multimesh.set_instance_transform(i, Transform3D(_base[i].scaled_local(_talla[i] * maxf(0.001, k)), p))
