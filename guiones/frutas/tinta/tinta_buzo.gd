class_name TintaBuzo
extends Node3D
## Lo que se ve de quien bucea: una mancha con ondas, un bulto que la empuja desde abajo y una estela de gotas que se seca detras.
## Vigila que el personaje no se quede escondido si la habilidad desaparece a medias.

const RADIO := 0.55
const ESTELA := 24
const CADA := 0.042           ## segundos entre una gota de la estela y la siguiente
const SECA := 0.95

var quien: Jugador
var tecnica: TecnicaBuceo
var _borron: TintaBorron
var _bulto: MeshInstance3D
var _estela: MultiMeshInstance3D
var _gotas: Array[Vector4] = []    ## x, z, giro, segundo en que cayo
var _edad := 0.0
var _fin := -1.0
var _cuenta := 0.0
var _n := 0
var _v := Vector3.ZERO

static var _pintura: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = quien.global_position if quien else global_position
	_borron = TintaBorron.crea(RADIO, 1)
	_borron.ondas(1.0)
	add_child(_borron)
	_borron.set_process(false)
	if _pintura == null:
		_pintura = Tintero.pintura("gota")
		_pintura.set_shader_parameter("tiembla", 0.045)
	_bulto = MeshInstance3D.new()
	_bulto.mesh = Tintero.bola()
	_bulto.material_override = _pintura
	_bulto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulto.scale = Vector3.ONE * 0.001
	add_child(_bulto)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Tintero.perla()
	mm.instance_count = ESTELA
	_estela = MultiMeshInstance3D.new()
	_estela.multimesh = mm
	_estela.material_override = _pintura
	_estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_estela.top_level = true
	_estela.custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 3, 120))
	add_child(_estela)
	for i in ESTELA:
		_gotas.append(Vector4(0.0, 0.0, 0.0, -99.0))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


## Deja de seguirlo: la mancha y la estela se secan y se borran
func acaba() -> void:
	if _fin < 0.0:
		_fin = _edad


func _physics_process(_dt: float) -> void:
	if quien != null and tecnica.puesto() and not tecnica in quien.repertorio.todas():
		tecnica.aborta(quien)


func _process(dt: float) -> void:
	_edad += dt
	if _fin < 0.0:
		_v = Vector3(quien.velocity.x, 0.0, quien.velocity.z)
		global_position = quien.get_global_transform_interpolated().origin * Vector3(1, 0, 1)
	var rapido := clampf(_v.length() / TecnicaBuceo.RAPIDEZ, 0.0, 1.0) if _fin < 0.0 else 0.0
	if rapido > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(_v.x, _v.z), 1.0 - exp(-16.0 * dt))
	var nace := clampf(_edad / 0.18, 0.0, 1.0)
	var seca := clampf((_edad - _fin) / 0.5, 0.0, 1.0) if _fin >= 0.0 else 0.0
	_borron.pon(nace, seca)
	# al correr se alarga como una pincelada
	var largo := 1.0 + 0.55 * rapido
	_borron.scale = Vector3(RADIO * 1.35 * (1.0 - 0.10 * rapido), 1.0, RADIO * 1.35 * largo)
	_borron.position.z = -0.22 * rapido
	var hondo := smoothstep(0.12, 0.30, _edad) * (1.0 - seca)
	_bulto.scale = Vector3(0.30 * (1.0 - 0.15 * rapido), (0.13 + 0.05 * rapido + 0.02 * sin(_edad * 11.0)), 0.30 + 0.16 * rapido) * maxf(hondo, 0.001)
	_bulto.position.z = 0.10 * rapido
	_cuenta += dt
	if _fin < 0.0 and rapido > 0.15 and _cuenta > CADA:
		_cuenta = 0.0
		var lado := global_basis.x * (0.24 * sin(_n * 2.4) + 0.12 * sin(_n * 5.1))
		_gotas[_n % ESTELA] = Vector4(global_position.x + lado.x - _v.x * 0.05, global_position.z + lado.z - _v.z * 0.05, rotation.y, _edad)
		_n += 1
	var viva := false
	for i in ESTELA:
		var g := _gotas[i]
		var k := 1.0 - (_edad - g.w) / SECA
		if k <= 0.0:
			_estela.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
			continue
		viva = true
		var t := (0.085 + 0.055 * sin(i * 1.9)) * smoothstep(0.0, 0.10, 1.0 - k) * sqrt(k)
		_estela.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, g.z).scaled_local(Vector3(t, 0.022 * k + 0.001, t * 2.1)), Vector3(g.x, 0.012, g.y)))
	if _fin >= 0.0 and seca >= 1.0 and not viva and not tecnica.puesto():
		queue_free()
