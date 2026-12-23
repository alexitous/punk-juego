class_name Vidrio
extends RefCounted
## Mallas y pinturas de las barreras: vidrio liso. Por dentro van partidas en trozos cuadrados que no se notan hasta que se
## rompen. Cada vertice lleva en CUSTOM0 el centro de su trozo y un numero al azar, y en UV su sitio dentro del trozo.

const LIMA := Color(0.80, 0.97, 0.42)      ## canto de las que protegen
const MIEL := Color(1.0, 0.66, 0.16)       ## canto de las que atacan
const ESQUINAS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


## Losa cuadrada de lado 1 con el pie en el origen y una unidad de grueso: la talla de verdad la pone el sombreador
static func losa(n := 6) -> ArrayMesh:
	var st := _abre()
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for i in n:
		for j in n:
			var a := Vector2(float(i) / n - 0.5, float(j) / n)
			var b := a + Vector2.ONE / n
			var c := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.0)
			var r := azar.randf()
			for z: float in [0.5, -0.5]:
				_cara(st, [Vector3(a.x, a.y, z), Vector3(b.x, a.y, z), Vector3(b.x, b.y, z), Vector3(a.x, b.y, z)], [Vector3(0.0, 0.0, signf(z))], c, r)
			if i == 0:
				_cara(st, [Vector3(a.x, a.y, -0.5), Vector3(a.x, a.y, 0.5), Vector3(a.x, b.y, 0.5), Vector3(a.x, b.y, -0.5)], [Vector3.LEFT], c, r, 1.0)
			if i == n - 1:
				_cara(st, [Vector3(b.x, a.y, -0.5), Vector3(b.x, a.y, 0.5), Vector3(b.x, b.y, 0.5), Vector3(b.x, b.y, -0.5)], [Vector3.RIGHT], c, r, 1.0)
			if j == n - 1:
				_cara(st, [Vector3(a.x, b.y, -0.5), Vector3(b.x, b.y, -0.5), Vector3(b.x, b.y, 0.5), Vector3(a.x, b.y, 0.5)], [Vector3.UP], c, r, 1.0)
	return st.commit()


## Cupula de radio 1: un cubo hinchado hasta ser esfera, para que los trozos salgan casi cuadrados. suelo: altura del corte
static func cupula(n := 6, suelo := -0.25) -> ArrayMesh:
	var st := _abre()
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	for eje: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3.RIGHT if absf(eje.y) > 0.5 else Vector3.UP.cross(eje)
		var v := eje.cross(u)
		var en := func(x: float, y: float) -> Vector3:
			return (eje + u * tan((x / n - 0.5) * PI * 0.5) + v * tan((y / n - 0.5) * PI * 0.5)).normalized()
		for i in n:
			for j in n:
				var alto := -2.0
				for q in ESQUINAS:
					alto = maxf(alto, (en.call(i + q.x, j + q.y) as Vector3).y)
				if alto < suelo:
					continue
				var c: Vector3 = en.call(i + 0.5, j + 0.5)
				var r := azar.randf()
				for k in 4:   # cada trozo en cuatro, para que quede redondo
					var o := Vector2(k % 2, floorf(k / 2.0)) * 0.5
					var p: Array[Vector3] = []
					var uv: Array[Vector2] = []
					for q in ESQUINAS:
						uv.append(o + q * 0.5)
						p.append(en.call(i + o.x + q.x * 0.5, j + o.y + q.y * 0.5))
					_cara(st, p, p, c, r, 0.0, uv)
	return st.commit()


static func _abre() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	return st


## Cuadrilatero. normales: una para todo o una por esquina. canto: 1 en los bordes de la losa
static func _cara(st: SurfaceTool, v: Array[Vector3], normales: Array[Vector3], centro: Vector3, azar: float, canto := 0.0, uv := ESQUINAS) -> void:
	st.set_custom(0, Color(centro.x, centro.y, centro.z, azar))
	st.set_uv2(Vector2(canto, 0.0))
	# Godot dibuja las caras que van en el sentido de las agujas
	var derecho := (v[1] - v[0]).cross(v[2] - v[0]).dot(normales[0]) < 0.0
	for i: int in ([0, 1, 2, 0, 2, 3] if derecho else [0, 2, 1, 0, 3, 2]):
		st.set_normal(normales[i] if normales.size() == 4 else normales[0])
		st.set_uv(uv[i])
		st.add_vertex(v[i])


## Las dos pasadas de una cupula: primero las caras del fondo y encima las de delante
static func pinta_cupula() -> Array[ShaderMaterial]:
	var dos: Array[ShaderMaterial] = []
	for s: String in ["res://sombreadores/cupula_fondo.gdshader", "res://sombreadores/cupula.gdshader"]:
		var q := ShaderMaterial.new()
		q.shader = load(s)
		q.render_priority = dos.size()
		dos.append(q)
	dos[0].next_pass = dos[1]
	return dos


## Cuatro impactos como mucho, para los sombreadores
static func impactos(golpes: Array[Vector4], fuerzas: Array[float], pinturas: Array[ShaderMaterial]) -> void:
	var g := PackedVector4Array()
	var f := PackedFloat32Array()
	for i in 4:
		g.append(golpes[i] if i < golpes.size() else Vector4(0.0, 1.0, 0.0, 9.0))
		f.append(fuerzas[i] if i < fuerzas.size() else 0.0)
	for q in pinturas:
		q.set_shader_parameter("golpes", g)
		q.set_shader_parameter("fuerzas", f)
