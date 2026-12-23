class_name SiestaMalla
extends RefCounted
## Construye las piezas de la fruta Siesta en una sola superficie: siluetas hinchadas como un cojin, placas, tornos, tubos y telas, con el color
## en los vertices y su contorno de tinta dentro (las mismas caras del reves). Asi cada pieza, o un MultiMesh entero, se dibuja de una vez.
## SiestaMalla.new().pinta(SiestaMalla.CREMA).hinchado(silueta, 0.2).pinta(SiestaMalla.NOCHE).placa(...).malla()
## COLOR.a: 1 cuerpo, 0 contorno. UV: metros de tela. UV2.x: que dibujo lleva. CUSTOM0: por donde pasa la bisagra (eje Z) y cuanto gira con `giro`.

const NOCHE := Color(0.20, 0.21, 0.45)
const LAVANDA := Color(0.64, 0.56, 0.90)
const CREMA := Color(0.98, 0.94, 0.85)
const LANA := Color(0.97, 0.93, 0.87)
const ORO := Color(0.96, 0.75, 0.32)
const MADERA := Color(0.74, 0.53, 0.34)
const CORAL := Color(0.92, 0.46, 0.48)

enum { LISA, CUADROS, RAYAS, RIZOS, ESFERA, VETA }

var tinte := CREMA
var dibujo := LISA
var eje := Vector4.ZERO

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _k := PackedFloat32Array()
var _i := PackedInt32Array()


## Color y dibujo de lo que venga detras
func pinta(c: Color, dibujo_ := LISA) -> SiestaMalla:
	tinte = c
	dibujo = dibujo_
	return self


## Lo que venga detras gira alrededor del eje Z que pasa por `donde`. cuanto: 1 con `giro`, -1 al contrario, 0 fijo
func bisagra(donde := Vector3.ZERO, cuanto := 0.0) -> SiestaMalla:
	eje = Vector4(donde.x, donde.y, donde.z, cuanto)
	return self


# ---------------------------------------------------------------- siluetas

## Curva cerrada y suave que pasa por esos puntos
static func curva(p: Array, tramos := 4) -> PackedVector2Array:
	var r := PackedVector2Array()
	var n := p.size()
	for i in n:
		for k in tramos:
			r.append((p[i] as Vector2).cubic_interpolate(p[(i + 1) % n], p[(i + n - 1) % n], p[(i + 2) % n], float(k) / tramos))
	return r


## Borde de una nube: circulos de radio r alrededor de una elipse, vistos como una sola mancha. Con cinco puntos por circulo (`muestras`) ya es
## redondo. mas: otros circulos sueltos, (x, y, radio), para un rabo
static func nube(rx: float, ry: float, cuantos: int, r: float, giro := 0.0, muestras := 0, mas: Array = []) -> PackedVector2Array:
	var centros := []
	for i in cuantos:
		var a := TAU * (i + giro) / cuantos
		centros.append(Vector3(cos(a) * rx, sin(a) * ry, r))
	centros.append_array(mas)
	if muestras <= 0:
		muestras = cuantos * 5
	var p := PackedVector2Array()
	for i in muestras:
		# los picos, entre dos circulos, caen justo en una muestra
		var d := Vector2.from_angle(TAU * (i + (giro + 0.5) * muestras / cuantos) / muestras)
		var lejos := 0.02
		for c: Vector3 in centros:
			var b := d.dot(Vector2(c.x, c.y))
			var h := c.z * c.z - c.x * c.x - c.y * c.y + b * b
			if h > 0.0:
				lejos = maxf(lejos, b + sqrt(h))
		p.append(d * lejos)
	return p


## Rectangulo de cojin: lados que se meten y esquinas en punta
static func cojin(rx: float, ry: float, mete := 0.10, tramos := 7) -> PackedVector2Array:
	var e := [Vector2(rx, ry), Vector2(-rx, ry), Vector2(-rx, -ry), Vector2(rx, -ry)]
	var p := PackedVector2Array()
	for i in 4:
		var a: Vector2 = e[i]
		var b: Vector2 = e[(i + 1) % 4]
		var dentro := -(a + b).normalized()
		for k in tramos:
			var u := float(k) / tramos
			p.append(a.lerp(b, u) + dentro * mete * (1.0 - pow(absf(u * 2.0 - 1.0), 2.6)))
	return p


