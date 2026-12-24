class_name Amarre
extends Node3D
## El bote que espera en el muelle, con la vela recogida, meciendose. Va a lo largo del borde, o donde y como diga la ficha de la isla ("bote" y "proa").

const APARTA := 3.9            ## metros del sitio en que se embarca al centro del bote
const DENTRO := 3.6            ## con la camara mas cerca que esto no se dibuja: taparia la pantalla con la borda

var _alto := 0.0
var _reloj := 0.0


static func pon(padre: Node3D, isla: String, nivel_del_mar: float) -> Amarre:
	var f := Islas.ficha(isla)
	var a := Amarre.new()
	var donde: Vector3 = f.get("bote", f["muelle"] + Islas.al_mar(isla) * APARTA)
	a._alto = nivel_del_mar
	a.position = Vector3(donde.x, nivel_del_mar, donde.z)
	a.rotation.y = f.get("proa", f["mira"] + PI * 0.5)
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	a.add_child(Mar.bote())
	padre.add_child(a)
	return a


func _process(dt: float) -> void:
	_reloj += dt
	position.y = _alto + 0.05 * sin(_reloj * 1.3)
	var n: Node3D = get_child(0)
	n.rotation.x = 0.020 * sin(_reloj * 0.9)
	n.rotation.z = 0.045 * sin(_reloj * 1.1 + 0.7)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var p := to_local(cam.global_position)
		n.visible = Vector2(p.x * 1.5, p.z).length() > DENTRO or p.y > 5.0
