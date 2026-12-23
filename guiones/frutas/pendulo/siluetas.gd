class_name PenduloSiluetas
extends Node3D
## Las siluetas que quedan por el camino al rebobinar. Cada una es la malla sencilla que da la sombra al personaje
## (4000 triangulos) con los huesos puestos como estaban en aquel momento. Se borran solas, una tras otra.

const DURA := 0.50           ## lo que tarda en borrarse cada una
const QUIETA := 0.16         ## y lo que espera antes

var _t := 0.0
var _todas: Array[Array] = []    ## [material, cuando nacio, nodo]
var cerrada := false             ## ya no llegan mas: al borrarse la ultima, desaparece


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Guarda la postura de un esqueleto: donde esta y como tiene cada hueso
static func pose(esq: Skeleton3D) -> Dictionary:
	var giros: Array[Quaternion] = []
	var sitios := PackedVector3Array()
	for i in esq.get_bone_count():
		giros.append(esq.get_bone_pose_rotation(i))
		sitios.append(esq.get_bone_pose_position(i))
	return {"donde": esq.global_transform, "giros": giros, "sitios": sitios}


func deja(esq: Skeleton3D, p: Dictionary) -> void:
	var sombra := esq.get_node_or_null("Sombra") as MeshInstance3D
	if sombra == null:
		return
	var s := Skeleton3D.new()
	for i in esq.get_bone_count():
		s.add_bone(esq.get_bone_name(i))
	for i in esq.get_bone_count():
		s.set_bone_parent(i, esq.get_bone_parent(i))
		s.set_bone_rest(i, esq.get_bone_rest(i))
		s.set_bone_pose_position(i, p["sitios"][i])
		s.set_bone_pose_rotation(i, p["giros"][i])
	var m := MeshInstance3D.new()
	m.mesh = sombra.mesh
	m.skin = sombra.skin
	m.extra_cull_margin = 1.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/pendulo_silueta.gdshader")
	m.material_override = q
	s.add_child(m)
	s.transform = global_transform.affine_inverse() * (p["donde"] as Transform3D)
	add_child(s)
	m.skeleton = NodePath("..")
	_todas.append([q, _t, s])


func _process(dt: float) -> void:
	_t += dt
	for i in range(_todas.size() - 1, -1, -1):
		var k: float = (_t - _todas[i][1] - QUIETA) / DURA
		_todas[i][0].set_shader_parameter("borra", clampf(k, 0.0, 1.0))
		if k >= 1.0:
			_todas[i][2].queue_free()
			_todas.remove_at(i)
	if cerrada and _todas.is_empty():
		queue_free()