# ---------------------------------------------------------------- cuerpos

## Silueta (en el plano XY, sin huecos vista desde su centro) inflada como un cojin: el perfil es exacto y el resto se redondea hacia las dos caras.
## espina: medio largo del lomo, sobre X. alisa: 0..1, cuanto se borran hacia dentro los picos del borde. cenefa: color de la tira del canto
func hinchado(silueta: PackedVector2Array, medio: float, donde := Transform3D(), espina := 0.0, anillos := 4, alisa := 0.0, cenefa := Color(0, 0, 0, 0), panza := 1.0) -> SiestaMalla:
	var s := silueta.duplicate()
	if Geometry2D.is_polygon_clockwise(s):
		s.reverse()
	var n := s.size()
	var bajo := s[0]
	var alto := s[0]
	for p in s:
		bajo = bajo.min(p)
		alto = alto.max(p)
	var centro := (bajo + alto) * 0.5
	# hacia donde encoge cada punto del borde, y el borde sin picos
	var lomo := PackedVector2Array()
	var liso := s
	for p in s:
		lomo.append(Vector2(clampf(p.x, centro.x - espina, centro.x + espina), centro.y))
	if alisa > 0.0:
		liso = PackedVector2Array()
		var w := maxi(1, n / 9)
		var suma := Vector2.ZERO
		for k in range(-w, w + 1):
			suma += s[(k + n) % n]
		for i in n:
			liso.append(suma / (2.0 * w + 1.0))
			suma += s[(i + w + 1) % n] - s[(i - w + n) % n]
	# de la cara de atras a la de delante, pasando por el borde
	var filas: Array[PackedVector3Array] = []
	var telas: Array[PackedVector2Array] = []
	for k in range(-anillos, anillos + 1):
		var a := PI * 0.5 * absi(k) / anillos
		var f := 1.0 - cos(a)
		var z := medio * pow(sin(a), panza) * signi(k)
		var g := minf(1.0, f * 2.4) * alisa
		var fila := PackedVector3Array()
		var tela_ := PackedVector2Array()
		for i in n:
			var p := s[i].lerp(liso[i], g).lerp(lomo[i], f)
			tela_.append(p)
			fila.append(Vector3(p.x, p.y, z))
		filas.append(fila)
		telas.append(tela_)
	var bandas := [[0, filas.size() - 1, tinte]]
	if cenefa.a > 0.0:
		bandas = [[0, anillos - 1, tinte], [anillos - 1, anillos + 1, cenefa], [anillos + 1, filas.size() - 1, tinte]]
	return _rejilla(filas, telas, true, false, donde, bandas)


## Placa recortada con los cantos comidos (Forjado.placa)
func placa(silueta: PackedVector2Array, grosor: float, donde := Transform3D(), bisel := 0.012, canto := -1.0) -> SiestaMalla:
	return _forjado(Forjado.new().placa("x", silueta, grosor, Transform3D(), bisel, canto), donde)


## Dibujo plano y sin contorno sobre otra pieza (un ojo, el nervio de una pluma), de cara a +Z de `donde`
func calca(silueta: PackedVector2Array, donde := Transform3D()) -> SiestaMalla:
	var s := silueta.duplicate()
	if Geometry2D.is_polygon_clockwise(s):
		s.reverse()
	var t := Geometry2D.triangulate_polygon(s)
	for i in range(0, t.size(), 3):
		var q := [s[t[i]], s[t[i + 1]], s[t[i + 2]]]
		var derecho: bool = (q[1] - q[0]).cross(q[2] - q[0]) > 0.0
		for k: int in ([0, 2, 1] if derecho else [0, 1, 2]):
			_i.append(_v.size())
			_punto(donde * _a3(q[k], 0.0), donde.basis.z + Vector3.UP * 0.4, Color(tinte.r, tinte.g, tinte.b, 1.0), q[k])
	return self


