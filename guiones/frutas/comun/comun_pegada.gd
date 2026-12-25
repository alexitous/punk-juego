class_name ComunPegada
extends Node3D
## Una pieza pegada a un hueso de quien la lleva: un cazo en el brazo, algo entre las manos. Nace de golpe, lo sigue en cada cuadro y se va encogiendo. No le cambia
## nada al cuerpo: si desaparece a medias, no hay nada que deshacer.
## _cazo = ComunPegada.pon(j, "hand_r", MiFruta.cazo(), ComunMalla.en(Vector3(0, 0.1, 0)))     _cazo.quita()

const NACE := 0.14

var quien: Jugador
var malla: MeshInstance3D
var suelto := Transform3D()     ## como va puesta respecto al hueso: +Y, a lo largo de el
var derecho := 0.0              ## 1: no gira con el hueso, solo con el cuerpo
var tiembla := 0.0              ## metros que vibra
var t := 0.0
var _fin := -1.0
var _dura := 0.16
var _esq: Skeleton3D
var _hueso := -1


static func pon(j: Jugador, hueso: String, m: Mesh, suelto_ := Transform3D(), derecho_ := 0.0, grosor := 0.0052) -> ComunPegada:
	var p := ComunPegada.new()
	p.quien = j
	p.suelto = suelto_
	p.derecho = derecho_
	p.top_level = true
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.malla = ComunMalla.pieza(m, grosor)
	p.malla.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.add_child(p.malla)
	p._esq = j.transforma.get_skeleton()
	p._hueso = p._esq.find_bone(hueso) if p._esq != null else -1
	p.visible = false
	j.add_child(p)
	return p


func quita(dura := 0.16) -> void:
	if _fin < 0.0:
		_fin = t
		_dura = maxf(dura, 0.01)


func _process(dt: float) -> void:
	t += dt
	if not is_instance_valid(quien) or not is_instance_valid(_esq) or _hueso < 0 or (_fin >= 0.0 and t - _fin >= _dura):
		queue_free()
		return
	visible = quien._modelo.visible
	var k := Comun.brinca(t / NACE, 0.2)
	if _fin >= 0.0:
		k *= 1.0 - (t - _fin) / _dura
	var g := _esq.global_transform * _esq.get_bone_global_pose(_hueso)
	var b := g.basis.orthonormalized()
	if derecho > 0.0:
		b = b.slerp(quien.get_global_transform_interpolated().basis.orthonormalized(), derecho)
	var o := g.origin
	if tiembla > 0.0:
		o.y += tiembla * absf(sin(t * 70.0))
	global_transform = Transform3D(b, o) * suelto * Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, k)), Vector3.ZERO)
