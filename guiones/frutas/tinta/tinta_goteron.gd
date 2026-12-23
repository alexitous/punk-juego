class_name TintaGoteron
extends MultiMeshInstance3D
## Bola de tinta que crece en la mano mientras se apunta y luego vuela en arco hasta el suelo, con gotas detras.
## Al caer abre un charco. Una barrera la revienta en el aire.

signal cae(donde: Vector3)

const TARDA := 0.5            ## segundos en el aire
const RADIO := 0.29
const EN_MANO := 0.15
const GOTAS := 8

static var _pintura: ShaderMaterial

var quien: Jugador
var apunte: Apunte            ## el aro se queda en el suelo hasta que cae
var _esq: Skeleton3D
var _mano := -1
var _volando := false
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _arco := 1.5
var _t := 0.0                 ## tiempo de la fisica
var _reloj := 0.0             ## tiempo del dibujo


static func en_mano(j: Jugador) -> TintaGoteron:
	var g := _hazlo()
	g.quien = j
	g._esq = j.transforma.get_skeleton()
	g._mano = g._esq.find_bone("hand_l")
	j.get_parent().add_child(g)
	return g


static func _hazlo() -> TintaGoteron:
	if _pintura == null:
		_pintura = Tintero.pintura("gota")
		_pintura.set_shader_parameter("tiembla", 0.055)
	var g := TintaGoteron.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Tintero.bola()
	mm.instance_count = GOTAS
	g.multimesh = mm
	g.material_override = _pintura
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 15, 80))
	return g


static func muestra(padre: Node3D) -> void:
	var g := _hazlo()
	for i in GOTAS:
		g.multimesh.set_instance_transform(i, Transform3D())
	padre.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)


func vuela(hasta: Vector3) -> void:
	_volando = true
	_de = _en_la_mano()
	_a = hasta
	_arco = 1.0 + 0.10 * _de.distance_to(hasta)
	_t = 0.0
	_reloj = 0.0


func _en_la_mano() -> Vector3:
	return _esq.get_global_transform_interpolated() * (_esq.get_bone_global_pose(_mano).origin + Vector3(0.13, 0.24, 0.0))


func _punto(t: float) -> Vector3:
	var u := clampf(t / TARDA, 0.0, 1.0)
	return _de.lerp(_a, u) + Vector3.UP * _arco * 4.0 * u * (1.0 - u)


func _physics_process(dt: float) -> void:
	if not _volando:
		return
	var antes := _punto(_t)
	_t += dt
	var ahora := _punto(_t)
	if Barrera.detiene(get_tree(), antes, ahora, RADIO, quien) != null:
		TintaSalpica.lanza(get_parent(), antes, (antes - ahora).normalized() + Vector3.UP * 0.4, 4.5, 1.7, 1.0)
		_acaba()
	elif _t >= TARDA:
		cae.emit(_a)
		_acaba()


func _acaba() -> void:
	set_physics_process(false)
	if is_instance_valid(apunte):
		apunte.queue_free()
	queue_free()


func _process(dt: float) -> void:
	_reloj += dt
	for i in GOTAS:
		var p: Vector3
		var r: float
		if _volando:
			# las de detras son el mismo vuelo con retraso
			p = _punto(_reloj - 0.034 * i) + Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 4.1)) * 0.035 * i
			r = lerpf(EN_MANO, RADIO, smoothstep(0.0, 0.12, _reloj)) if i == 0 else (0.15 - 0.014 * i) * (1.0 if _reloj > 0.034 * i else 0.0)
		else:
			var k := smoothstep(0.0, 0.35, _reloj)
			var a := _reloj * (2.6 + 0.2 * i) + i * 0.9
			p = _en_la_mano()
			r = EN_MANO * k
			if i > 0:
				p += Vector3(cos(a), 0.55 * sin(a * 0.7 + i), sin(a)) * (0.20 + 0.02 * (i % 3)) * (1.6 - 0.6 * k)
				r = 0.034 * k * (1.0 + 0.5 * sin(i * 3.0))
		r = maxf(r, 0.0001)
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, r * (1.0 + 0.10 * sin(_reloj * 13.0 + i)), r)), p))
