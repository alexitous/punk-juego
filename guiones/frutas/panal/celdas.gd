class_name Celdas
extends RefCounted
## Malla de celdas hexagonales. La esfera es el dual de un icosaedro subdividido: hexagonos y 12 pentagonos.
## UV.x: 0 en el centro de la celda y 1 en el borde. CUSTOM0: centro de la celda y un numero al azar.


static func esfera(n: int, suelo: float) -> ArrayMesh:
	var fi := (1.0 + sqrt(5.0)) / 2.0
	var ico: Array[Vector3] = []
	for v in [[-1, fi, 0], [1, fi, 0], [-1, -fi, 0], [1, -fi, 0], [0, -1, fi], [0, 1, fi], [0, -1, -fi], [0, 1, -fi], [fi, 0, -1], [fi, 0, 1], [-fi, 0, -1], [-fi, 0, 1]]:
		ico.append(Vector3(v[0], v[1], v[2]).normalized())
	# una celda mirando justo hacia arriba
	var gira := Quaternion(ico[1], Vector3.UP)
	for i in ico.size():
		ico[i] = gira * ico[i]
	var caras := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var puntos: Array[Vector3] = []
	var indice := {}
	var vecinas := {}
	for c in caras:
		var a := ico[c[0]]
		var b := ico[c[1]]
		var d := ico[c[2]]
		var fila := {}
		for i in n + 1:
			for j in n + 1 - i:
				var p := ((a * (n - i - j) + b * i + d * j) / n).normalized()
				var k := Vector3i((p * 4096.0).round())
				if not indice.has(k):
					indice[k] = puntos.size()
					puntos.append(p)
				fila[Vector2i(i, j)] = indice[k]
		for i in n:
			for j in n - i:
				_triangulo(vecinas, puntos, fila[Vector2i(i, j)], fila[Vector2i(i + 1, j)], fila[Vector2i(i, j + 1)])
				if i + j < n - 1:
					_triangulo(vecinas, puntos, fila[Vector2i(i + 1, j)], fila[Vector2i(i + 1, j + 1)], fila[Vector2i(i, j + 1)])
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i: int in vecinas:
		var c := puntos[i]
		if c.y < suelo:
			continue
		var x := c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := c.cross(x)
		var esquinas: Array = vecinas[i]
		esquinas.sort_custom(func(p: Vector3, q: Vector3) -> bool: return atan2(p.dot(y), p.dot(x)) < atan2(q.dot(y), q.dot(x)))
		var r := azar.randf()
		for k in esquinas.size():
			for v in [[c, 0.0], [esquinas[(k + 1) % esquinas.size()], 1.0], [esquinas[k], 1.0]]:
				st.set_normal(v[0])
				st.set_uv(Vector2(v[1], r))
				st.set_custom(0, Color(c.x, c.y, c.z, r))
				st.add_vertex(v[0])
	return st.commit()


static func _triangulo(vecinas: Dictionary, p: Array[Vector3], a: int, b: int, c: int) -> void:
	var m := (p[a] + p[b] + p[c]).normalized()
	for i in [a, b, c]:
		if not vecinas.has(i):
			vecinas[i] = []
		vecinas[i].append(m)
