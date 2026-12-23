class_name IdoloCascotes
extends MultiMeshInstance3D
## Pedruscos de basalto que saltan, caen, rebotan y encogen al final. Todos en una llamada de dibujo; se borra solo.
## Aqui estan tambien los colores de la fruta y lo que le pasa al suelo cuando algo muy pesado lo golpea.

const LAVA := Color(1.0, 0.47, 0.10)
const PIEDRA := Color(0.345, 0.285, 0.325)
const POLVO := Color(0.62, 0.55, 0.55)
const GRAVEDAD := 17.0
const ENCOGE := 0.32

var dura := 1.2
var _t := 0.0
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _eje := PackedVector3Array()
var _giro := PackedFloat32Array()
var _talla := PackedFloat32Array()
var _base: Array[Basis] = []
static var _malla: ArrayMesh
static var _q: ShaderMaterial


static func malla() -> ArrayMesh:
	if _malla == null:
		_malla = IdoloTalla.new(1.0, 5).bloque([IdoloTalla.teja(0.62, 0.50, -0.42, 0.14), IdoloTalla.teja(1.06, 0.92, 0.02, 0.24), IdoloTalla.teja(0.56, 0.60, 0.46, 0.14)], IdoloTalla.PIEDRA, true, 0.12).malla()
		_q = IdoloMano.pintura(0.0055)
	return _malla


## trozos: [[donde, velocidad, tamanno], ...]
static func lanza(padre: Node3D, trozos: Array, dura_ := 1.2) -> IdoloCascotes:
	var g := IdoloCascotes.new()
	g.dura = dura_
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true        # sin colores, en Compatibilidad el del vertice llega a cero
	m.use_custom_data = true
	m.mesh = malla()
	m.instance_count = trozos.size()
	m.custom_aabb = AABB(Vector3(-12.0, -1.0, -12.0), Vector3(24.0, 14.0, 24.0))
	g.multimesh = m
	g.material_override = _q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var centro := Vector3.ZERO
	for t: Array in trozos:
		centro += t[0]
	centro /= maxf(1.0, trozos.size())
	centro.y = 0.0
	g.position = padre.to_local(centro)
	for i in trozos.size():
		var t: Array = trozos[i]
		g._p.append(t[0] - centro)
		g._v.append(t[1])
		g._talla.append(t[2])
		g._eje.append(Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)).normalized())
		g._giro.append(randf_range(3.0, 9.0))
		g._base.append(Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)))
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	g._coloca(0.0)
	padre.add_child(g)
	return g


## Corona de piedras que saltan alrededor de un punto del suelo. radio: a que distancia salen; fuerza: m/s
static func salta(padre: Node3D, donde: Vector3, cuantos: int, radio: float, fuerza: float, tam: float, dura_ := 1.1) -> IdoloCascotes:
	var lista := []
	for i in cuantos:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / cuantos
		var d := Vector3(cos(a), 0.0, sin(a))
		var k := randf_range(0.55, 1.25)
		lista.append([donde + d * radio * randf_range(0.7, 1.05) + Vector3.UP * 0.15, d * fuerza * randf_range(0.35, 0.7) + Vector3.UP * fuerza * randf_range(0.55, 1.1), tam * k])
	return lanza(padre, lista, dura_)


## Rajas con lava dentro que se abren desde un punto
static func rajas(padre: Node3D, donde: Vector3, radio: float, dura_: float, hoyo := 0.0) -> GeodaRaja:
	var g := GeodaRaja.crater(padre, donde, radio, dura_, hoyo)
	g._q.set_shader_parameter("tinta", Color(0.10, 0.055, 0.075))
	g._q.set_shader_parameter("fondo", LAVA)
	return g


## Golpe pesado en el suelo: rajas, piedras, polvo y la onda. fuerza: 1 un punno, 2 la palma, 3 la mascara
static func machaca(padre: Node3D, donde: Vector3, radio: float, fuerza := 1.0, dura_ := 0.9) -> void:
	rajas(padre, donde, radio, dura_)
	salta(padre, donde, 7 + int(4.0 * fuerza), radio * 0.42, 4.6 + 1.3 * fuerza, 0.20 + 0.09 * fuerza, 0.95 + 0.15 * fuerza)
	Efectos.aro(padre, donde, radio * 1.15, LAVA, 0.40 + 0.05 * fuerza, 0.16)
	Efectos.humo(padre, donde + Vector3.UP * 0.12, POLVO, 7 + int(3.0 * fuerza), 0.24 + 0.09 * fuerza, 3.4 + 1.4 * fuerza, 0.7 + 0.08 * fuerza, 0.5)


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
		var suelo := _talla[i] * 0.36
		if p.y < suelo and v.y < 0.0:
			p.y = suelo
			v = Vector3(v.x * 0.5, -v.y * 0.26 if v.y < -2.0 else 0.0, v.z * 0.5)
			_giro[i] *= 0.35
		_p[i] = p
		_v[i] = v
		_base[i] = (Basis(_eje[i], _giro[i] * dt) * _base[i]).orthonormalized()
		var k := 1.0 - smoothstep(dura - ENCOGE - 0.012 * i, dura - 0.012 * i, _t)
		multimesh.set_instance_transform(i, Transform3D(_base[i].scaled(Vector3.ONE * _talla[i] * maxf(0.001, k)), p))
