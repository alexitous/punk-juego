class_name Bandera
extends Node3D
## La bandera de un barco: ondea en lo alto de su driza y, si lo toman, baja. Una malla de tela que se dobla a mano, sin sombreador propio. El origen, en cubierta

const LARGO := 2.6
const ANCHO := 1.5
const TRAMOS := 9
const ALTO := 7.4              ## de su centro
const ABAJO := 1.5

static var _tela: ArrayMesh

var _panos: Array[MeshInstance3D] = []
var _alto := ALTO
var _dura := 0.0
var _u := 0.0
var _reloj := randf() * 5.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := Armeria.pintura()
	for i in TRAMOS:      # tiras de tela, una detras de otra: cada una gira un poco mas que la anterior
		var m := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(LARGO / TRAMOS * 1.08, ANCHO, 0.02)
		m.mesh = q
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_panos.append(m)


func baja(segundos: float) -> void:
	_dura = segundos


func _process(dt: float) -> void:
	_reloj += dt
	if _dura > 0.0 and _u < 1.0:
		_u = minf(1.0, _u + dt / _dura)
		_alto = lerpf(ALTO, ABAJO, _u * _u * (3.0 - 2.0 * _u))
	var viento := 1.0 - 0.8 * _u
	var p := Vector3(0.0, _alto, 0.0)
	for i in TRAMOS:
		var a := (0.55 * sin(_reloj * 5.2 - i * 0.75) * (0.25 + 0.75 * i / TRAMOS)) * viento + 1.1 * (1.0 - viento) * sin(i * 1.4)
		var va := Vector3(cos(a), -0.10 * i * (1.0 - viento) - 0.03 * i, sin(a)).normalized()
		_panos[i].position = p + va * (LARGO / TRAMOS * 0.5)
		_panos[i].rotation = Vector3(0.0, -a, 0.0)
		p += va * (LARGO / TRAMOS)
