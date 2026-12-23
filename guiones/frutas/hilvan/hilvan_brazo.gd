class_name HilvanBrazo
extends SkeletonModifier3D
## El brazo derecho da la estocada: apunta a un sitio del mundo y va de recogido (atras = 1) a estirado (0) mientras el resto del cuerpo
## sigue su animacion. El tronco acompana: se echa atras al recoger y adelante al clavar. Se borra solo al soltarlo.

const CERCA := 0.55
const HUESOS := ["spine_01", "spine_02", "Head", "upperarm_r", "lowerarm_r", "hand_r"]

var mira := Vector3.ZERO       ## punto del mundo
var atras := 1.0
var alza := 0.0                ## 0: recoge por abajo, con el codo fuera; 1: por encima del hombro
var echa := 0.0                ## radianes que se vuelca hacia delante
var meta := 1.0                ## influencia a la que va: 0 lo suelta y se borra
var _i := {}
var _dir := Vector3.BACK


static func pon(j: Jugador) -> HilvanBrazo:
	var b := HilvanBrazo.new()
	b.influence = 0.0
	var esq := j.transforma.get_skeleton()
	esq.add_child(b)
	esq.move_child(b, 0)       # antes que Transforma, que cuelga la aguja donde quede la mano
	return b


func _process(dt: float) -> void:
	influence = move_toward(influence, meta, dt / 0.07)
	if meta <= 0.0 and influence <= 0.0:
		queue_free()


func _gira(esq: Skeleton3D, hueso: String, q: Quaternion) -> void:
	var g := esq.get_bone_global_pose(_i[hueso])
	g.basis = Basis(q) * g.basis
	esq.set_bone_global_pose(_i[hueso], g)


## Orienta un hueso para que su hijo quede hacia `d`, sin retorcerlo
func _lleva(esq: Skeleton3D, hueso: String, hijo: String, d: Vector3) -> void:
	var s := esq.get_bone_global_pose(_i[hueso])
	var va := (esq.get_bone_global_pose(_i[hijo]).origin - s.origin).normalized()
	esq.set_bone_global_pose(_i[hueso], Transform3D(Basis(Quaternion(va, d)) * s.basis, s.origin))


func _process_modification_with_delta(_dt: float) -> void:
	var esq := get_skeleton()
	if _i.is_empty():
		for n: String in HUESOS:
			_i[n] = esq.find_bone(n)
	var punto := esq.get_global_transform_interpolated().affine_inverse() * mira
	var cabeza := esq.get_bone_global_pose(_i["Head"]).basis
	_gira(esq, "spine_01", Quaternion(Vector3.RIGHT, echa * (1.0 - atras) - 0.10 * atras))
	_gira(esq, "spine_02", Quaternion(Vector3.UP, lerpf(0.42, -0.50, atras)))
	esq.set_bone_global_pose(_i["Head"], Transform3D(cabeza, esq.get_bone_global_pose(_i["Head"]).origin))
	var s := esq.get_bone_global_pose(_i["upperarm_r"]).origin
	var d := punto - s
	if d.length() > CERCA:
		_dir = d.normalized()
	var lado := _dir.cross(Vector3.UP).normalized()
	# el codo va de recogido, bien fuera del cuerpo para que la aguja se vea desde la espalda, a delante
	var recogido := (_dir * -0.40 + lado * 0.80 + Vector3.UP * -0.42).lerp(_dir * -0.10 + lado * 0.62 + Vector3.UP * 0.86, alza)
	var brazo := (_dir * 0.96 + lado * 0.16 + Vector3.UP * -0.06).lerp(recogido, atras).normalized()
	_lleva(esq, "upperarm_r", "lowerarm_r", brazo)
	var codo := esq.get_bone_global_pose(_i["lowerarm_r"]).origin
	var recto := (punto - codo).normalized() if punto.distance_to(codo) > CERCA else _dir
	_lleva(esq, "lowerarm_r", "hand_r", recto)
	var m := esq.get_bone_global_pose(_i["hand_r"])
	esq.set_bone_global_pose(_i["hand_r"], Transform3D(Basis(Quaternion(m.basis.y.normalized(), recto)) * m.basis, m.origin))
