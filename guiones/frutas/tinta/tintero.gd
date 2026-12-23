class_name Tintero
extends RefCounted
## Lo que comparten las cinco habilidades de la fruta Tinta: paleta, ruido, mallas y la forma de herir y de manchar.

const NEGRO := Color(0.07, 0.07, 0.13)
const INDIGO := Color(0.22, 0.20, 0.46)
const LILA := Color(0.66, 0.64, 0.96)
const MIRA := Color(0.47, 0.44, 0.86)      ## aro de punteria: lila que se ve sobre el papel
const CASTIGO := 1.3                       ## la Tinta hiere un 30 % mas a quien ya esta manchado

static var _ruido: ImageTexture
static var _plano: PlaneMesh
static var _gota: ArrayMesh
static var _bola: ArrayMesh
static var _perla: ArrayMesh


static func ruido() -> Texture2D:
	if _ruido == null:
		var f := FastNoiseLite.new()
		f.seed = 7
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.035
		f.fractal_octaves = 3
		var i := f.get_seamless_image(128, 128)
		i.generate_mipmaps()
		_ruido = ImageTexture.create_from_image(i)
	return _ruido


## Material con uno de los sombreadores de la fruta (sombreadores/tinta_<nombre>.gdshader)
static func pintura(nombre: String) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/tinta_%s.gdshader" % nombre)
	q.set_shader_parameter("ruido", ruido())
	return q


## Cuadrado tumbado de 2 x 2 m
static func plano() -> PlaneMesh:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.0, 2.0)
	return _plano


## Gota con la punta hacia arriba, de radio 0.5
static func gota() -> ArrayMesh:
	if _gota == null:
		_gota = torno(PackedVector2Array([Vector2(0, -0.5), Vector2(0.33, -0.40), Vector2(0.5, -0.08), Vector2(0.40, 0.24), Vector2(0.17, 0.62), Vector2(0, 1.0)]), 8)
	return _gota


## Bola de radio 1
static func bola() -> ArrayMesh:
	if _bola == null:
		var p := PackedVector2Array()
		for i in 9:
			var a := -PI / 2.0 + PI * i / 8.0
			p.append(Vector2(cos(a), sin(a)))
		_bola = torno(p, 14)
	return _bola


## Bola de radio 1 con pocos triangulos, para lo que se ve pequeno
static func perla() -> ArrayMesh:
	if _perla == null:
		_perla = torno(PackedVector2Array([Vector2(0, -1), Vector2(0.78, -0.62), Vector2(1.0, 0.0), Vector2(0.74, 0.67), Vector2(0, 1)]), 8)
	return _perla


## Gira un perfil (radio, altura), de abajo arriba, alrededor de Y. UV.x: alrededor; UV.y: a lo largo del perfil
static func torno(perfil: PackedVector2Array, lados := 8) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	var filas := perfil.size()
	for i in filas:
		var t := perfil[mini(i + 1, filas - 1)] - perfil[maxi(i - 1, 0)]
		var h := Vector2(t.y, -t.x).normalized()
		if perfil[i].x < 0.0001:
			h = Vector2(0.0, -1.0 if i == 0 else 1.0)
		for k in lados + 1:
			var a := TAU * k / lados
			v.append(Vector3(perfil[i].x * cos(a), perfil[i].y, perfil[i].x * sin(a)))
			n.append(Vector3(h.x * cos(a), h.y, h.x * sin(a)))
			uv.append(Vector2(float(k) / lados, float(i) / (filas - 1)))
	for i in filas - 1:
		for k in lados:
			var a := i * (lados + 1) + k
			var b := a + lados + 1
			ind.append_array([a, a + 1, b + 1, a, b + 1, b])
	return malla(v, n, uv, ind)


static func malla(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, ind: PackedInt32Array, extra := PackedFloat32Array(), uv2 := PackedVector2Array()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ind
	if not uv2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = uv2
	var forma := 0
	if not extra.is_empty():
		a[Mesh.ARRAY_CUSTOM0] = extra
		forma = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, forma)
	return m


## Los que la Tinta puede herir: de otro bando y en pie
static func enemigos(quien: Luchador) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie():
			hay.append(e)
	return hay


static func en_plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func manchado(e: Luchador) -> bool:
	var m := TintaManchado.de(e)
	return m != null and m.moja()


## Lo deja manchado (o renueva la mancha que ya tuviera)
static func mancha(e: Luchador) -> void:
	if not e.en_pie() or e.intocable:
		return
	var m := TintaManchado.de(e)
	if m != null:
		m.renueva()
	else:
		TintaManchado.pon(e)


