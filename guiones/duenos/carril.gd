class_name Carril
extends MeshInstance3D
## La franja del suelo por la que va a pasar una estocada: a rayas mientras sigue a su presa; entera y encendida cuando ya no se mueve. O por donde va a ir andando
## alguien hasta un sitio (`tiende`): entonces, siempre a rayas.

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
var _punto := Vector3.INF      ## el sitio, si es hasta un sitio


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
	_punto = Vector3.INF
	hacia = Vector3.ZERO


## De ese hasta alli, hasta que se quite
func tiende(de: Luchador, punto: Vector3, color: Color) -> void:
	sigue(de, null, 60.0, 1.0)
	_punto = punto
	_q.set_shader_parameter("busca", Vector3(color.r, color.g, color.b))


## Acaba antes: ahi hay algo con lo que topa
func llega(metros: float) -> void:
	_largo = maxf(0.6, metros)


func quita() -> void:
	_queda = 0.0
	_punto = Vector3.INF
	visible = false


func _process(dt: float) -> void:
	if _queda <= 0.0 or not is_instance_valid(_de):
		visible = false
		return
	_queda -= dt
	var a_un_sitio := _punto.is_finite()
	var fija := _queda <= SE_FIJA and not a_un_sitio
	if a_un_sitio or (not fija or hacia == Vector3.ZERO) and is_instance_valid(_a):
		var d := (_punto if a_un_sitio else _a.global_position) - _de.global_position
		d.y = 0.0
		if d.length() > 0.1:
			hacia = d.normalized()
		if a_un_sitio:
			_largo = maxf(0.2, d.length())
	if hacia == Vector3.ZERO:
		return
	var pies := _de.get_global_transform_interpolated().origin
	global_transform = Transform3D(Basis.looking_at(hacia, Vector3.UP).scaled_local(Vector3(ANCHO, 0.01, _largo)), Vector3(pies.x, maxf(0.0, pies.y) + 0.03, pies.z) + hacia * _largo * 0.5)
	_q.set_shader_parameter("largo", _largo)
	_q.set_shader_parameter("sale", 1.0 if a_un_sitio else clampf((_dura - _queda) / maxf(0.05, _dura - SE_FIJA), 0.0, 1.0))
	_q.set_shader_parameter("fija", 1.0 if fija else 0.0)
	visible = true


static func dibujo() -> Carril:
	var c := Carril.new()
	c.top_level = false
	c.scale = Vector3(0.1, 0.1, 1.0)
	c.visible = true
	c.set_process(false)
	return c
