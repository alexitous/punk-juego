class_name IdoloHuella
extends MeshInstance3D
## La mano, o la mascara, marcada en el suelo. Como sombra solo avisa; como huella quema a quien la pisa (la de la mano) y se enfria hasta
## cerrarse. Se borra sola.

const DURA := 4.0
const TICO := 0.5
const DANO := 4.0
const LARGA := 2.7             ## medio largo y medio ancho de lo que quema, con la talla de la Palma
const ANCHA := 1.55
const CIERRA := 0.45

var quien: Luchador
var quema := true
var dura := DURA
var _t := 0.0
var _tico := TICO
var _q: ShaderMaterial


## La silueta de una pieza que mira al suelo con esa colocacion
static func _hazla(donde: Transform3D, malla: Mesh, huella: bool) -> IdoloHuella:
	var g := IdoloHuella.new()
	g.mesh = malla
	g._q = ShaderMaterial.new()
	g._q.shader = load("res://sombreadores/idolo_huella.gdshader")
	g._q.set_shader_parameter("huella", 1.0 if huella else 0.0)
	g._q.set_shader_parameter("abre", IdoloMano.ABIERTA[3])
	g.material_override = g._q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.transform = Transform3D(donde.basis, Vector3(donde.origin.x, 0.012, donde.origin.z))
	return g


static func sombra(padre: Node3D, donde: Transform3D, malla: Mesh) -> IdoloHuella:
	var g := _hazla(donde, malla, false)
	padre.add_child(g)
	g.set_physics_process(false)
	return g


static func marca(quien_: Luchador, donde: Transform3D, malla: Mesh, quema_ := true, dura_ := DURA) -> IdoloHuella:
	var g := _hazla(donde, malla, true)
	g.quien = quien_
	g.quema = quema_
	g.dura = dura_
	quien_.get_parent().add_child(g)
	return g


## Lo cerca que esta ya la mano: 0..1
func acerca(u: float) -> void:
	_q.set_shader_parameter("t", u)


func _physics_process(dt: float) -> void:
	_t += dt
	_q.set_shader_parameter("t", clampf(_t / dura, 0.0, 1.0))
	_q.set_shader_parameter("borra", clampf((_t - dura) / CIERRA, 0.0, 1.0))
	if _t > dura + CIERRA or not is_instance_valid(quien):
		queue_free()
		return
	_tico -= dt
	if not quema or _tico > 0.0 or _t > dura + 0.05:
		return
	_tico += TICO
	var talla := global_basis.get_scale().y
	var centro := global_transform * Vector3(0.0, 1.05, 0.0)
	var largo := global_basis.y / talla
	var ancho := global_basis.x / talla
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e.bando == quien.bando or not e.en_pie() or e.intocable or e.global_position.y > 0.6:
			continue
		var d := e.global_position - centro
		d.y = 0.0
		if Vector2(d.dot(largo) / LARGA, d.dot(ancho) / ANCHA).length() < 1.0:
			e.recibe(DANO, d, 0.0)
			Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.2, Vector3.UP, IdoloCascotes.LAVA, 6)
