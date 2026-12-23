class_name TintaColumna
extends MeshInstance3D
## Columna de tinta que brota del suelo, se abre en dedos y se deshace. Solo dibujo.

const BROTA := 0.13
const AGUANTA := 0.10
const CAE := 0.42

static var _malla: ArrayMesh

var _t := 0.0
var _q: ShaderMaterial


static func brota(padre: Node, donde: Vector3, alto := 2.5, radio := 0.55) -> void:
	var c := _hazlo(alto, radio)
	c.position = (padre as Node3D).to_local(donde)
	padre.add_child(c)


static func _hazlo(alto: float, radio: float) -> TintaColumna:
	if _malla == null:
		var p := PackedVector2Array()
		for i in 13:
			p.append(Vector2(1.0, i / 12.0))
		_malla = Tintero.torno(p, 28)
		_malla.custom_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 5, 6))
	var c := TintaColumna.new()
	c.mesh = _malla
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c._q = Tintero.pintura("columna")
	c._q.set_shader_parameter("alto", alto)
	c._q.set_shader_parameter("radio", radio)
	c._q.set_shader_parameter("semilla", randf())
	c._q.set_shader_parameter("sube", 0.05)
	c.material_override = c._q
	return c


static func muestra(padre: Node3D) -> void:
	var c := _hazlo(1.0, 0.5)
	c._q.set_shader_parameter("sube", 1.0)
	padre.add_child(c)
	c.set_process(false)


func _process(dt: float) -> void:
	_t += dt
	var cae := (_t - BROTA - AGUANTA) / CAE
	if cae >= 1.0:
		queue_free()
		return
	var u := clampf(_t / BROTA, 0.0, 1.0)
	_q.set_shader_parameter("sube", 1.0 - (1.0 - u) * (1.0 - u) + 0.10 * sin(u * PI))
	_q.set_shader_parameter("cae", clampf(cae, 0.0, 1.0))