## Perfil (radio, altura) que gira alrededor de Y, de abajo arriba por fuera. Los cantos de mas de 40 grados se quedan vivos
func torno(perfil: PackedVector2Array, donde := Transform3D(), lados := 16) -> SiestaMalla:
	var m := perfil.size() - 1
	var fuera := PackedVector2Array()           # normal de cada tramo del perfil
	for i in m:
		var d := perfil[i + 1] - perfil[i]
		fuera.append(Vector2(d.y, -d.x).normalized())
	var vuelta := PackedVector2Array()
	for k in lados:
		vuelta.append(Vector2.from_angle(TAU * k / lados))
	var linea: Array[PackedVector2Array] = []   # por donde crece el contorno en cada punto
	for i in m:
		var de := (fuera[i] + fuera[i - 1]).normalized() if i > 0 else (Vector2(0.0, fuera[0].y) if perfil[0].x < 0.001 else fuera[0])
		var hasta := (fuera[i] + fuera[i + 1]).normalized() if i < m - 1 else (Vector2(0.0, fuera[i].y) if perfil[m].x < 0.001 else fuera[i])
		var luz0 := de if i > 0 and fuera[i].dot(fuera[i - 1]) > 0.76 else fuera[i]
		var luz1 := hasta if i < m - 1 and fuera[i].dot(fuera[i + 1]) > 0.76 else fuera[i]
		linea.append(PackedVector2Array([luz0, luz1, de, hasta]))
	for tinta_: bool in [false, true]:
		var c := Color(tinte.r, tinte.g, tinte.b, 0.0 if tinta_ else 1.0)
		for i in m:
			var base := _v.size()
			for j in 2:
				var p := perfil[i + j]
				var n: Vector2 = linea[i][j + (2 if tinta_ else 0)]
				for v in vuelta:
					_punto(donde * Vector3(v.x * p.x, p.y, v.y * p.x), donde.basis * Vector3(v.x * n.x, n.y, v.y * n.x), c, Vector2(p.x, p.y))
			for k in lados:
				var k2 := (k + 1) % lados
				_i.append_array([base + k, base + k2, base + lados + k2, base + k, base + lados + k2, base + lados + k] if not tinta_ else [base + k, base + lados + k2, base + k2, base + k, base + lados + k, base + lados + k2])
	return self


## Rosquilla ovalada en el plano XY
func toro(rx: float, ry: float, gordo: float, donde := Transform3D(), lados := 24, caras := 8) -> SiestaMalla:
	var filas: Array[PackedVector3Array] = []
	for i in lados:
		var a := TAU * i / lados
		var c := Vector3(cos(a) * rx, sin(a) * ry, 0.0)
		var fuera := Vector3(cos(a) * ry, sin(a) * rx, 0.0).normalized()
		var fila := PackedVector3Array()
		for k in caras:
			var b := TAU * k / caras
			fila.append(c + fuera * cos(b) * gordo + Vector3.FORWARD * sin(b) * gordo)
		filas.append(fila)
	return tela(filas, donde, true, true)


## Tubo que sigue una curva, con un radio para cada punto. Acaba en punta redondeada
func tubo(c: PackedVector3Array, radios: PackedFloat32Array, caras := 10, donde := Transform3D(), metros := 1.0) -> SiestaMalla:
	var l := ZarzaMalla.lados(c, Vector3.BACK)
	var filas: Array[PackedVector3Array] = []
	var n := c.size()
	for i in n:
		var t := (c[mini(i + 1, n - 1)] - c[maxi(i - 1, 0)]).normalized()
		var m := t.cross(l[i])
		var fila := PackedVector3Array()
		for k in caras:
			var a := TAU * k / caras
			fila.append(c[i] + (l[i] * cos(a) + m * sin(a)) * radios[i])
		filas.append(fila)
	return tela(filas, donde, true, false, 0.0, metros)


