class_name GambitoTrozos
extends MultiMeshInstance3D
## Pedazos torneados de una pieza rota: salen despedidos, rebotan y encogen al final. Un solo dibujo. Se borra solo.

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


## trozos: [[donde, velocidad, talla en metros, lo claro que es (0 ebano, 1 marfil), si va de granate], ...]
static func lanza(mundo: Node3D, trozos: Array, dura_ := 1.1) -> GambitoTrozos:
	var g := GambitoTrozos.new()
	g.dura = dura_
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = GambitoTalla.malla("trozo")
	m.instance_count = trozos.size()
	m.custom_aabb = AABB(Vector3(-9.0, -1.0, -9.0), Vector3(18.0, 12.0, 18.0))
	g.multimesh = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/gambito_pieza.gdshader")
	q.set_shader_parameter("grosor", 0.0055)
	g.material_override = q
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
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(t[3], 1.0 if t[4] else 0.0, 0.0, 0.0))
	g._coloca(0.0)
	mundo.add_child(g)
	return g


## El suelo salta en corro alrededor de un golpe: pedazos de casilla, negros y blancos
static func salpica(mundo: Node3D, centro: Vector3, radio: float, cuantos: int, fuerza: float, tam: float) -> GambitoTrozos:
	var lista := []
	for i in cuantos:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / cuantos
		var d := Vector3(cos(a), 0.0, sin(a))
		lista.append([centro + d * radio + Vector3.UP * 0.15, d * fuerza * randf_range(0.5, 1.0) + Vector3.UP * fuerza * randf_range(0.7, 1.25), tam * randf_range(0.7, 1.25), float(i % 2), i % 5 == 2])
	return lanza(mundo, lista)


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
		var suelo := _talla[i] * 0.22
		if p.y < suelo and v.y < 0.0:
			p.y = suelo
			v = Vector3(v.x * 0.5, -v.y * 0.32 if v.y < -1.6 else 0.0, v.z * 0.5)
			_giro[i] *= 0.4
		_p[i] = p
		_v[i] = v
		_base[i] = (Basis(_eje[i], _giro[i] * dt) * _base[i]).orthonormalized()
		var k := 1.0 - smoothstep(dura - ENCOGE - 0.012 * i, dura - 0.012 * i, _t)
		multimesh.set_instance_transform(i, Transform3D(_base[i].scaled_local(Vector3.ONE * _talla[i] * maxf(0.001, k)), p))
