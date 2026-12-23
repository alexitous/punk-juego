class_name MarcasNimbo
extends MultiMeshInstance3D
## Avisos y quemaduras en el suelo de los rayos que caen del cielo, en una sola llamada de dibujo. Se crea y se borra solo.
## MarcasNimbo.de(mundo).marca(donde, radio, segundos de aviso, segundos de quemadura)

const CABEN := 10

static var _plano: PlaneMesh
static var _pintura: ShaderMaterial
static var _reloj := 0.0
static var _vivo: MarcasNimbo

var _i := 0
var _hasta := 0.0


static func de(mundo: Node) -> MarcasNimbo:
	if not is_instance_valid(_vivo) or _vivo.is_queued_for_deletion() or _vivo.get_parent() != mundo:
		_vivo = _hazlo()
		mundo.add_child(_vivo)
	return _vivo


static func _hazlo() -> MarcasNimbo:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE * 2.3
		_pintura = ShaderMaterial.new()
		_pintura.shader = load("res://sombreadores/nimbo_marca.gdshader")
	var r := MarcasNimbo.new()
	r.multimesh = MultiMesh.new()
	r.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	r.multimesh.use_custom_data = true
	r.multimesh.mesh = _plano
	r.multimesh.instance_count = CABEN
	for i in CABEN:
		r.multimesh.set_instance_custom_data(i, Color(-99.0, 0.01, 0.01, 0.0))
	r.material_override = _pintura
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	r._hasta = _reloj
	return r


static func muestra(padre: Node3D) -> void:
	var r := _hazlo()
	padre.add_child(r)
	r.set_process(false)
	r.marca(Vector3.ZERO, 0.4, 0.0, 999.0)


func marca(donde: Vector3, radio: float, avisa: float, quema := 0.7) -> void:
	multimesh.set_instance_transform(_i, Transform3D(Basis.from_scale(Vector3(radio, 1.0, radio)), Vector3(donde.x, 0.014 + 0.0015 * _i, donde.z)))
	multimesh.set_instance_custom_data(_i, Color(_reloj, avisa, quema, randf()))
	_i = (_i + 1) % CABEN
	_hasta = maxf(_hasta, _reloj + avisa + quema)


func _process(dt: float) -> void:
	_reloj += dt
	_pintura.set_shader_parameter("reloj", _reloj)
	if _reloj > _hasta + 0.5:
		queue_free()
