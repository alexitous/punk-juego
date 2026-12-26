class_name CaracolPlasta
extends Node3D
## La baba pegada en la cara del que la recibe: resbala despacio y se cae.

const DURA := 1.2

var en: Luchador
var _t := 0.0
var _lado := Vector3.BACK      ## por donde le llego
var _malla: MeshInstance3D


static func pon(e: Luchador, de: Vector3) -> void:
	for n in e.get_tree().get_nodes_in_group("caracol_plasta"):
		if (n as CaracolPlasta).en == e:
			(n as CaracolPlasta)._t = 0.0
			return
	var p := CaracolPlasta.new()
	p.en = e
	p._lado = Comun.llano(de).normalized() if Comun.llano(de).length() > 0.1 else Vector3.BACK
	p.add_to_group("caracol_plasta")
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p._malla = ComunMalla.pieza(CaracolPiezas.plasta(), 0.0050)
	p.add_child(p._malla)
	p.rotation.y = atan2(p._lado.x, p._lado.z)
	e.get_parent().add_child(p)
	p._sigue()


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(en) or not en.is_inside_tree() or not en.en_pie() or en.preso or _t > DURA:
		queue_free()
		return
	_sigue()


func _sigue() -> void:
	var u := clampf(_t / DURA, 0.0, 1.0)
	global_position = en.get_global_transform_interpolated().origin + _lado * (en.radio * 0.75) + Vector3.UP * (en.alto * 0.86 - 0.5 * u * u)
	var bota := 0.35 * maxf(0.0, 1.0 - _t / 0.16)
	_malla.scale = Vector3(1.0 + bota, (1.0 - bota) * (1.0 + 0.45 * u), 1.0) * (1.0 - smoothstep(0.82, 1.0, u)) + Vector3.ONE * 0.001
