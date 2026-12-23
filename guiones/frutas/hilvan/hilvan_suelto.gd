class_name HilvanSuelto
extends MeshInstance3D
## Algo que se ha soltado (un parche descosido, la aguja que rebota): vuela dando vueltas, cae, bota una vez y encoge.

const GRAVEDAD := 13.0
const ENCOGE := 0.28

var va := Vector3.ZERO
var giro := Vector3(6.0, 4.0, 3.0)
var dura := 0.8
var roce := 0.0                ## 0 un hierro; 2 un trapo, que flota
var _t := 0.0


static func lanza(mundo: Node3D, malla: Mesh, desde: Transform3D, va_: Vector3, dura_ := 0.8, roce_ := 0.0, grosor := 0.0032) -> HilvanSuelto:
	var s := HilvanSuelto.new()
	s.mesh = malla
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.set_surface_override_material(0, HilvanPiezas.pintura(grosor))
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.va = va_
	s.dura = dura_
	s.roce = roce_
	s.giro = Vector3(randf_range(4.0, 9.0), randf_range(-5.0, 5.0), randf_range(-7.0, 7.0))
	s.transform = mundo.global_transform.affine_inverse() * desde
	mundo.add_child(s)
	return s


func _process(dt: float) -> void:
	_t += dt
	va.y -= GRAVEDAD * dt
	va *= exp(-roce * dt)
	global_position += va * dt
	if global_position.y < 0.06 and va.y < 0.0:
		global_position.y = 0.06
		va = Vector3(va.x * 0.5, -va.y * 0.35, va.z * 0.5)
		giro *= 0.45
	var k := 1.0 - smoothstep(dura - ENCOGE, dura, _t)
	var b := Basis.from_euler(giro * dt) * global_basis.orthonormalized()
	global_basis = b.scaled(Vector3.ONE * maxf(k, 0.01))
	if _t >= dura:
		queue_free()
