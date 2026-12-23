class_name VerbenaPedazos
extends Node3D
## Los siete picos de la pinata rota: salen cada uno por su lado dando vueltas, rebotan y encogen.

const VIVE := 1.9

var _t := 0.0
var _p: Array[Vector3] = []
var _v: Array[Vector3] = []
var _eje: Array[Vector3] = []
var _b: Array[Basis] = []
var _m: MultiMeshInstance3D


static func lanza(padre: Node, donde: Transform3D) -> void:
	var n := VerbenaPedazos.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n._m = VerbenaPiezas.varias("pico", 7)
	n.add_child(n._m)
	for i in 7:
		var a := TAU * i / 7.0
		var b := donde.basis.orthonormalized() * Basis(Vector3.BACK, -a)
		n._b.append(b)
		n._p.append(donde.origin + b.y * 0.25)
		n._v.append(b.y * randf_range(3.2, 5.0) + Vector3(randf_range(-1.2, 1.2), 3.2, randf_range(-1.2, 1.2)))
		n._eje.append(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized())
	n._pinta(0.0)
	padre.add_child(n)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	if _t >= VIVE:
		queue_free()
		return
	_pinta(dt)


func _pinta(dt: float) -> void:
	var talla := 0.92 * (1.0 - smoothstep(VIVE - 0.35, VIVE, _t))
	for i in 7:
		_v[i].y -= 14.0 * dt
		_p[i] += _v[i] * dt
		if _p[i].y < 0.14 and _v[i].y < 0.0:
			_p[i].y = 0.14
			_v[i] = Vector3(_v[i].x * 0.6, -_v[i].y * 0.45, _v[i].z * 0.6)
		_b[i] = Basis(_eje[i], _v[i].length() * 1.6 * dt) * _b[i]
		_m.multimesh.set_instance_transform(i, Transform3D(_b[i].orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(talla, 0.001)), _p[i]))
