class_name Carril
extends MeshInstance3D
## La franja del suelo por la que va a pasar una estocada: a rayas mientras sigue a su presa; entera y encendida cuando ya no se mueve.

const ANCHO := 1.5
const SE_FIJA := 0.36          ## segundos antes de salir en que ya no la sigue: es el rato para apartarse

static var _caja: BoxMesh

var hacia := Vector3.ZERO      ## por donde va

var _q := ShaderMaterial.new()
var _de: Luchador
var _a: Luchador
var _queda := 0.0
var _dura := 1.0
var _largo := 9.0


func _init() -> void:
	if _caja == null:
		_caja = BoxMesh.new()
		_caja.size = Vector3.ONE
	mesh = _caja
	_q.shader = load("res://sombreadores/mira_marine.gdshader")
	material_override = _q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func sigue(de: Luchador, a: Luchador, dura: float, largo: float) -> void:
	_de = de
	_a = a
	_queda = dura
	_dura = dura
	_largo = largo
	hacia = Vector3.ZERO


func quita() -> void:
	_queda = 0.0
	visible = false


func _process(dt: float) -> void:
	if _queda <= 0.0 or not is_instance_valid(_de):
		visible = false
		return
	_queda -= dt
	var fija := _queda <= SE_FIJA
	if (not fija or hacia == Vector3.ZERO) and is_instance_valid(_a):
		var d := _a.global_position - _de.global_position
		d.y = 0.0
		if d.length() > 0.1:
			hacia = d.normalized()
	if hacia == Vector3.ZERO:
		return
	var pies := _de.get_global_transform_interpolated().origin
	global_transform = Transform3D(Basis.looking_at(hacia, Vector3.UP).scaled_local(Vector3(ANCHO, 0.01, _largo)), Vector3(pies.x, maxf(0.0, pies.y) + 0.03, pies.z) + hacia * _largo * 0.5)
	_q.set_shader_parameter("largo", _largo)
	_q.set_shader_parameter("sale", clampf((_dura - _queda) / maxf(0.05, _dura - SE_FIJA), 0.0, 1.0))
	_q.set_shader_parameter("fija", 1.0 if fija else 0.0)
	visible = true


static func dibujo() -> Carril:
	var c := Carril.new()
	c.top_level = false
	c.scale = Vector3(0.1, 0.1, 1.0)
	c.visible = true
	c.set_process(false)
	return c
