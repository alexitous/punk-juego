class_name Forjado
extends RefCounted
## Construye armas de metal por codigo: cajas con bisel, piezas torneadas y placas recortadas, unidas en una sola malla.
## Metales: "acero", "acero_osc", "filo", "laton", "brasa" (Aspecto.FORJA). Origen en la articulacion y +Y hacia la mano.
## Forjado.new().torno("laton", perfil).placa("acero", silueta, 0.02).pieza()

const SUAVE := 0.78      ## coseno: caras que forman menos de unos 38 grados se ven como una curva

var _capas := {}         ## metal -> [vertices, normales, direccion del contorno]


## Colocacion de una pieza: donde y girada cuantos grados
static func en(donde: Vector3, grados := Vector3.ZERO, talla := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(grados * PI / 180.0).scaled_local(talla), donde)


func caja(metal: String, tam: Vector3, donde := Transform3D(), bisel := 0.008) -> Forjado:
	var h := tam * 0.5
	var b := minf(bisel, minf(h.x, minf(h.y, h.z)) * 0.95)
	var t := PackedVector3Array()
	var p := func(s: Vector3, eje: int) -> Vector3:
		var q := h - Vector3.ONE * b
		q[eje] = h[eje]
		return q * s
	for eje in 3:
		var u := (eje + 1) % 3
		var v := (eje + 2) % 3
		for lado: float in [-1.0, 1.0]:
			var c := PackedVector3Array()
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var s := Vector3.ZERO
				s[eje] = lado
				s[u] = k.x
				s[v] = k.y
				c.append(p.call(s, eje))
			_poli(t, c, _medio(c))
			for otro: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[eje] = -1.0
				a[u] = lado
				a[v] = otro
				var z := a
				z[eje] = 1.0
				var e := PackedVector3Array([p.call(a, u), p.call(z, u), p.call(z, v), p.call(a, v)])
				_poli(t, e, _medio(e))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				_poli(t, PackedVector3Array([p.call(s, 0), p.call(s, 1), p.call(s, 2)]), s)
	return _funde({metal: t}, donde)


## Gira un perfil alrededor de Y. perfil: (radio, altura) de abajo arriba por fuera; si sigue por dentro hacia abajo, queda hueco.
## Para cerrar un extremo, que el perfil empiece o acabe en radio 0.
## El perfil, de abajo arriba y por fuera: al reves sale entero del color de la tinta
func torno(metal: String, perfil: PackedVector2Array, donde := Transform3D(), lados := 16) -> Forjado:
	var t := PackedVector3Array()
	for i in perfil.size() - 1:
		for k in lados:
			var a := TAU * k / lados
			var b := TAU * (k + 1) / lados
			var p := perfil[i]
			var q := perfil[i + 1]
			var v0 := Vector3(p.x * cos(a), p.y, p.x * sin(a))
			var v1 := Vector3(p.x * cos(b), p.y, p.x * sin(b))
			var v2 := Vector3(q.x * cos(b), q.y, q.x * sin(b))
			var v3 := Vector3(q.x * cos(a), q.y, q.x * sin(a))
			t.append_array([v0, v3, v1, v1, v3, v2])
	return _funde({metal: t}, donde)


## Chapa recortada: silueta en el plano XY y grosor en Z. bisel: cuanto entra el chaflan; canto: grosor que queda en el borde
## (0.001 = filo cortante, -1 = chaflan a 45 grados). metal_bisel: metal del chaflan, "filo" para una hoja.
func placa(metal: String, silueta: PackedVector2Array, grosor: float, donde := Transform3D(), bisel := 0.006, canto := -1.0, metal_bisel := "") -> Forjado:
	var fuera := silueta.duplicate()
	if Geometry2D.is_polygon_clockwise(fuera):
		fuera.reverse()
	var n := fuera.size()
	var dentro := PackedVector2Array()
	for i in n:
		var e1 := (fuera[i] - fuera[(i + n - 1) % n]).normalized()
		var e2 := (fuera[(i + 1) % n] - fuera[i]).normalized()
		var n1 := Vector2(e1.y, -e1.x)
		var n2 := Vector2(e2.y, -e2.x)
		var m := (n1 + n2) / maxf(1.0 + n1.dot(n2), 0.18)
		dentro.append(fuera[i] - m.limit_length(2.6) * bisel)
	var tapas := Geometry2D.triangulate_polygon(dentro)
	if tapas.is_empty():
		push_warning("Forjado.placa: el bisel no cabe en la silueta")
		dentro = fuera
		tapas = Geometry2D.triangulate_polygon(fuera)
	var g := grosor * 0.5
	var c := (maxf(grosor - bisel * 2.0, grosor * 0.25) if canto < 0.0 else canto) * 0.5
	var t := PackedVector3Array()
	var f := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		for i in range(0, tapas.size(), 3):
			_poli(t, PackedVector3Array([_a3(dentro[tapas[i]], g * s), _a3(dentro[tapas[i + 1]], g * s), _a3(dentro[tapas[i + 2]], g * s)]), Vector3(0, 0, s))
	for i in n:
		var k := (i + 1) % n
		var e := fuera[k] - fuera[i]
		var hacia := Vector3(e.y, -e.x, 0.0).normalized()
		for s: float in [-1.0, 1.0]:
			_poli(f, PackedVector3Array([_a3(dentro[i], g * s), _a3(dentro[k], g * s), _a3(fuera[k], c * s), _a3(fuera[i], c * s)]), hacia * 0.2 + Vector3(0, 0, s))
		if c > 0.0008:
			_poli(f, PackedVector3Array([_a3(fuera[i], -c), _a3(fuera[k], -c), _a3(fuera[k], c), _a3(fuera[i], c)]), hacia)
	if metal_bisel == "" or metal_bisel == metal:
		t.append_array(f)
		return _funde({metal: t}, donde)
	return _funde({metal: t, metal_bisel: f}, donde)


