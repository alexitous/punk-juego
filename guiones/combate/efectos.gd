class_name Efectos
extends RefCounted
## Efectos sueltos que se borran solos.

static var _trozo: Mesh
static var _pintura: StandardMaterial3D
static var _mengua: Curve


static func chispas(padre: Node, punto: Vector3, normal: Vector3, color: Color, cuantas := 12) -> void:
	if _trozo == null:
		var p := PrismMesh.new()
		p.size = Vector3(0.085, 0.10, 0.012)
		_trozo = p
		_pintura = StandardMaterial3D.new()
		_pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pintura.vertex_color_use_as_albedo = true
		_pintura.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mengua = Curve.new()
		_mengua.add_point(Vector2(0.0, 1.0))
		_mengua.add_point(Vector2(0.55, 0.85))
		_mengua.add_point(Vector2(1.0, 0.0))
	var c := CPUParticles3D.new()
	c.mesh = _trozo
	c.material_override = _pintura
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.amount = cuantas
	c.one_shot = true
	c.explosiveness = 1.0
	c.lifetime = 0.5
	c.direction = normal
	c.spread = 58.0
	c.initial_velocity_min = 1.6
	c.initial_velocity_max = 5.0
	c.gravity = Vector3(0.0, -9.0, 0.0)
	c.angle_min = -180.0
	c.angle_max = 180.0
	c.angular_velocity_min = -500.0
	c.angular_velocity_max = 500.0
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.35
	c.scale_amount_curve = _mengua
	c.color = color
	c.finished.connect(c.queue_free)
	# colocadas antes de entrar en el arbol: despues, con la interpolacion de fisica, salen en el origen del mundo
	c.position = (padre as Node3D).to_local(punto)
	padre.add_child(c)
	c.emitting = true
