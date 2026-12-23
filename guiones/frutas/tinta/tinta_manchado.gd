class_name TintaManchado
extends MultiMeshInstance3D
## Enemigo manchado: gotas grandes que le resbalan por el cuerpo. Mientras dura, la Tinta le hace un 30 % mas de dano.
## Cuelga del esqueleto del enemigo y se borra sola, tambien si cae a medias.

const DURA := 5.0
const SECA := 0.45
const MARCA := &"tinta_manchado"
## hueso, angulo alrededor, distancia al eje, altura sobre la articulacion, cuanto resbala (metros a lo largo del hueso), talla
const GOTAS := [
	["Head", 0.25, 0.085, 0.17, -0.20, 0.125],
	["Head", 3.3, 0.095, 0.15, -0.17, 0.115],
	["spine_03", -0.45, 0.135, 0.12, -0.26, 0.150],
	["spine_03", 2.7, 0.130, 0.16, -0.30, 0.150],
	["spine_02", 0.55, 0.130, 0.10, -0.24, 0.125],
	["spine_01", 3.9, 0.125, 0.10, -0.22, 0.120],
	["upperarm_l", 1.4, 0.045, 0.02, 0.22, 0.100],
	["upperarm_r", -1.4, 0.045, 0.04, 0.22, 0.100],
	["thigh_l", 0.6, 0.075, 0.06, 0.26, 0.110],
	["thigh_r", 2.6, 0.075, 0.10, 0.24, 0.110],
]

static var _pintura: ShaderMaterial

var _queda := DURA
var _edad := 0.0
var _de: Luchador
var _esq: Skeleton3D
var _huesos: Array[int] = []


## La mancha que lleva puesta, o null
static func de(e: Luchador) -> TintaManchado:
	if not e.has_meta(MARCA):
		return null
	var m: Variant = e.get_meta(MARCA)
	return m if is_instance_valid(m) else null


static func pon(e: Luchador) -> void:
	var m := TintaManchado.new()
	m._de = e
	var hay := e.find_children("*", "Skeleton3D", true, false)
	m._esq = hay[0] if not hay.is_empty() else null
	# va pegada al hueso en cada fotograma: la interpolacion de fisica la dejaria atras
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	e.set_meta(MARCA, m)
	(m._esq if m._esq else e).add_child(m)


static func _monta(m: MultiMeshInstance3D) -> void:
	if _pintura == null:
		_pintura = Tintero.pintura("gota")
		_pintura.set_shader_parameter("tiembla", 0.02)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Tintero.gota()
	mm.instance_count = GOTAS.size()
	m.multimesh = mm
	m.material_override = _pintura
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Copia quieta para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	var m := MultiMeshInstance3D.new()
	_monta(m)
	for i in GOTAS.size():
		m.multimesh.set_instance_transform(i, Transform3D())
	padre.add_child(m)


func _ready() -> void:
	_monta(self)
	custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 3.0, 3.0))
	for g: Array in GOTAS:
		_huesos.append(_esq.find_bone(g[0]) if _esq else -1)
	_coloca()


func moja() -> bool:
	return _queda > 0.0


func renueva() -> void:
	_queda = DURA


func _process(dt: float) -> void:
	_edad += dt
	_queda -= dt
	if not _de.en_pie():
		_queda = minf(_queda, 0.0)
	if _queda < -SECA:
		_de.remove_meta(MARCA)
		queue_free()
		return
	_coloca()


func _coloca() -> void:
	var talla := smoothstep(0.0, 0.14, _edad) * smoothstep(-SECA, 0.0, _queda)
	for i in GOTAS.size():
		var g: Array = GOTAS[i]
		# cada gota asoma, se descuelga despacio, resbala deprisa y se deshace; luego vuelve a empezar
		var f := fposmod(_edad / (1.5 + 0.17 * i) + i * 0.37, 1.0)
		var baja: float = g[4] * (0.18 * f + 0.82 * f * f)
		var t: float = g[5] * talla * smoothstep(0.0, 0.16, f) * (1.0 - smoothstep(0.86, 1.0, f))
		var hueso := _esq.get_bone_global_pose(_huesos[i]) if _huesos[i] >= 0 else Transform3D(Basis(), Vector3.UP * (1.3 - 0.1 * i))
		var fuera := Vector3(sin(g[1]), 0.0, cos(g[1]))
		var punta := Vector3.UP * -signf(g[4])
		var b := Basis(punta.cross(fuera), punta, fuera).scaled_local(Vector3(t, t * (1.15 + 0.7 * f), t * 0.62))
		multimesh.set_instance_transform(i, hueso * Transform3D(b, fuera * g[2] + Vector3.UP * (g[3] + baja)))
