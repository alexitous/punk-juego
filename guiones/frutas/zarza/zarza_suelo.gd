class_name ZarzaSuelo
extends MeshInstance3D
## Marca en el suelo debajo de una planta: tierra removida, grietas, agujero y aro. Una llamada de dibujo.

static var _plano: PlaneMesh

var abre := 1.0:
	set(v):
		abre = v
		material_override.set_shader_parameter("abre", v)
var borra := 0.0:
	set(v):
		borra = v
		material_override.set_shader_parameter("borra", v)


## datos: radio, tierra, hueco, aro, ramas, gordo, color, color_aro (los del sombreador)
static func crea(lado: float, datos := {}, abre_ := 1.0) -> ZarzaSuelo:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE
	var s := ZarzaSuelo.new()
	s.mesh = _plano
	s.scale = Vector3(lado, 1.0, lado)
	s.position.y = 0.013
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/zarza_suelo.gdshader")
	m.set_shader_parameter("lado", lado)
	m.set_shader_parameter("giro", randf())
	for k: String in datos:
		m.set_shader_parameter(k, datos[k])
	s.material_override = m
	s.abre = abre_
	return s
