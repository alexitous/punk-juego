class_name Ascua
extends MeshInstance3D
## Un goteron de hierro que se le cae a la herrera de camino al agua. Quema a quien lo pise hasta que se pone negro; luego se borra.

const DURA := 3.6              ## segundos que quema...
const SE_VA := 0.9             ## ...y los que tarda en borrarse
const RADIO := 0.70
const DANO := 4.0
const CADA := 0.45             ## segundos entre dos quemaduras al mismo, pise las que pise
const CADA_CUANTO := 1.15      ## metros entre uno y otro
const GRUPO := &"ascuas"

static var _gota: ArrayMesh
static var _quemados := {}     ## a quien -> paso de fisica en que se le puede volver a quemar

var de: Herrera

var _t := 0.0
var _q: ShaderMaterial


func _init() -> void:
	if _gota == null:
		_gota = Forjado.new().torno("brasa", PackedVector2Array([Vector2(0.58, 0.0), Vector2(0.46, 0.055), Vector2(0.24, 0.080), Vector2(0.0, 0.085)]), Transform3D(), 9).malla()
	mesh = _gota
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_q = Aspecto.metal("brasa")
	material_override = _q
	add_to_group(GRUPO)


static func cae(de_: Herrera, donde: Vector3) -> Ascua:
	var a := Ascua.new()
	a.de = de_
	de_.get_parent().add_child(a)
	a.global_position = Vector3(donde.x, donde.y + 0.01, donde.z)
	a.rotation.y = randf() * TAU
	a.scale = Vector3(randf_range(0.85, 1.25), 1.0, randf_range(0.85, 1.25))
	Efectos.chispas(de_.get_parent(), donde + Vector3.UP * 0.1, Vector3.UP, Herrera.ROJO, 5)
	return a


## Se acaba la pelea: las suyas se borran ya
static func apaga(de_: Herrera) -> void:
	_quemados.clear()
	if not de_.is_inside_tree():
		return
	for a: Ascua in de_.get_tree().get_nodes_in_group(GRUPO):
		if a.de == de_:
			a._t = maxf(a._t, DURA)


func _exit_tree() -> void:
	material_override = null      # si no, el motor se queja de que su material ya no existe


func _physics_process(dt: float) -> void:
	_t += dt
	if _t >= DURA + SE_VA:
		queue_free()
		return
	if _t >= DURA or not is_instance_valid(de) or not de.en_pie():
		_t = maxf(_t, DURA)
		return
	var ya := Engine.get_physics_frames()
	for e: Luchador in PliegoPapel.rivales(de):
		if PliegoPapel.en_plano(e.global_position, global_position) < RADIO and absf(e.global_position.y - global_position.y) < 0.6 and ya >= _quemados.get(e, 0) and not e.intocable:
			_quemados[e] = ya + roundi(CADA * 60.0)
			Autoria.pon(de, Autoria.FRUTA, "ascua")
			e.recibe(DANO, e.global_position - global_position, 0.0)
			Autoria.quita()
			Efectos.chispas(get_parent(), e.global_position + Vector3.UP * 0.2, Vector3.UP, Herrera.ROJO, 6)


func _process(_dt: float) -> void:
	var frio := smoothstep(DURA * 0.55, DURA, _t)
	_q.set_shader_parameter("brasa", 1.0 - frio)
	_q.set_shader_parameter("tinte", Color(0.95, 0.42, 0.10).lerp(Color(0.16, 0.13, 0.15), frio))
	if _t > DURA:
		scale.y = maxf(0.02, 1.0 - (_t - DURA) / SE_VA)


static func dibujo() -> Ascua:
	var a := Ascua.new()
	a.set_physics_process(false)
	return a
