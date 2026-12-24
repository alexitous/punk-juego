class_name Efectos
extends RefCounted
## Efectos sueltos que se borran solos.

static var _trozo: Mesh
static var _pintura: StandardMaterial3D
static var _mengua: Curve
static var _plano: PlaneMesh
static var _bola: SphereMesh
static var _hincha: Curve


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


## Onda que se abre en el suelo hasta `radio` metros: anillo de color con borde de tinta
static func aro(padre: Node, punto: Vector3, radio: float, color: Color, dura := 0.45, grosor := 0.22) -> void:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.0, 2.0)
	var m := MeshInstance3D.new()
	m.mesh = _plano
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/aro.gdshader")
	q.set_shader_parameter("color", color)
	q.set_shader_parameter("grosor", grosor)
	m.material_override = q
	m.scale = Vector3(radio, 1.0, radio)
	m.position = (padre as Node3D).to_local(Vector3(punto.x, maxf(punto.y, 0.02), punto.z))
	padre.add_child(m)
	var t := m.create_tween()
	t.tween_method(func(v: float) -> void: q.set_shader_parameter("t", v), 0.0, 1.0, dura)
	t.tween_callback(m.queue_free)


## La bola del humo y como crece y mengua. Las comparte tambien la Polvareda de los pies
static func bola() -> SphereMesh:
	if _bola == null:
		_bola = SphereMesh.new()
		_bola.radius = 1.0
		_bola.height = 2.0
		_bola.radial_segments = 12
		_bola.rings = 6
	return _bola


static func hincha() -> Curve:
	if _hincha == null:
		_hincha = Curve.new()
		_hincha.add_point(Vector2(0.0, 0.35))
		_hincha.add_point(Vector2(0.22, 1.0))
		_hincha.add_point(Vector2(1.0, 0.0))
	return _hincha


## Bocanada de bolas de dibujo con borde de tinta: polvo, humo, vapor, gotas
static func humo(padre: Node, punto: Vector3, color: Color, cuantas := 8, tam := 0.22, fuerza := 2.2, dura := 0.7, sube := 1.2) -> void:
	var c := CPUParticles3D.new()
	c.mesh = bola()
	c.material_override = Aspecto.liso(color, 0.011 / tam)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.amount = cuantas
	c.one_shot = true
	c.explosiveness = 0.92
	c.lifetime = dura
	c.direction = Vector3.UP
	c.spread = 82.0
	c.initial_velocity_min = fuerza * 0.4
	c.initial_velocity_max = fuerza
	c.damping_min = fuerza * 1.2
	c.damping_max = fuerza * 1.8
	c.gravity = Vector3(0.0, sube, 0.0)
	c.scale_amount_min = tam * 0.55
	c.scale_amount_max = tam * 1.25
	c.scale_amount_curve = hincha()
	c.finished.connect(c.queue_free)
	c.position = (padre as Node3D).to_local(punto)
	padre.add_child(c)
	c.emitting = true
