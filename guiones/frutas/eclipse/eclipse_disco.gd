class_name EclipseDisco
extends MeshInstance3D
## Un astro de borde duro (eclipse, sol, suelo ardiendo o aro). De pie mira hacia +Z; tumbado, hacia arriba.
## Se dibuja con sombreadores/eclipse_disco.gdshader; las medidas van en metros.

static var _de_pie: QuadMesh
static var _tumbado: PlaneMesh

var pintura := ShaderMaterial.new()
var _t := randf() * 10.0


static func crea(radio: float, corona: float, modo := 0.0, tumbado := false, puntas := 16.0) -> EclipseDisco:
	if _de_pie == null:
		_de_pie = QuadMesh.new()
		_de_pie.size = Vector2(2.0, 2.0)
		_tumbado = PlaneMesh.new()
		_tumbado.size = Vector2(2.0, 2.0)
	var d := EclipseDisco.new()
	d.mesh = _tumbado if tumbado else _de_pie
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lado := radio + corona * 1.7 + 0.35
	d.scale = Vector3(lado, 1.0, lado) if tumbado else Vector3(lado, lado, 1.0)
	d.pintura.shader = load("res://sombreadores/eclipse_disco.gdshader")
	d.pon("lado", lado)
	d.pon("radio", radio)
	d.pon("corona", corona)
	d.pon("modo", modo)
	d.pon("puntas", puntas)
	d.material_override = d.pintura
	d.extra_cull_margin = lado
	return d


func pon(que: String, cuanto: Variant) -> void:
	pintura.set_shader_parameter(que, cuanto)


func _process(dt: float) -> void:
	_t += dt
	pintura.set_shader_parameter("reloj", _t)
