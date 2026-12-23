class_name GeodaPuas
extends MultiMeshInstance3D
## Grupo de puas de cristal que brotan del suelo cada una a su hora, aguantan y se hunden. Se borra solo.

const SALE := 0.11
const HUNDE := 0.30

var reloj := 0.0
var fin := 0.0
var pintura: ShaderMaterial


## puas: [[Transform3D ya con su talla, segundo en que sale, segundo en que se hunde, Color del tinte], ...] en orden de salida
static func crea(padre: Node3D, puas: Array) -> GeodaPuas:
	var g := GeodaPuas.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = GeodaCristal.pua()
	m.instance_count = puas.size()
	var caja := AABB()
	for i in puas.size():
		var p: Array = puas[i]
		var t: Transform3D = p[0]
		m.set_instance_transform(i, t)
		m.set_instance_color(i, Color(p[3].r, p[3].g, p[3].b, 1.0))
		m.set_instance_custom_data(i, Color(p[1], p[2], 0.0, 0.0))
		g.fin = maxf(g.fin, p[2] + HUNDE)
		caja = AABB(t.origin, Vector3.ZERO) if i == 0 else caja.expand(t.origin)
	m.custom_aabb = caja.grow(1.8)
	g.multimesh = m
	g.pintura = GeodaCristal.pintura()
	g.pintura.set_shader_parameter("brota", true)
	g.pintura.set_shader_parameter("sale", SALE)
	g.pintura.set_shader_parameter("hunde", HUNDE)
	g.material_override = g.pintura
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	padre.add_child(g)
	return g


## Una pua inclinada: donde pisa, hacia donde se vence (en el plano), cuantos grados, radio y largo
static func pua(donde: Vector3, hacia: Vector3, grados: float, radio: float, largo: float, giro := 0.0) -> Transform3D:
	var a := deg_to_rad(grados)
	var t := GeodaCristal.en(donde, Vector3.UP * cos(a) + hacia.normalized() * sin(a), giro)
	return Transform3D(t.basis.scaled_local(GeodaCristal.talla(radio, largo)), t.origin)


## Las que aun no han salido ya no saldran
func corta() -> void:
	var n := 0
	fin = 0.0
	for i in multimesh.instance_count:
		var c := multimesh.get_instance_custom_data(i)
		if c.r > reloj:
			break
		fin = maxf(fin, c.g + HUNDE)
		n += 1
	multimesh.visible_instance_count = n


## Se hunden todas a la vez, ahora
func hunde_ya() -> void:
	for i in multimesh.instance_count:
		var c := multimesh.get_instance_custom_data(i)
		multimesh.set_instance_custom_data(i, Color(c.r, minf(c.g, reloj), c.b, c.a))
	fin = minf(fin, reloj + HUNDE)


func _process(dt: float) -> void:
	reloj += dt
	pintura.set_shader_parameter("reloj", reloj)
	if reloj > fin:
		queue_free()
