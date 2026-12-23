class_name SiestaAlmohadon
extends Node3D
## El almohadon en la mano derecha. Lo mueve el codigo y no el hueso: barre un arco grande que se entiende de lejos, va un poco por detras de la
## mano, se aplasta al dar y, sin golpes que dar, descansa sobre el hombro. Se guarda solo al cabo de un rato.

const SALE := 0.12
const GUARDA := 0.16
const REPOSO := Vector3(-0.42, 0.80, -0.42)

var quien: Jugador
var queda := 1.0

var _malla: MeshInstance3D
var _g := {}                  ## golpe en marcha (TecnicaAlmohada.GOLPES)
var _t := 0.0
var _nace := 0.0
var _fin := -1.0
var _aplasta := 0.0
var _giro := Quaternion.IDENTITY
var _puesto := false


static func pon(quien_: Jugador, dura: float) -> SiestaAlmohadon:
	for n in quien_.get_children():
		if n is SiestaAlmohadon and not n.is_queued_for_deletion() and n._fin < 0.0:
			n.queda = maxf(n.queda, dura)
			return n
	var a := SiestaAlmohadon.new()
	a.quien = quien_
	a.queda = dura
	a.top_level = true
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	a._malla = SiestaMalla.nodo(SiestaPiezas.almohada(), 0.0060)
	a.add_child(a._malla)
	quien_.add_child(a)
	a._coloca(0.0)
	return a


func golpea(g: Dictionary) -> void:
	_g = g
	_t = 0.0


## Ha dado en algo: se aplasta
func da() -> void:
	_aplasta = 1.0


func punta() -> Vector3:
	return global_transform * Vector3(0.0, 1.15, 0.0)


func guarda() -> void:
	if _fin < 0.0:
		_fin = 0.0


func _process(dt: float) -> void:
	_nace = minf(1.0, _nace + dt / SALE)
	_t += dt
	_aplasta = maxf(0.0, _aplasta - dt / 0.24)
	if _fin >= 0.0:
		_fin += dt
		if _fin >= GUARDA:
			queue_free()
			return
	else:
		queda -= dt
		if queda <= 0.0 or quien._aturdido > 0.0:      # aturdido, o bostezando: que no le tape la O
			guarda()
	_coloca(dt)


## Hacia donde crece y hacia donde mira su cara ancha, en los ejes del personaje (+Z al frente, +X a su izquierda)
func _pose() -> Array:
	if _g.is_empty() or _t > float(_g["sale"]) + float(_g["dura"]) + 0.16:
		return [REPOSO, Vector3(-0.15, 0.35, 0.92)]
	var u := smoothstep(0.0, 1.0, clampf((_t - float(_g["sale"])) / float(_g["dura"]), 0.0, 1.0))
	var a := deg_to_rad(lerpf(_g["de"], _g["a"], u))
	if _g["cae"]:
		return [Vector3(-0.10, sin(a), cos(a)), Vector3(0.0, -cos(a), sin(a))]
	# pasa por alto a mitad del barrido: a ras quedaria de canto justo al dar, tapado por quien lo lleva
	return [Vector3(sin(a), 0.34 - 0.44 * u + 0.46 * sin(u * PI), cos(a)), Vector3(cos(a), 0.30 * sin(u * PI), -sin(a)) * signf(float(_g["a"]) - float(_g["de"]))]


func _coloca(dt: float) -> void:
	if not is_instance_valid(quien) or not quien.is_inside_tree():
		return
	var p := _pose()
	var y: Vector3 = (p[0] as Vector3).normalized()
	var z: Vector3 = p[1]
	z = (z - y * z.dot(y)).normalized()
	var meta := Basis(y.cross(z), y, z).get_rotation_quaternion()
	if _puesto:
		_giro = _giro.slerp(meta, 1.0 - exp(-26.0 * dt))
	else:
		_giro = meta
		_puesto = true
	var esq := quien.transforma.get_skeleton()
	var mano := (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("hand_r"))).origin
	var cuerpo := Basis(Vector3.UP, quien.get_global_transform_interpolated().basis.get_euler().y)
	var k := smoothstep(0.0, 1.0, _nace) + 0.25 * sin(_nace * PI)
	if _fin >= 0.0:
		k = 1.0 - _fin / GUARDA
	global_transform = Transform3D(cuerpo * Basis(_giro) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), mano)
	# al dar se chafa contra el rival y rebota
	var s := sin(_aplasta * PI) * 0.42 + 0.10 * sin(_aplasta * PI * 3.0)
	_malla.scale = Vector3(1.0 + 0.55 * s, 1.0 - 0.28 * s, 1.0 - 0.85 * s)
	_malla.visible = quien._modelo.visible
