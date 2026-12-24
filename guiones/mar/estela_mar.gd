class_name EstelaMar
extends MeshInstance3D
## La espuma que deja el barco: una tira que el sombreador del agua tumba sobre los puntos por los que ha pasado. La malla no cambia nunca; solo se le dicen los puntos.

const PUNTOS := 32             ## como en mar_agua.gdshader
const COLUMNAS := 8
const CADA := 3.0              ## metros entre punto y punto
const DURA := 6.0              ## segundos que tarda en borrarse
const ABRE := 1.15             ## metros por segundo que se ensancha por cada lado

var _mat: ShaderMaterial
var _pasos: Array[Vector4] = []      ## x, z, cuando y con que fuerza; el ultimo, al final


func _init(agua: AguaMar) -> void:
	mesh = tira()
	_mat = agua.hermano()
	_mat.set_shader_parameter("estela", 1.0)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-130.0, -3.0, -130.0), Vector3(260.0, 6.0, 260.0))


static func tira() -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var q := PackedInt32Array()
	for i in PUNTOS:
		for k in COLUMNAS + 1:
			v.append(Vector3(k, 0.0, i))
			u.append(Vector2(k * 2.0 / COLUMNAS - 1.0, i))
			c.append(Color.BLACK)
	for i in PUNTOS - 1:
		for k in COLUMNAS:
			var a := i * (COLUMNAS + 1) + k
			q.append_array([a, a + 1, a + COLUMNAS + 2, a, a + COLUMNAS + 2, a + COLUMNAS + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = q
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func corre_origen(d: Vector2) -> void:
	for i in _pasos.size():
		_pasos[i] -= Vector4(d.x, d.y, 0.0, 0.0)


func sigue(p: Vector2, rumbo: float, corre: float, t: float) -> void:
	position = Vector3(p.x, 0.0, p.y)
	var va := Vector2(sin(rumbo), cos(rumbo))
	var popa := p - va * 3.2
	if _pasos.is_empty() or Vector2(_pasos[-1].x, _pasos[-1].y).distance_to(popa) > CADA:
		_pasos.append(Vector4(popa.x, popa.y, t, smoothstep(0.03, 0.5, corre)))
		if _pasos.size() > PUNTOS - 3:
			_pasos.pop_front()
	var f := smoothstep(0.03, 0.5, corre)
	var r := PackedVector4Array()
	for q: Array in [[3.7, 0.15], [1.2, 1.25], [-3.2, 1.35]]:
		var s: Vector2 = p + va * float(q[0])
		r.append(Vector4(s.x, s.y, q[1], 1.0 - f))
	for i in range(_pasos.size() - 1, -1, -1):
		var s := _pasos[i]
		var edad := clampf((t - s.z) / DURA, 0.0, 1.0)
		r.append(Vector4(s.x, s.y, 1.35 + (t - s.z) * ABRE * (0.4 + 0.6 * s.w), 1.0 - (1.0 - edad) * s.w))
	while r.size() < PUNTOS:
		var s := r[r.size() - 1]
		r.append(Vector4(s.x, s.y, s.z, 1.0))
	_mat.set_shader_parameter("rastro", r)