## Golpe de tinta: hiere (mas si ya estaba manchado) y mancha
static func hiere(e: Luchador, dano: float, hacia: Vector3, fuerza := 2.0) -> void:
	e.recibe(dano * (CASTIGO if manchado(e) else 1.0), hacia, fuerza)
	mancha(e)


## Quita vida sin interrumpir lo que este haciendo: pisar tinta no es un golpe. El que lo tumba si va por recibe()
static func desgasta(e: Luchador, dano: float) -> void:
	if not e.en_pie() or e.intocable:
		return
	dano *= CASTIGO if manchado(e) else 1.0
	mancha(e)
	var quita := dano * e.encaja
	if e.retiene or e.vida - quita <= 0.0:
		e.recibe(dano, Vector3.ZERO, 0.0)
		return
	e.golpeado.emit(quita, Vector3.ZERO)
	e.vida -= quita
	if e.marcador:
		e.marcador.texto(e.global_position + Vector3.UP * (e.alto + 0.15), "-%d" % roundi(quita), Color(0.36, 0.32, 0.74))


## Hay una barrera de otro entre los dos puntos. Solo mira: no cuenta como golpe parado. Las que tambien son ataques no tapan: choca con ellas
static func tapado(quien: Luchador, a: Vector3, b: Vector3) -> bool:
	for n in quien.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != quien and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return false


## Hacia donde sale un ataque: el elegido o el de delante; si no, el mas cercano; si no, el joystick, y si no, a donde mire
static func frente(j: Jugador, alcance: float) -> Vector3:
	var e := j.blanco(alcance)
	if e == null:
		var cerca := 4.0
		for o in enemigos(j):
			var d := en_plano(o.global_position, j.global_position)
			if d < cerca:
				cerca = d
				e = o
	if e != null and en_plano(e.global_position, j.global_position) > 0.05:
		var d := e.global_position - j.global_position
		return Vector3(d.x, 0.0, d.z).normalized()
	var v := joystick(j)
	return v if v != Vector3.ZERO else Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))


## Direccion del joystick en el mundo, o cero
static func joystick(j: Jugador) -> Vector3:
	var v := j.entrada.vector if j.entrada else Vector2.ZERO
	return Vector3(v.x, 0.0, v.y).normalized().rotated(Vector3.UP, j.camara.guinada) if v.length() > 0.0 else Vector3.ZERO


## Oscurece el cuerpo del personaje como si estuviera empapado en tinta: 0, nada; 1, del todo
static func tizna(j: Jugador, cuanto: float) -> void:
	var c := Color.WHITE.lerp(Color(0.34, 0.32, 0.56), clampf(cuanto, 0.0, 1.0))
	for p in j._pinturas:
		p.set_shader_parameter("tinte", c)


# --- iconos ---

## Pincelada en arco: empieza gruesa y redonda y acaba en hebras
static func brochazo(lienzo: CanvasItem, c: Vector2, radio: float, desde: float, hasta: float, grueso: float, col: Color) -> void:
	var fuera := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 15:
		var s := i / 14.0
		var d := Vector2.from_angle(lerpf(desde, hasta, s * 0.80))
		var g := grueso * (1.0 - 0.55 * s) * 0.5
		fuera.append(c + d * (radio + g))
		dentro.append(c + d * (radio - g))
	dentro.reverse()
	lienzo.draw_colored_polygon(fuera + dentro, col)
	lienzo.draw_circle(c + Vector2.from_angle(desde) * radio, grueso * 0.5, col)
	for k: float in [-0.16, 0.02, 0.19]:
		var a := lerpf(desde, hasta, 0.78)
		lienzo.draw_arc(c, radio + grueso * k, a, lerpf(desde, hasta, 1.0 - absf(k) * 0.5), 8, col, grueso * 0.11, true)


static func icono_gota(lienzo: CanvasItem, c: Vector2, r: float, col: Color, giro := 0.0) -> void:
	var p := PackedVector2Array()
	for i in 14:
		var a := PI * 0.5 + TAU * i / 14.0
		var v := Vector2(cos(a), sin(a)) * r
		if v.y < 0.0:   # la punta, hacia arriba
			v = Vector2(v.x * (1.0 + v.y / r * 0.85), v.y * 1.9)
		p.append(c + v.rotated(giro))
	lienzo.draw_colored_polygon(p, col)
