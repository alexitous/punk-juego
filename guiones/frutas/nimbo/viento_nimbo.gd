class_name VientoNimbo
extends MeshInstance3D
## Viento del Vendaval: trazos a tinta que salen de las manos y se rizan al final. Sigue a su duenno y mira a donde mire la camara.
## Al soltar, los trazos que ya han salido terminan su camino y despues se borra.

const TRAZOS := 14
const TRAMOS := 38
const ACABA := 1.0            ## segundos desde que se suelta hasta que no queda ninguno

static var _malla: ArrayMesh

var quien: Jugador
var _pintura := ShaderMaterial.new()
var _t := 0.0
var _corte := -1.0


static func crea(j: Jugador, alcance: float) -> VientoNimbo:
	var v := _hazlo(alcance)
	v.quien = j
	v._coloca()
	j.get_parent().add_child(v)
	return v


static func _hazlo(alcance: float) -> VientoNimbo:
	if _malla == null:
		_malla = _teje()
	var v := VientoNimbo.new()
	v.mesh = _malla
	v._pintura.shader = load("res://sombreadores/nimbo_viento.gdshader")
	v._pintura.set_shader_parameter("alcance", alcance)
	v.material_override = v._pintura
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.custom_aabb = AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0)
	return v


static func muestra(padre: Node3D) -> void:
	var v := _hazlo(1.0)
	v._pintura.set_shader_parameter("reloj", 0.8)
	padre.add_child(v)
	v.set_process(false)


func suelta() -> void:
	_corte = _t
	_pintura.set_shader_parameter("corte", _t)


func _coloca() -> void:
	var f := TrazosNimbo.frente(quien)
	var p := quien.get_global_transform_interpolated().origin if quien.is_inside_tree() else quien.position
	transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), p + Vector3.UP * 1.30 + f * 0.45)


func _process(dt: float) -> void:
	_t += dt
	if _corte < 0.0:
		_coloca()
	elif _t > _corte + ACABA:
		queue_free()
		return
	_pintura.set_shader_parameter("reloj", _t)


func _exit_tree() -> void:
	material_override = null


## Dos capas (tinta y aire) por trazo; el sombreador les da la forma
static func _teje() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cu := PackedFloat32Array()
	var c := PackedInt32Array()
	for i in TRAZOS:
		# repartidos en abanico; el orden de salida va salteado para que no barran de un lado a otro
		var a := lerpf(-0.46, 0.46, float(i) / (TRAZOS - 1))
		var alto: float = [-0.09, 0.10, 0.02, 0.19][i % 4]
		var retraso := fmod(i * 0.618, 1.0)
		var rizo: float = [0.52, 0.66, 0.42, 0.58, 0.48][i % 5] * (1.0 if a > 0.0 else -1.0) * (-1.0 if i % 3 == 0 else 1.0)
		for capa in 2:
			for k in TRAMOS + 1:
				for lado: float in [-1.0, 1.0]:
					v.append(Vector3(k, lado, i))
					uv.append(Vector2(float(k) / TRAMOS, lado))
					uv2.append(Vector2(capa, 0))
					cu.append_array([a, alto, retraso, rizo])
				if k > 0:
					var q := v.size() - 4
					c.append_array([q, q + 1, q + 2, q + 2, q + 1, q + 3])
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_TEX_UV] = uv
	r[Mesh.ARRAY_TEX_UV2] = uv2
	r[Mesh.ARRAY_CUSTOM0] = cu
	r[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
