class_name Apunte
extends MeshInstance3D
## Aro en el suelo para las habilidades que se apuntan manteniendo pulsado. Va sobre el blanco si lo hay;
## si no, sale al frente de la camara y se aleja hasta el alcance. Se crea al pulsar y se borra al soltar.
## var a := Apunte.crea(jugador, 3.0, color, 14.0)   ...   var donde := a.punto(); a.queue_free()

const CERCA := 3.5
const TARDA := 1.1         ## segundos en llegar al alcance

var quien: Jugador
var radio := 3.0
var alcance := 14.0
var blanco: Luchador       ## sobre quien esta, o null
var _t := 0.0
static var _plano: PlaneMesh


static func crea(quien_: Jugador, radio_: float, color: Color, alcance_ := 14.0) -> Apunte:
	var a := _hazlo(radio_, color)
	a.quien = quien_
	a.alcance = alcance_
	a.position = quien_.global_position + Vector3(-sin(quien_.camara.guinada), 0.0, -cos(quien_.camara.guinada)) * CERCA
	a.position.y = 0.016
	quien_.get_parent().add_child(a)
	a.set_physics_process(true)
	return a


static func _hazlo(radio_: float, color: Color) -> Apunte:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.2, 2.2)
	var a := Apunte.new()
	a.radio = radio_
	a.mesh = _plano
	a.scale = Vector3(radio_, 1.0, radio_)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/apunte.gdshader")
	q.set_shader_parameter("color", color)
	q.set_shader_parameter("radio", radio_)
	a.material_override = q
	return a


## Copia quieta para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	padre.add_child(_hazlo(1.0, Color.WHITE))


func _ready() -> void:
	set_physics_process(quien != null)


func punto() -> Vector3:
	return Vector3(global_position.x, 0.0, global_position.z)


func _physics_process(dt: float) -> void:
	_t += dt
	blanco = quien.blanco(alcance)
	var meta: Vector3
	if blanco != null:
		meta = blanco.global_position + blanco.velocity * 0.15
	else:
		var frente := Vector3(-sin(quien.camara.guinada), 0.0, -cos(quien.camara.guinada))
		meta = quien.global_position + frente * lerpf(CERCA, alcance, clampf(_t / TARDA, 0.0, 1.0))
	meta.y = 0.016
	global_position = global_position.lerp(meta, 1.0 - exp(-18.0 * dt))
