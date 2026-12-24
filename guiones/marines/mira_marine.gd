class_name MiraMarine
extends MeshInstance3D
## La linea que avisa de que un marine apunta al jugador: a rayas mientras lo sigue; entera y encendida cuando ya no se mueve y va a disparar.

const GRUESO := 0.022

static var _caja: BoxMesh
static var _sombreador: Shader

var _q := ShaderMaterial.new()


func _init() -> void:
	if _caja == null:
		_caja = BoxMesh.new()
		_caja.size = Vector3.ONE
		_sombreador = load("res://sombreadores/mira_marine.gdshader")
	mesh = _caja
	_q.shader = _sombreador
	_q.render_priority = 1
	material_override = _q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## sale: 0..1, lo que se ha estirado. fija: 0 lo sigue, 1 ya no
func pon(desde: Vector3, hasta: Vector3, sale: float, fija: float) -> void:
	var d := hasta - desde
	var largo := d.length()
	if largo < 0.2:
		visible = false
		return
	var g := GRUESO * (1.0 + 0.9 * fija)
	global_transform = Transform3D(Basis.looking_at(d / largo, Vector3.UP if absf(d.y) < largo * 0.95 else Vector3.RIGHT).scaled_local(Vector3(g, g, largo)), (desde + hasta) * 0.5)
	_q.set_shader_parameter("largo", largo)
	_q.set_shader_parameter("sale", sale)
	_q.set_shader_parameter("fija", fija)
	visible = true


func quita() -> void:
	visible = false


static func muestra(padre: Node3D) -> void:
	var m := MiraMarine.new()
	m.top_level = false
	padre.add_child(m)
	m.scale = Vector3(0.1, 0.1, 1.0)
	m.visible = true
