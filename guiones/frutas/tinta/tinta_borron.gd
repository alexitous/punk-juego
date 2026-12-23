class_name TintaBorron
extends MeshInstance3D
## Mancha de tinta en el suelo. `crea` devuelve una que gobierna su duenno con `pon`; `deja` pone una que se seca y se borra sola.

const MARGEN := 1.35

var _q: ShaderMaterial
var _edad := 0.0
var _nace := 0.18
var _dura := 1.0
var _seca := 0.8


static func crea(radio: float, prioridad := 0) -> TintaBorron:
	var b := TintaBorron.new()
	b.mesh = Tintero.plano()
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b._q = Tintero.pintura("borron")
	b._q.render_priority = prioridad
	b._q.set_shader_parameter("semilla", randf())
	b.material_override = b._q
	b.position.y = 0.012 + 0.002 * prioridad
	b.talla(radio)
	b.pon(0.0, 0.0)
	return b


## Se extiende en `nace` segundos, aguanta `dura` y se retira en `seca`
static func deja(padre: Node, donde: Vector3, radio: float, dura := 0.5, seca := 0.9, nace := 0.14) -> TintaBorron:
	var b := crea(radio)
	b._nace = nace
	b._dura = dura
	b._seca = seca
	b.position = (padre as Node3D).to_local(Vector3(donde.x, b.position.y, donde.z))
	padre.add_child(b)
	return b


static func muestra(padre: Node3D) -> void:
	var b := crea(1.0)
	b.pon(1.0, 0.1)
	padre.add_child(b)
	b.set_process(false)


func talla(radio: float) -> void:
	scale = Vector3(radio * MARGEN, 1.0, radio * MARGEN)
	_q.set_shader_parameter("radio", radio)


func pon(nace: float, seca: float) -> void:
	_q.set_shader_parameter("nace", nace)
	_q.set_shader_parameter("seca", seca)


func ondas(cuanto: float) -> void:
	_q.set_shader_parameter("ondas", cuanto)


func _process(dt: float) -> void:
	_edad += dt
	var s := (_edad - _nace - _dura) / _seca
	if s >= 1.0:
		queue_free()
		return
	pon(clampf(_edad / _nace, 0.0, 1.0), maxf(0.0, s))
