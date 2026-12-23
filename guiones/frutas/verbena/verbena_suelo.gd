class_name VerbenaSuelo
extends MeshInstance3D
## Marca en el suelo de la fruta Verbena: el abanico por donde saldra el confeti, el charco de nata o el corro de banderines. Una llamada de dibujo.

enum { ABANICO, NATA, BANDERINES }

static var _plano: PlaneMesh

var abre := 1.0:
	set(v):
		abre = v
		material_override.set_shader_parameter("abre", v)
var borra := 0.0:
	set(v):
		borra = v
		material_override.set_shader_parameter("borra", v)


static func crea(modo: int, radio: float, abre_ := 1.0) -> VerbenaSuelo:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE
	var s := VerbenaSuelo.new()
	var lado := radio * 2.0 + 0.4
	s.mesh = _plano
	s.scale = Vector3(lado, 1.0, lado)
	s.position.y = 0.014
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/verbena_suelo.gdshader")
	m.set_shader_parameter("modo", modo)
	m.set_shader_parameter("lado", lado)
	m.set_shader_parameter("radio", radio)
	m.set_shader_parameter("semilla", randf())
	s.material_override = m
	s.abre = abre_
	return s


static func muestra(padre: Node3D) -> void:
	padre.add_child(crea(NATA, 1.0))
