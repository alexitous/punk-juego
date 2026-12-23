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
var largo := LARGO:              ## se ajusta a donde este el rival, para que el fleco le estalle en la cara
	set(v):
		largo = v
		_q.set_shader_parameter("largo", v)
		_q.set_shader_parameter("arco", 0.23 * v)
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
	t.largo = LARGO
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
	# fleco: siete tiras de papel en abanico, cada una con su cenefa de tinta. Dos abanicos cruzados, para que se vea desde cualquier lado
	for plano in 2:
		for i in 7:
			var a := deg_to_rad(-72.0 + 24.0 * i)
			var d := Vector3(sin(a), 0.0, cos(a))
			var l := Vector3(cos(a), 0.0, -sin(a))
			if plano == 1:
				d = Vector3(0.0, d.x, d.z)
				l = Vector3(0.0, l.x, l.z)
			var largo := 0.40 if i % 2 == 0 else 0.29
			var tono: Color = VerbenaPiezas.TRES[(i + plano) % 3]
			var fuera := [-l * 0.030, l * 0.030, d * largo * 0.86 + l * 0.075, d * largo, d * largo * 0.86 - l * 0.075]
			var medio := d * largo * 0.55
			var fila := v.size()
			for k in 10:
				var q: Vector3 = fuera[k % 5]
				if k >= 5:
					q = medio + (q - medio) * 0.72
				v.append(q)
				n.append(Vector3(0.0, 0.7, 0.7))
				c.append(Color(tono, 1.0) if k >= 5 else Color(0.05, 0.04, 0.047, 1.0))
				uv.append(Vector2(1.0, 0.0))
				uv2.append(Vector2(1.0, 0.0))
			for k in 5:   # cenefa: puntos propios, para que el color no se mezcle
				var s := (k + 1) % 5
				var otra := v.size()
				for q: int in [k, s, 5 + s, 5 + k]:
					v.append(v[fila + q])
					n.append(n[fila])
					c.append(Color(0.05, 0.04, 0.047, 1.0))
					uv.append(Vector2(1.0, 0.0))
					uv2.append(Vector2(1.0, 0.0))
				for cara: Array in [[0, 1, 2], [0, 2, 3], [2, 1, 0], [3, 2, 0]]:
					ind.append_array([otra + cara[0], otra + cara[1], otra + cara[2]])
			for cara: Array in [[5, 6, 7], [5, 7, 8], [5, 8, 9], [7, 6, 5], [8, 7, 5], [9, 8, 5]]:
				ind.append_array([fila + cara[0], fila + cara[1], fila + cara[2]])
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
