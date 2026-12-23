class_name AbismoCorona
extends MeshInstance3D
## Corona de agua que revienta del suelo, se abre en dedos y cae. Solo dibujo; se borra sola.

const LUZ := Color(0.55, 0.98, 0.80)
const AGUA := Color(0.10, 0.40, 0.42)

var dura := 0.9
var _t := 0.0


static func lanza(padre: Node, donde: Vector3, radio: float, alto: float, dura_ := 0.9, dedos := 11.0, valle := 0.28) -> void:
	var c := _hazla(radio, alto, dedos)
	c.material_override.set_shader_parameter("valle", valle)
	c.dura = dura_
	c.position = (padre as Node3D).to_local(Vector3(donde.x, maxf(donde.y, 0.0), donde.z))
	padre.add_child(c)


static func _hazla(radio: float, alto: float, dedos: float) -> AbismoCorona:
	var c := AbismoCorona.new()
	c.mesh = AbismoMalla.corona()
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c.extra_cull_margin = radio * 1.5
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/abismo_corona.gdshader")
	q.set_shader_parameter("radio", radio)
	q.set_shader_parameter("alto", alto)
	q.set_shader_parameter("dedos", dedos)
	q.set_shader_parameter("semilla", randf())
	q.set_shader_parameter("t", 0.02)
	c.material_override = q
	return c


static func muestra(padre: Node3D) -> void:
	var c := _hazla(1.0, 1.0, 9.0)
	c.material_override.set_shader_parameter("t", 0.4)
	padre.add_child(c)
	c.set_process(false)


## Goterones: las bolas de dibujo de siempre, del color del agua
static func gotas(padre: Node, donde: Vector3, cuantas := 8, tam := 0.16, fuerza := 4.0, dura_ := 0.6) -> void:
	Efectos.humo(padre, donde, AGUA, cuantas, tam, fuerza, dura_, -7.0)


func _process(dt: float) -> void:
	_t += dt
	if _t >= dura:
		queue_free()
		return
	material_override.set_shader_parameter("t", _t / dura)
