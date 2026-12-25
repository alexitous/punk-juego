class_name Delfines
extends Node3D
## De vez en cuando, tres delfines acompannan al barco un rato, saltando a su lado. Son una malla que da vueltas como una rueda medio hundida: el agua tapa lo de abajo.

const RUEDA := 3.4             ## radio del salto, antes de agrandarlos
const GRANDES := 1.6           ## mas de lo que tocaria: se miran en un movil, desde lo alto de la popa
const HONDO := 2.42 * GRANDES  ## lo que queda el eje por debajo del agua
const CADA := 46.0             ## segundos entre visita y visita...
const DURA := 13.0             ## ...y lo que se quedan

var _ruedas: Array[MeshInstance3D] = []
var _t := 26.0
var _lado := 1.0


func _init(mat: Material) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := figura(mat)
	for i in 3:
		var q := MeshInstance3D.new()
		q.mesh = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.scale = Vector3.ONE * GRANDES
		add_child(q)
		_ruedas.append(q)
	visible = false


## Uno solo, tumbado sobre el arco del salto y mirando hacia -Z cuando esta arriba
static func figura(mat: Material) -> ArrayMesh:
	var t := TallerMar.new()
	var gris := Color(0.60, 0.79, 0.93)
	var claro := Color(0.98, 1.0, 1.0)
	var n := 8
	var grueso := [0.05, 0.20, 0.30, 0.33, 0.30, 0.22, 0.13, 0.07, 0.05]
	for i in n:
		for k in 8:
			var p := func(j: int, a: int) -> Vector3:
				var s := (float(j) / n - 0.45) * 0.80      # radianes sobre la rueda
				var r := RUEDA + float(grueso[j]) * sin(TAU * a / 8.0)
				return Vector3(float(grueso[j]) * 0.85 * cos(TAU * a / 8.0), r * cos(s), r * sin(s))
			t.cara(p.call(i, k + 1), p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), claro if k in [5, 6] else gris, 0.0)
	var en := func(s: float, r: float, x: float) -> Vector3: return Vector3(x, r * cos(s), r * sin(s))
	for q: Array in [[en.call(-0.02, RUEDA + 0.28, 0.0), en.call(0.12, RUEDA + 0.62, 0.0), en.call(0.12, RUEDA + 0.24, 0.0)],
			[en.call(0.42, RUEDA, 0.0), en.call(0.56, RUEDA + 0.05, 0.42), en.call(0.50, RUEDA, 0.0)], [en.call(0.42, RUEDA, 0.0), en.call(0.50, RUEDA, 0.0), en.call(0.56, RUEDA + 0.05, -0.42)],
			[en.call(-0.10, RUEDA - 0.12, 0.24), en.call(0.02, RUEDA - 0.42, 0.52), en.call(0.02, RUEDA - 0.14, 0.24)], [en.call(-0.10, RUEDA - 0.12, -0.24), en.call(0.02, RUEDA - 0.14, -0.24), en.call(0.02, RUEDA - 0.42, -0.52)]]:
		t.triangulo(q[0], q[1], q[2], gris)
		t.triangulo(q[1], q[0], q[2], gris)
	return t.malla(mat)


func sigue(barco: Vector3, rumbo: float, corre: float, dt: float) -> void:
	_t += dt
	if _t > CADA:
		_t = 0.0
		_lado = -_lado
	var estan := _t < DURA and corre > 0.5
	if visible != estan and (estan or _t >= DURA or corre < 0.2):
		visible = estan
	if not visible:
		return
	var entra := smoothstep(0.0, 1.6, _t) * (1.0 - smoothstep(DURA - 1.8, DURA, _t))
	position = barco * Vector3(1.0, 0.0, 1.0)
	rotation.y = rumbo + PI
	for i in 3:
		var q := _ruedas[i]
		q.position = Vector3(_lado * (4.6 + 2.3 * i), -HONDO - (1.0 - entra) * 5.0, -14.0 + 4.6 * i + 2.0 * sin(_t * 0.5 + i))      # por delante de la proa: en vertical, a los lados no se ve
		q.rotation.x = -(_t * 2.6 + i * 2.2)
