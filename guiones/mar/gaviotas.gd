class_name Gaviotas
extends Node3D
## Cinco gaviotas que dan vueltas cerca del barco o de la isla de al lado: una sola malla que gira, y las alas las mueve mar_pieza.gdshader.

const CUANTAS := 5
const RADIO := 17.0

var _malla := MeshInstance3D.new()
var _va := Vector2.ZERO
var _t := 0.0


func _init(mat: Material) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_malla.mesh = bandada(mat)
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)


static func bandada(mat: Material) -> ArrayMesh:
	var t := TallerMar.new()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var blanco := Color(0.99, 0.99, 1.0)
	var gris := Color(0.74, 0.78, 0.88)
	for i in CUANTAS:
		var a := TAU * i / CUANTAS + r.randf_range(-0.4, 0.4)
		var c := Vector3(cos(a), 0.0, sin(a)) * RADIO * r.randf_range(0.55, 1.1) + Vector3.UP * r.randf_range(-2.0, 3.0)
		t.m = Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.35), c)      # vuela hacia -Z, tumbada hacia dentro
		blanco.a = float(i) / CUANTAS
		gris.a = blanco.a
		t.bola(Vector3.ZERO, Vector3(0.14, 0.14, 0.48), blanco)
		t.alas(blanco, gris)
	return t.malla(mat)


func sigue(barco: Vector3, vel: Vector2, dt: float) -> void:
	_t += dt
	var meta := Vector2(barco.x, barco.z) + vel * 2.6      # van con el, algo por delante
	if _va.distance_to(meta) > 260.0:
		_va = meta
	_va = _va.lerp(meta + Vector2(sin(_t * 0.11), cos(_t * 0.07)) * 26.0, 1.0 - exp(-0.55 * dt))
	position = Vector3(_va.x, 13.0 + 3.0 * sin(_t * 0.23), _va.y)
	_malla.rotation.y = _t * 0.42
