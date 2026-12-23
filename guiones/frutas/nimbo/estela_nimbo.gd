class_name EstelaNimbo
extends Node3D
## Camino de la Centella: el rayo de pie, que corre de una punta a otra, y el zigzag quemado que deja en el suelo.
## Lo crea la habilidad, que le va diciendo por donde va con `avanza`; se borra solo.

const CABEN := 8              ## puntos como mucho, igual que en el sombreador
const ALTURA := 1.0
const VAIVEN := 0.52          ## lo que sube y baja el rayo en cada quiebro: de lado, el zigzag solo se ve por esto
const RABO := 0.11            ## segundos que tarda la cola en alcanzar cada punto
const QUEMA := 0.6            ## segundos que dura la quemadura despues de llegar

static var _malla: ArrayMesh

var _rayo: ShaderMaterial
var _suelo: ShaderMaterial
var _paso: Array[Vector2] = []     ## por donde iba y cuando
var _t := 0.0
var _fin := -1.0
var _cola := 0.0


static func crea(mundo: Node, nudos: PackedVector3Array) -> EstelaNimbo:
	var s := _hazlo(nudos)
	mundo.add_child(s)
	return s


static func _hazlo(nudos: PackedVector3Array) -> EstelaNimbo:
	if _malla == null:
		_malla = _teje()
	var s := EstelaNimbo.new()
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var alto := PackedVector3Array()
	var bajo := PackedVector3Array()
	for i in CABEN:
		var p := nudos[mini(i, nudos.size() - 1)]
		bajo.append(Vector3(p.x, 0.0, p.z))
		alto.append(Vector3(p.x, p.y + ALTURA + (0.0 if i == 0 else VAIVEN * (1.0 if i % 2 == 1 else -1.0)), p.z))
	s._rayo = s._cinta(alto, nudos.size() - 1, 0.0, 0.46)
	s._suelo = s._cinta(bajo, nudos.size() - 1, 1.0, 0.36)
	return s


func _cinta(p: PackedVector3Array, ultimo: int, suelo: float, ancho: float) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/nimbo_estela.gdshader")
	q.set_shader_parameter("nudos", p)
	q.set_shader_parameter("ultimo", float(ultimo))
	q.set_shader_parameter("suelo", suelo)
	q.set_shader_parameter("ancho", ancho)
	var m := MeshInstance3D.new()
	m.mesh = _malla
	m.material_override = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(m)
	return q


static func muestra(padre: Node3D) -> void:
	var s := _hazlo(PackedVector3Array([Vector3.ZERO, Vector3(0.3, 0.0, 0.1), Vector3(0.5, 0.0, -0.1)]))
	for q in [s._rayo, s._suelo]:
		q.set_shader_parameter("cabeza", 2.0)
	padre.add_child(s)
	s.set_process(false)


## x: por que punto del camino va, con decimales
func avanza(x: float) -> void:
	_paso.append(Vector2(x, _t))
	_rayo.set_shader_parameter("cabeza", x)
	_suelo.set_shader_parameter("cabeza", x)


func llega() -> void:
	_fin = _t


func _process(dt: float) -> void:
	_t += dt
	while not _paso.is_empty() and _t - _paso[0].y > RABO:
		_cola = _paso.pop_front().x
	_rayo.set_shader_parameter("cola", _cola)
	if _fin >= 0.0:
		_suelo.set_shader_parameter("seca", clampf((_t - _fin) / QUEMA, 0.0, 1.0))
		if _t > _fin + QUEMA:
			queue_free()


static func _teje() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedInt32Array()
	for capa in 3:
		for k in CABEN:
			for lado: float in [-1.0, 1.0]:
				v.append(Vector3(k, lado, capa))
				uv.append(Vector2(k, lado))
				uv2.append(Vector2(capa, 0))
			if k > 0:
				var q := v.size() - 4
				c.append_array([q, q + 1, q + 2, q + 2, q + 1, q + 3])
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_TEX_UV] = uv
	r[Mesh.ARRAY_TEX_UV2] = uv2
	r[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	return m
