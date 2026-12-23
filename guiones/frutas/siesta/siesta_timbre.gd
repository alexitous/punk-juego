class_name SiestaTimbre
extends Node3D
## Lo que queda cuando revienta el despertador: rayos de ruido que salen en todas direcciones y las dos campanas, que saltan, botan y encogen.

const RAYOS := 10
const DURA := 0.50
const CAMPANAS := 1.15

var radio := 3.0
var roto := false              ## se ha partido sin llegar a sonar: solo caen las campanas
var _t := 0.0
var _rayos: MultiMeshInstance3D
var _campanas: MultiMeshInstance3D
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _g := PackedVector3Array()


static func crea(mundo: Node, donde: Vector3, radio_: float, roto_ := false) -> SiestaTimbre:
	var s := SiestaTimbre.new()
	s.radio = radio_
	s.roto = roto_
	s.position = donde
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not roto_:
		s._rayos = SiestaMalla.grupo(SiestaPiezas.rayo(), RAYOS, 0.0062)
		s._rayos.top_level = true
		s.add_child(s._rayos)
	s._campanas = SiestaMalla.grupo(SiestaPiezas.campana(), 2, 0.0056)
	s._campanas.top_level = true
	s.add_child(s._campanas)
	var a := randf() * TAU
	for i in 2:
		var d := Vector3(cos(a + PI * i), 0.0, sin(a + PI * i))
		s._p.append(donde + Vector3.UP * 1.25 + d * 0.25)
		s._v.append(d * randf_range(2.2, 3.4) + Vector3.UP * (3.0 if roto_ else 5.6))
		s._g.append(Vector3(randf_range(4.0, 9.0), randf() * 3.0, randf_range(-8.0, 8.0)))
	mundo.add_child(s)
	return s


func _process(dt: float) -> void:
	_t += dt
	if _t > CAMPANAS:
		queue_free()
		return
	for i in 2:
		var v := _v[i] + Vector3.DOWN * 15.0 * dt
		var p := _p[i] + v * dt
		if p.y < 0.14 and v.y < 0.0:
			p.y = 0.14
			v = Vector3(v.x * 0.6, -v.y * 0.42, v.z * 0.6)
			_g[i] *= 0.55
		_p[i] = p
		_v[i] = v
		var k := 1.0 - smoothstep(CAMPANAS - 0.25, CAMPANAS, _t)
		_campanas.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(_g[i] * _t).scaled(Vector3.ONE * maxf(k, 0.001)), p))
	if _rayos == null:
		return
	var c := get_viewport().get_camera_3d()
	if _t > DURA or c == null:
		_rayos.visible = false
		return
	var u := _t / DURA
	var lejos := lerpf(0.5, radio * 0.86, 1.0 - pow(1.0 - u, 2.4))
	for i in RAYOS:
		var a := TAU * (i + 0.5) / RAYOS
		var d := Vector3(cos(a), 0.30 if i % 2 == 0 else 0.05, sin(a))
		var p := global_position + Vector3.UP * 0.75 + d * lejos
		# apunta hacia fuera, tal como se ve en la pantalla
		var enpantalla := Vector2(d.dot(c.global_basis.x), d.dot(c.global_basis.y) + 0.0001)
		var k := (0.95 if i % 2 == 0 else 0.70) * smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.55, 1.0, u))
		_rayos.multimesh.set_instance_transform(i, Transform3D(c.global_basis * Basis(Vector3.BACK, enpantalla.angle()) * Basis.from_scale(Vector3(maxf(k, 0.001), maxf(k * (1.0 - 0.3 * u), 0.001), maxf(k, 0.001))), p))
