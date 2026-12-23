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


## Lados de un hexagono con la punta hacia arriba, empezando por arriba a la izquierda, en la cuadricula (medios anchos, fila)
const VECINAS := [Vector2i(-1, 1), Vector2i(-2, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(2, 0), Vector2i(1, 1)]


## Muro de hexagonos doblado sobre un arco de radio `curva`, con el pie en el origen y la cara de fuera hacia +Z.
## `filas`: celdas de cada fila, de abajo arriba; una fila par y otra impar para que encajen. `lado`: lado del hexagono.
## Mismo formato que la esfera, pero cada celda es una losa con grosor: dos caras y sus cantos.
## UV2.x: 1 en los lados que dan al exterior del muro. UV2.y: 0 en las caras y de 1 a 2 a lo ancho del canto.
static func muro(filas: PackedInt32Array, lado: float, base: float, curva: float, grosor: float) -> ArrayMesh:
	var sitios := {}
	for i in filas.size():
		for j in filas[i]:
			sitios[Vector2i(2 * j - filas[i] + 1, i)] = true
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for q: Vector2i in sitios:
		var c := Vector2(q.x * sqrt(3.0) * 0.5 * lado, base + q.y * 1.5 * lado)
		var r := azar.randf()
		var medio := dobla(c, 0.0, curva)
		st.set_custom(0, Color(medio.x, medio.y, medio.z, r))
		for k in 6:
			var e0 := c + Vector2.from_angle(PI / 2.0 + PI / 3.0 * k) * lado
			var e1 := c + Vector2.from_angle(PI / 2.0 + PI / 3.0 * (k + 1)) * lado
			var fuera := 0.0 if sitios.has(q + VECINAS[k]) else 1.0
			for cara: float in [1.0, -1.0]:
				var d := cara * grosor * 0.5
				for v in ([[c, 0.0], [e1, 1.0], [e0, 1.0]] if cara > 0.0 else [[c, 0.0], [e0, 1.0], [e1, 1.0]]):
					var a: float = v[0].x / curva
					st.set_normal(Vector3(sin(a), 0.0, cos(a)) * cara)
					st.set_uv(Vector2(v[1], r))
					st.set_uv2(Vector2(fuera, 0.0))
					st.add_vertex(dobla(v[0], d, curva))
			var n := (dobla((e0 + e1) * 0.5, 0.0, curva) - medio).normalized()
			for v in [[e0, 1.0], [e1, 1.0], [e1, -1.0], [e0, 1.0], [e1, -1.0], [e0, -1.0]]:
				st.set_normal(n)
				st.set_uv(Vector2(1.0, r))
				st.set_uv2(Vector2(fuera, 1.5 + 0.5 * v[1]))
				st.add_vertex(dobla(v[0], v[1] * grosor * 0.5, curva))
	st.index()
	return st.commit()


## Punto del muro a `p.x` metros del centro a lo largo del arco, `p.y` de altura y `d` hacia fuera
static func dobla(p: Vector2, d: float, curva: float) -> Vector3:
	var a := p.x / curva
	return Vector3(sin(a) * (curva + d), p.y, cos(a) * (curva + d) - curva)