## Superficie a partir de filas de puntos del mismo tamano. vuelta: cada fila se cierra; cierra: la ultima fila enlaza con la primera.
## forro: metros hacia dentro a los que lleva otra cara por detras (una manta se ve por los dos lados). Vista desde fuera, la fila avanza en
## sentido contrario a las agujas y las filas van de abajo arriba
func tela(filas: Array[PackedVector3Array], donde := Transform3D(), vuelta := true, cierra := false, forro := 0.0, metros := 1.0, vueltas := 1.0) -> SiestaMalla:
	var nc := filas[0].size()
	var telas: Array[PackedVector2Array] = []
	var largo := 0.0
	for i in filas.size():
		if i > 0:
			largo += (filas[i][0].distance_to(filas[i - 1][0]) + filas[i][nc / 2].distance_to(filas[i - 1][nc / 2])) * 0.5 * metros
		var t := PackedVector2Array()
		for k in nc:
			t.append(Vector2(float(k) / nc * vueltas, largo))
		telas.append(t)
	return _rejilla(filas, telas, vuelta, cierra, donde, [[0, filas.size() - (0 if cierra else 1), tinte]], forro)


# ---------------------------------------------------------------- por dentro

static func _a3(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## Rejilla de puntos: `filas` van de un extremo al otro y cada una da la vuelta contra las agujas del reloj vista desde fuera. Cada punto se
## guarda una vez (y otra para el contorno), con la normal sacada de sus vecinos: es rapido, y estas mallas se hacen en el telefono al cargar.
## bandas: [fila, fila, color]. forro: metros hacia dentro de otra cara que mira al reves
func _rejilla(filas: Array[PackedVector3Array], telas: Array[PackedVector2Array], vuelta: bool, cierra: bool, donde: Transform3D, bandas: Array, forro := 0.0) -> SiestaMalla:
	var nf := filas.size()
	var nc := filas[0].size()
	var puntos: Array[PackedVector3Array] = []
	var normales: Array[PackedVector3Array] = []
	for i in nf:
		var f := filas[i]
		var sube := filas[(i + 1) % nf] if cierra or i < nf - 1 else f
		var baja := filas[(i + nf - 1) % nf] if cierra or i > 0 else f
		var ns := PackedVector3Array()
		var centro := Vector3.INF
		for k in nc:
			var de := f[k - 1] if k > 0 else (f[nc - 1] if vuelta else f[0])
			var a := f[k + 1] if k < nc - 1 else (f[0] if vuelta else f[k])
			var n := (a - de).cross(sube[k] - baja[k])
			if n.length_squared() < 1e-13:      # un polo, donde la fila entera es un punto: hacia fuera de la de al lado
				if centro == Vector3.INF:
					centro = Vector3.ZERO
					for p in (baja if i == nf - 1 else sube):
						centro += p / nc
				n = f[k] - centro
			ns.append((donde.basis * n).normalized())
		normales.append(ns)
		puntos.append(donde * f)
	var cual := PackedVector2Array()
	cual.resize(nc)
	cual.fill(Vector2(dibujo, 0.0))
	var gira := PackedFloat32Array()
	for k in nc:
		gira.append_array([eje.x, eje.y, eje.z, eje.w])
	for b: Array in bandas:
		for capa in (3 if forro > 0.0 else 2):      # cuerpo, contorno y forro
			var color: Color = b[2]
			color = color.darkened(0.22) if capa == 2 else color
			color.a = 0.0 if capa == 1 else 1.0
			var tintes := PackedColorArray()
			tintes.resize(nc)
			tintes.fill(color)
			var base := _v.size()
			var cuantas: int = b[1] - b[0] + (0 if cierra else 1)
			for i in range(b[0], b[0] + cuantas):
				if capa == 2:
					for k in nc:
						_v.append(puntos[i][k] - normales[i][k] * forro)
						_n.append(-normales[i][k])
				else:
					_v.append_array(puntos[i])
					_n.append_array(normales[i])
				_c.append_array(tintes)
				_uv.append_array(telas[i])
				_uv2.append_array(cual)
				_k.append_array(gira)
			for i in (cuantas if cierra else cuantas - 1):
				var x := base + i * nc
				var y := base + ((i + 1) % cuantas) * nc
				for k in (nc if vuelta else nc - 1):
					var j := k + 1 if k < nc - 1 else 0
					# Godot quiere las caras en el sentido de las agujas; el contorno y el forro, del reves
					_i.append_array([x + k, y + j, x + j, x + k, y + k, y + j] if capa == 0 else [x + k, x + j, y + j, x + k, y + j, y + k])
	return self


func _forjado(f: Forjado, donde: Transform3D) -> SiestaMalla:
	var cara := Color(tinte.r, tinte.g, tinte.b, 1.0)
	var borde := Color(tinte.r, tinte.g, tinte.b, 0.0)
	var b := donde.basis
	for metal: String in f._capas:
		var c: Array = f._capas[metal]
		var v: PackedVector3Array = c[0]
		for i in range(0, v.size(), 3):
			for k: int in [0, 1, 2]:
				_i.append(_v.size())
				_punto(donde * v[i + k], b * c[1][i + k], cara, Vector2(v[i + k].x, v[i + k].y))
			for k: int in [0, 2, 1]:
				var h := Vector3(c[2][(i + k) * 3], c[2][(i + k) * 3 + 1], c[2][(i + k) * 3 + 2])
				_i.append(_v.size())
				_punto(donde * v[i + k], b * h, borde, Vector2(v[i + k].x, v[i + k].y))
	return self


func _punto(p: Vector3, n: Vector3, c: Color, uv: Vector2) -> void:
	_v.append(p)
	_n.append(n.normalized())
	_c.append(c)
	_uv.append(uv)
	_uv2.append(Vector2(dibujo, 0.0))
	_k.append_array([eje.x, eje.y, eje.z, eje.w])


func triangulos() -> int:
	return _i.size() / 3


func malla() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _k
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


# ---------------------------------------------------------------- materiales y nodos

static func pintura(grosor := 0.0046) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/siesta_tela.gdshader")
	q.set_shader_parameter("grosor", grosor)
	return q


static func nodo(m: Mesh, grosor := 0.0046) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = pintura(grosor)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.extra_cull_margin = 1.0
	return n


## Varias copias de una malla en una sola llamada. INSTANCE_CUSTOM.x es el giro de las bisagras de cada una
static func grupo(m: Mesh, cuantas: int, grosor := 0.0046) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.use_colors = true
	n.multimesh.use_custom_data = true
	n.multimesh.mesh = m
	n.multimesh.instance_count = cuantas
	n.multimesh.custom_aabb = AQUI_Y_ALLI
	for i in cuantas:
		n.multimesh.set_instance_color(i, Color.WHITE)
		n.multimesh.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
		n.multimesh.set_instance_transform(i, NADA)
	n.material_override = pintura(grosor)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


## Caja de los grupos: sus copias se colocan en el mundo y el nodo se queda en el origen, asi que tiene que abarcar todo el escenario
const AQUI_Y_ALLI := AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))

## Colocacion de lo que ahora no se ve
const NADA := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -30, 0))


## Angulo (alrededor de Y) con que se dibuja algo cuyo perfil mira hacia +X y que va en la direccion `va`. Si la camara lo viera por detras o de
## frente, lo ladea lo justo para que se entienda la silueta: en un movil, una oveja de espaldas es una bola
static func de_lado(nodo_: Node3D, donde: Vector3, va: Vector3, ladea := 0.95, lado := 1.0) -> float:
	var suyo := atan2(-va.z, va.x)
	var c := nodo_.get_viewport().get_camera_3d() if nodo_.is_inside_tree() else null
	if c == null:
		return suyo
	var ojo := donde - c.global_position
	var mira := atan2(-ojo.z, ojo.x)                 # hacia el fondo de la pantalla
	var d := wrapf(suyo - mira, -PI, PI)
	var s := signf(d) if absf(d) > 0.12 and absf(d) < PI - 0.12 else lado
	return mira + s * clampf(absf(d), ladea, PI - ladea)


## Hay una pared (capa 1) entre esos dos puntos?
static func pared(nodo_: Node3D, a: Vector3, b: Vector3) -> bool:
	return not nodo_.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
