class_name ComunSuelo
extends MeshInstance3D
## Dibujos del suelo que comparten las frutas de los moldes: la marca de lo que va a caer, el carril por el que va a pasar algo, sombras, grietas y hoyos.
## Un solo sombreador para todos (comun_suelo.gdshader). Se mueven y se borran con quien los pone.

enum { CHARCO, MARCA, CARRIL, SOMBRA, GRIETA, HOYO }

const ALTO := 0.018

static var _plano: PlaneMesh


static func plano() -> PlaneMesh:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2.ONE
	return _plano


static func pinta(tipo: int, color: Color, oscuro: Color, claro: Color) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/comun_suelo.gdshader")
	q.set_shader_parameter("tipo", tipo)
	q.set_shader_parameter("color", color)
	q.set_shader_parameter("oscuro", oscuro)
	q.set_shader_parameter("claro", claro)
	return q


static func crea(tipo: int, lado: Vector2, color: Color, oscuro := Color(-1, 0, 0), claro := Color(-1, 0, 0)) -> ComunSuelo:
	var s := ComunSuelo.new()
	s.mesh = plano()
	s.scale = Vector3(lado.x, 1.0, lado.y)
	s.position.y = ALTO
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.material_override = pinta(tipo, color, color.darkened(0.35) if oscuro.r < 0.0 else oscuro, color.lightened(0.45) if claro.r < 0.0 else claro)
	s.pon("lado", lado)
	return s


## Donde va a caer algo de ese radio. `avance`, de 0 a 1, lo que falta para que caiga
static func marca(radio: float, color: Color) -> ComunSuelo:
	return crea(MARCA, Vector2.ONE * radio * 2.0 / 0.93, color)


## Franja por la que va a pasar algo: de `a` hacia `va`, tan larga y tan ancha
static func carril(a: Vector3, va: Vector3, largo: float, ancho: float, color: Color) -> ComunSuelo:
	var s := crea(CARRIL, Vector2(ancho, largo), color)
	s.position = Vector3(a.x, ALTO, a.z) + va * largo * 0.5
	s.rotation.y = atan2(-va.x, -va.z)
	return s


static func sombra(radio: float) -> ComunSuelo:
	return crea(SOMBRA, Vector2.ONE * radio * 2.0, Comun.TINTA)


static func grieta(radio: float) -> ComunSuelo:
	var s := crea(GRIETA, Vector2.ONE * radio * 2.0, Comun.TINTA)
	s.pon("semilla", randf() * 10.0)
	return s


static func hoyo(radio: float, aro: Color, hondo: Color) -> ComunSuelo:
	return crea(HOYO, Vector2.ONE * radio * 2.0 / 0.90, aro, hondo)


func pon(que: String, v: Variant) -> void:
	(material_override as ShaderMaterial).set_shader_parameter(que, v)


## Se seca y se borra sola
func despide(dura := 0.4) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void: pon("seca", v), 0.0, 1.0, dura)
	t.tween_callback(queue_free)