## Cualquier otra malla (TorusMesh, SphereMesh, PrismMesh...)
func suma(metal: String, malla_: Mesh, donde := Transform3D()) -> Forjado:
	var t := malla_.get_faces()
	for i in range(0, t.size(), 3):   # Godot las da en el sentido de las agujas
		var x := t[i + 1]
		t[i + 1] = t[i + 2]
		t[i + 2] = x
	return _funde({metal: t}, donde)


func malla() -> ArrayMesh:
	var m := ArrayMesh.new()
	for metal: String in _capas:
		var c: Array = _capas[metal]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = c[0]
		a[Mesh.ARRAY_NORMAL] = c[1]
		a[Mesh.ARRAY_CUSTOM0] = c[2]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var q := StandardMaterial3D.new()
		q.resource_name = metal
		m.surface_set_material(m.get_surface_count() - 1, q)
	return m


## Lista para colgar o para Transforma.pon(). Los materiales de verdad los pone Aspecto.forja()
func pieza() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _a3(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


static func _medio(c: PackedVector3Array) -> Vector3:
	var s := Vector3.ZERO
	for p in c:
		s += p
	return s / c.size()


## Poligono convexo cuya cara mira hacia `hacia`
static func _poli(t: PackedVector3Array, c: PackedVector3Array, hacia: Vector3) -> void:
	var derecho := (c[1] - c[0]).cross(c[2] - c[0]).dot(hacia) >= 0.0
	for i in range(1, c.size() - 1):
		t.append_array([c[0], c[i], c[i + 1]] if derecho else [c[0], c[i + 1], c[i]])


func _funde(grupos: Dictionary, donde: Transform3D) -> Forjado:
	var espejo := donde.basis.determinant() < 0.0
	var caras := []          # [metal, a, b, c, normal]
	var vecinas := {}        # esquina -> caras que la tocan
	for metal: String in grupos:
		var t: PackedVector3Array = grupos[metal]
		for i in range(0, t.size(), 3):
			var p := [donde * t[i], donde * t[i + (2 if espejo else 1)], donde * t[i + (1 if espejo else 2)]]
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
			if n.length_squared() < 1e-16:
				continue
			for q: Vector3 in p:
				var k := Vector3i((q * 20000.0).round())
				if not vecinas.has(k):
					vecinas[k] = []
				vecinas[k].append(caras.size())
			caras.append([metal, p[0], p[1], p[2], n])
	for c: Array in caras:
		if not _capas.has(c[0]):
			_capas[c[0]] = [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array()]
		var capa: Array = _capas[c[0]]
		var mia: Vector3 = c[4].normalized()
		for q: Vector3 in [c[1], c[3], c[2]]:
			var suave := Vector3.ZERO
			var contorno := Vector3.ZERO
			for j: int in vecinas[Vector3i((q * 20000.0).round())]:
				var otra: Vector3 = caras[j][4]
				contorno += otra.normalized()
				if otra.normalized().dot(mia) > SUAVE:
					suave += otra
			contorno = contorno.normalized() if contorno.length() > 0.01 else mia
			capa[0].append(q)
			capa[1].append(suave.normalized())
			capa[2].append_array([contorno.x, contorno.y, contorno.z])
	return self
