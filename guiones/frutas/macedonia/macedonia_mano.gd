class_name MacedoniaMano
extends Node3D
## La fruta que toca, en la mano derecha: se ve antes de lanzarla. La siguiente aparece de golpe cuando la anterior ya vuela. No se ve mientras hace otra cosa.

const NACE := 0.16
const TALLA := 0.80

var quien: Jugador
var cual := -1
var fuera := false              ## no toca verla
var _malla: MeshInstance3D
var _nace := 0.0
var _esq: Skeleton3D
var _hueso := -1


static func pon(j: Jugador) -> MacedoniaMano:
	var m := MacedoniaMano.new()
	m.quien = j
	m.top_level = true
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m._malla = ComunMalla.pieza(MacedoniaPiezas.fruta(0), 0.0048)
	m._malla.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.add_child(m._malla)
	m._esq = j.transforma.get_skeleton()
	m._hueso = m._esq.find_bone("hand_r")
	j.add_child(m)
	j._propios.append(m)      # la lleva siempre: al despertar o al desembarcar se borra todo lo que no sea suyo
	m.visible = false
	return m


func _exit_tree() -> void:
	if is_instance_valid(quien):
		quien._propios.erase(self)


func ensena(cual_: int) -> void:
	cual = cual_
	_malla.mesh = MacedoniaPiezas.fruta(cual)
	_nace = 0.0


func donde() -> Vector3:
	return (_esq.global_transform * _esq.get_bone_global_pose(_hueso)).origin + Vector3.UP * 0.12


func _process(dt: float) -> void:
	if not is_instance_valid(quien) or not is_instance_valid(_esq):
		return
	_nace = minf(1.0, _nace + dt / NACE)
	visible = not fuera and cual >= 0 and quien._modelo.visible and _nace > 0.0
	if not visible:
		return
	var g := _esq.global_transform * _esq.get_bone_global_pose(_hueso)
	var b := g.basis.orthonormalized()
	# de pie, un poco ladeada con el brazo; asoma por fuera de la mano para que no la tape el cuerpo
	var hacia := Basis(Vector3.UP, quien.get_global_transform_interpolated().basis.get_euler().y)
	var cara := Basis(Vector3.UP, PI) if cual == MacedoniaPiezas.COCO else Basis()      # los tres ojos, hacia quien juega
	global_transform = Transform3D(hacia.slerp(b, 0.25).orthonormalized() * cara * Basis.from_scale(Vector3.ONE * TALLA * maxf(0.001, Comun.brinca(_nace, 0.35))), g.origin + b.y * 0.10 - hacia.x * 0.10)
