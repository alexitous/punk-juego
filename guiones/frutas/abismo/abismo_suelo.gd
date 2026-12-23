class_name AbismoSuelo
extends MeshInstance3D
## Charco sin fondo en el suelo, de borde vivo. Con `bicho`, la sombra de la ballena nadando debajo. Una llamada de dibujo.

const ALTO := 0.017

static var _plano: PlaneMesh

var abre := 0.0:
	set(v):
		abre = v
		pon("abre", v)
var borra := 0.0:
	set(v):
		borra = v
		pon("borra", v)


## lado: metros del plano, que tiene que dar para el radio mas grande que vaya a tomar
static func crea(radio: float, lado: float, abre_ := 0.0) -> AbismoSuelo:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE
	var s := AbismoSuelo.new()
	s.mesh = _plano
	s.scale = Vector3(lado, 1.0, lado)
	s.position.y = ALTO
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/abismo_suelo.gdshader")
	q.set_shader_parameter("lado", lado)
	q.set_shader_parameter("radio", radio)
	q.set_shader_parameter("giro", randf() * TAU)
	s.material_override = q
	s.abre = abre_
	return s


func pon(que: String, v: Variant) -> void:
	material_override.set_shader_parameter(que, v)
