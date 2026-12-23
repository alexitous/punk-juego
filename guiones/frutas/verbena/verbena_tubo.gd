class_name VerbenaTubo
extends MeshInstance3D
## Un matasuegras: boquilla, tubo de papel a rayas y fleco. `fuera` va de 0, enrollado delante de la boca, a 1, estirado del todo.

const LARGO := 2.6
const TRAMOS := 46
const CARAS := 8

static var _malla: ArrayMesh

var fuera := 0.0:
	set(v):
		fuera = v
		_q.set_shader_parameter("fuera", clampf(v, 0.0, 1.0))
var tiembla := 0.0:
	set(v):
		tiembla = v
		_q.set_shader_parameter("tiembla", v)
var _q: ShaderMaterial


static func crea() -> VerbenaTubo:
	var t := VerbenaTubo.new()
	t.mesh = malla()
	t._q = ShaderMaterial.new()
	t._q.shader = load("res://sombreadores/verbena_matasuegras.gdshader")
	t._q.set_shader_parameter("largo", LARGO)
	t.material_override = t._q
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	t.custom_aabb = AABB(Vector3(-1.0, -1.0, -0.5), Vector3(2.0, 2.0, 4.0))
	t.fuera = 0.0
	return t


static func malla() -> ArrayMesh:
	if _malla != null:
		return _malla
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ind := PackedInt32Array()
	# el tubo dos veces: el cuerpo y, del reves, su contorno
	for tinta in 2:
		var fila := v.size()
		for i in TRAMOS + 1:
			for k in CARAS + 1:
				var a := TAU * k / CARAS
				v.append(Vector3(cos(a), sin(a), 0.0))
				n.append(Vector3(cos(a), sin(a), 0.0))
				c.append(Color(1, 1, 1, 0.0 if tinta else 1.0))
				uv.append(Vector2(float(i) / TRAMOS, float(k) / CARAS))
				uv2.append(Vector2.ZERO)
		for i in TRAMOS:
			for k in CARAS:
				var a := fila + i * (CARAS + 1) + k
				var b := a + CARAS + 1
				ind.append_array([a, a + 1, b, a + 1, b + 1, b] if tinta else [a, b, a + 1, a + 1, b, b + 1])
	# fleco: siete tiras en abanico desde la punta
	for i in 7:
		var a := deg_to_rad(-66.0 + 22.0 * i)
		var d := Vector3(sin(a), 0.0, cos(a))
		var l := Vector3(cos(a), 0.0, -sin(a)) * 0.045
		var largo := 0.30 if i % 2 == 0 else 0.22
		var tono: Color = VerbenaPiezas.TURQUESA if i % 2 == 0 else VerbenaPiezas.AMARILLO
		for tinta in 2:
			var fila := v.size()
			var g := 1.0 if tinta == 0 else 1.0
			for q: Vector3 in [d * 0.0 - l * 0.6, d * 0.0 + l * 0.6, d * largo + l * g, d * largo - l * g]:
				v.append(q)
				n.append((q - d * largo * 0.5).normalized() if tinta else Vector3.UP)
				c.append(Color(tono, 0.0 if tinta else 1.0))
				uv.append(Vector2(1.0, 0.0))
				uv2.append(Vector2(1.0, 0.0))
			# por las dos caras: el papel no tiene grueso
			ind.append_array([fila, fila + 1, fila + 2, fila, fila + 2, fila + 3, fila, fila + 2, fila + 1, fila, fila + 3, fila + 2])
	# boquilla
	var perfil := PackedVector2Array([Vector2(0.026, -0.12), Vector2(0.034, -0.12), Vector2(0.040, -0.02), Vector2(0.085, 0.02), Vector2(0.085, 0.05), Vector2(0.0, 0.05)])
	for tinta in 2:
		for i in perfil.size() - 1:
			var p := perfil[i]
			var q := perfil[i + 1]
			var h := Vector2(q.y - p.y, p.x - q.x).normalized()
			var fila := v.size()
			for k in CARAS + 1:
				var a := TAU * k / CARAS
				for w: Vector2 in [p, q]:
					v.append(Vector3(w.x * cos(a), w.x * sin(a), w.y))
					n.append(Vector3(h.x * cos(a), h.x * sin(a), h.y))
					c.append(Color(VerbenaPiezas.TURQUESA, 0.0 if tinta else 1.0))
					uv.append(Vector2.ZERO)
					uv2.append(Vector2(2.0, 0.0))
			for k in CARAS:
				var a := fila + k * 2
				ind.append_array([a, a + 2, a + 1, a + 2, a + 3, a + 1] if tinta else [a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v
	m[Mesh.ARRAY_NORMAL] = n
	m[Mesh.ARRAY_COLOR] = c
	m[Mesh.ARRAY_TEX_UV] = uv
	m[Mesh.ARRAY_TEX_UV2] = uv2
	m[Mesh.ARRAY_INDEX] = ind
	_malla = ArrayMesh.new()
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return _malla


static func muestra(padre: Node3D) -> void:
	padre.add_child(crea())
