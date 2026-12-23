class_name HilvanSuelo
extends MeshInstance3D
## Marca de costura en el suelo. redondel(): zona tenida, con puntadas alrededor o sin ellas. corte(): la linea que va a cortar la tijera.

static var _plano: PlaneMesh

var pintura := ShaderMaterial.new()
var radio := 0.0


static func redondel(radio_: float, trazos := false, lleno := 0.10) -> HilvanSuelo:
	return _nuevo(radio_ + 0.25, {"forma": 0.0, "radio": radio_, "nace": 0.0, "trazos": float(trazos), "lleno": lleno})


static func corte(largo: float) -> HilvanSuelo:
	return _nuevo(largo + 0.3, {"forma": 1.0, "radio": largo, "nace": 0.0})


static func _nuevo(medio: float, ajustes: Dictionary) -> HilvanSuelo:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.0, 2.0)
	var m := HilvanSuelo.new()
	m.mesh = _plano
	m.radio = ajustes["radio"]
	m.scale = Vector3(medio, 1.0, medio)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.pintura.shader = load("res://sombreadores/hilvan_suelo.gdshader")
	m.pintura.set_shader_parameter("medio", medio)
	for k: String in ajustes:
		m.pintura.set_shader_parameter(k, ajustes[k])
	m.material_override = m.pintura
	return m


func pon(que: String, v: Variant) -> void:
	pintura.set_shader_parameter(que, v)


static func muestra(padre: Node3D) -> void:
	var m := redondel(1.0, true)
	m.pon("nace", 1.0)
	padre.add_child(m)
