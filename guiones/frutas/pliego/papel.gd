class_name PliegoPapel
extends RefCounted
## Construye figuras de papel por codigo: caras planas con su color, sus pliegues marcados y su contorno de tinta, en una sola malla.
## Cada esquina sabe tambien donde estaba en la hoja sin doblar, y asi el sombreador (pliego_papel) pliega, despliega, arruga y desinfla la figura.
## Y lo que comparten las cinco habilidades: paleta, a quien se hiere, hacia donde se lanza y el ritmo a golpes de los pliegues.

const BERMELLON := Color(0.86, 0.29, 0.19)
const ESTRAZA := Color(0.79, 0.61, 0.40)
const AZUL := Color(0.22, 0.39, 0.67)
const CREMA := Color(0.96, 0.89, 0.73)
const NOCHE := Color(0.14, 0.14, 0.24)
const BOCA := Color(0.42, 0.08, 0.10)
const AMBAR := Color(1.0, 0.78, 0.22)
const LEJOS := 9.0             ## metros a un lado que no lleva pliegue

static var _sombreador: Shader
static var _plano: PlaneMesh

# como son las caras que se van poniendo
var color := BERMELLON
var hoja := Callable()         ## (esquina) -> su sitio en la hoja sin doblar
var turno := Callable()        ## (esquina) -> de 0 a 1, cuando le toca doblarse
var dentro := Vector3.ZERO     ## las caras miran hacia fuera de este punto
var parte := 0                 ## parte articulada a la que pertenecen
var espejo := false            ## cada cara se pone dos veces, tambien al otro lado de x = 0
var otra_parte := 0            ## y esa es la parte de las del otro lado

var _v := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _k0 := PackedFloat32Array()
var _k1 := PackedFloat32Array()
var _azar := RandomNumberGenerator.new()


func _init() -> void:
	_azar.seed = 11


## Cara plana de tres o mas esquinas (convexa). hacia: por donde se ve; si no se dice, hacia fuera de `dentro`.
## papel: sitio de sus esquinas en la hoja, si no es el que dice `hoja`
func cara(esquinas: Array, tinte := Color(0, 0, 0, 0), hacia := Vector3.ZERO, papel := []) -> PliegoPapel:
	var tono := _azar.randf_range(-0.11, 0.11)
	_pon(esquinas, tinte if tinte.a > 0.0 else color, hacia, papel, parte, tono, true, true)
	if espejo:
		_pon(esquinas.map(_al_otro_lado), tinte if tinte.a > 0.0 else color, _al_otro_lado(hacia), papel.map(_al_otro_lado), otra_parte, -tono, true, true)
	return self


## Triangulo pintado sobre la cara a, b, c: cada esquina dice cuanto tiene de cada una de las tres. No lleva pliegues ni contorno
func marca(a: Vector3, b: Vector3, c: Vector3, esquinas: Array, tinte: Color, alto := 0.012, contorno := false) -> PliegoPapel:
	var n := (b - a).cross(c - a).normalized()
	if n.dot((a + b + c) / 3.0 - dentro) < 0.0:
		n = -n
	var p := esquinas.map(func(k: Vector3) -> Vector3: return a * k.x + b * k.y + c * k.z + n * alto)
	_pon(p, tinte, n, [], parte, 0.0, false, contorno)
	if espejo:
		_pon(p.map(_al_otro_lado), tinte, _al_otro_lado(n), [], otra_parte, 0.0, false, contorno)
	return self


## Silueta cualquiera, aunque no sea convexa, colocada con `donde` (la silueta va en su plano XY y se ve desde +Z)
func silueta(puntos: PackedVector2Array, donde: Transform3D, tinte: Color, contorno := true) -> PliegoPapel:
	var t := Geometry2D.triangulate_polygon(puntos)
	for i in range(0, t.size(), 3):
		var p := [t[i], t[i + 1], t[i + 2]].map(func(k: int) -> Vector3: return donde * Vector3(puntos[k].x, puntos[k].y, 0.0))
		_pon(p, tinte, donde.basis.z, [], parte, 0.0, false, contorno)
	return self


## Tabla doblada a lo largo, como una pata: dos bordes (z, y) de arriba abajo, el lomo por fuera a `lomo` metros del centro y la cara de dentro lisa
func tabla(atras: Array, delante: Array, por_dentro: float, lomo: float, tinte := Color(0, 0, 0, 0)) -> PliegoPapel:
	var a := atras.map(func(q: Vector2) -> Vector3: return Vector3(por_dentro, q.y, q.x))
	var b := delante.map(func(q: Vector2) -> Vector3: return Vector3(por_dentro, q.y, q.x))
	var m := []
	for i in a.size():
		m.append(Vector3(lomo, (a[i].y + b[i].y) * 0.5 + (0.06 if i == 0 else 0.0), (a[i].z + b[i].z) * 0.5))
	for i in a.size() - 1:
		cara([a[i], m[i], m[i + 1], a[i + 1]], tinte, Vector3(1.0, 0.0, -0.6))
		cara([m[i], b[i], b[i + 1], m[i + 1]], tinte, Vector3(1.0, 0.0, 0.6))
		cara([a[i], b[i], b[i + 1], a[i + 1]], tinte, Vector3.LEFT)
	cara([a[-1], m[-1], b[-1]], tinte, Vector3.DOWN)
	return self


static func _al_otro_lado(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, p.z)


func _pon(esquinas: Array, tinte: Color, hacia: Vector3, papel: Array, de: int, tono: float, pliegues: bool, contorno: bool) -> void:
	var n := Vector3.ZERO
	var medio := Vector3.ZERO
	for i in range(1, esquinas.size() - 1):
		n += (esquinas[i] - esquinas[0] as Vector3).cross(esquinas[i + 1] - esquinas[0])
	for p: Vector3 in esquinas:
		medio += p / esquinas.size()
	n = n.normalized()
	var mira := hacia
	if mira == Vector3.ZERO:
		mira = medio - (dentro if medio.x >= 0.0 else _al_otro_lado(dentro))
	if n.dot(mira) < 0.0:
		n = -n
		esquinas = esquinas.duplicate()
		esquinas.reverse()
		papel = papel.duplicate()
		papel.reverse()
	var m := esquinas.size()
	var fuera := []
	for i in m:
		var e1 := (esquinas[i] - esquinas[(i + m - 1) % m] as Vector3).normalized()
		var e2 := (esquinas[(i + 1) % m] - esquinas[i] as Vector3).normalized()
		var o1 := e1.cross(n)
		var o2 := e2.cross(n)
		fuera.append(((o1 + o2) / maxf(1.0 + o1.dot(o2), 0.3)).limit_length(2.4))
	for t in range(1, m - 1):
		var tri := [0, t, t + 1]
		var alto := []
		for k in 3:   # distancia de cada esquina al lado de enfrente, si ese lado es un pliegue
			var a: Vector3 = esquinas[tri[(k + 1) % 3]]
			var b: Vector3 = esquinas[tri[(k + 2) % 3]]
			var real: bool = pliegues and (k == 0 or (k == 1 and t + 1 == m - 1) or (k == 2 and t == 1))
			alto.append((esquinas[tri[k]] - a as Vector3).cross((b - a).normalized()).length() if real else -1.0)
		for k: int in [0, 2, 1]:   # Godot las quiere en el sentido de las agujas
			_punto(esquinas, papel, tri, k, alto, tinte, Vector3.ZERO, de, tono)
		if contorno:
			for k: int in [0, 2, 1]:
				_punto(esquinas, papel, tri, k, alto, Color(tinte, 0.0), fuera[tri[k]], de, tono)


func _punto(esquinas: Array, papel: Array, tri: Array, k: int, alto: Array, tinte: Color, crece: Vector3, de: int, tono: float) -> void:
	var p: Vector3 = esquinas[tri[k]]
	var q: Vector3 = papel[tri[k]] if not papel.is_empty() else (hoja.call(p) if hoja.is_valid() else p)
	var lejos := []
	for i in 3:
		lejos.append(LEJOS if alto[i] < 0.0 else (alto[i] if i == k else 0.0))
	_v.append(p)
	_c.append(tinte)
	_uv.append(Vector2(lejos[0], lejos[1]))
	_uv2.append(Vector2(lejos[2], tono))
	_k0.append_array([q.x, q.y, q.z, clampf(turno.call(p), 0.0, 1.0) if turno.is_valid() else 0.0])
	_k1.append_array([crece.x, crece.y, crece.z, float(de)])


## cabe: medio lado de la caja que la encierra; el sombreador mueve las esquinas y Godot no lo sabe
func malla(cabe := 4.0) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _k0
	a[Mesh.ARRAY_CUSTOM1] = _k1
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.custom_aabb = AABB(Vector3.ONE * -cabe, Vector3.ONE * cabe * 2.0)
	return m


# ---------------------------------------------------------------- lo que comparten las habilidades

## Material de papel. Uno por figura: cada una lleva lo doblada y lo arrugada que esta
static func pintura(ajustes := {}) -> ShaderMaterial:
	if _sombreador == null:
		_sombreador = load("res://sombreadores/pliego_papel.gdshader")
	var q := ShaderMaterial.new()
	q.shader = _sombreador
	for k: String in ajustes:
		q.set_shader_parameter(k, ajustes[k])
	return q


static func pieza(malla_: Mesh, q: ShaderMaterial) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla_
	m.material_override = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Mancha de sombra tendida en el suelo: medio ancho y medio largo, en metros
static func sombra(talla: Vector2, fuerza := 0.30) -> MeshInstance3D:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.0, 2.0)
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/pliego_sombra.gdshader")
	q.set_shader_parameter("fuerza", fuerza)
	var m := pieza(_plano, q)
	m.scale = Vector3(talla.x, 1.0, talla.y)
	m.position.y = 0.024
	return m


## Muchas copias de una figura en una llamada de dibujo
static func copias(malla_: Mesh, cuantas: int, q: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malla_
	mm.instance_count = cuantas
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return m


## El papel no se dobla seguido, sino a golpes: `n` pliegues secos con un respiro entre uno y otro
static func a_golpes(u: float, n: int) -> float:
	u = clampf(u, 0.0, 1.0) * n
	var i := minf(floorf(u), n - 1.0)
	return (i + 1.0 - pow(1.0 - clampf((u - i) / 0.72, 0.0, 1.0), 3.0)) / n


## Los que se pueden herir: de otro bando y en pie
static func rivales(quien: Luchador) -> Array[Luchador]:
	var hay: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie():
			hay.append(e)
	return hay


static func en_plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func llano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Hay una barrera de otro, o una pared, entre los dos puntos. Solo mira: no cuenta como golpe parado
static func tapado(quien: Luchador, a: Vector3, b: Vector3) -> bool:
	for n in quien.get_tree().get_nodes_in_group(Barrera.GRUPO):
		var q := n as Barrera
		if q.duenno != quien and q.bloquea() and not q.es_ataque() and not q.corta(a, b, 0.0).is_empty():
			return true
	return hasta_la_pared(quien, a, b, 0.0).distance_to(b) > 0.05


## Direccion del joystick en el mundo, o cero
static func joystick(j: Jugador) -> Vector3:
	var v := j.entrada.vector if j.entrada else Vector2.ZERO
	return Vector3(v.x, 0.0, v.y).normalized().rotated(Vector3.UP, j.camara.guinada) if v.length() > 0.0 else Vector3.ZERO


## Hacia donde sale un ataque: el elegido o el de delante; si no hay, hacia donde mira la camara
static func frente(j: Jugador, alcance: float) -> Vector3:
	var e := j.blanco(alcance)
	if e != null and en_plano(e.global_position, j.global_position) > 0.05:
		return llano(e.global_position - j.global_position).normalized()
	return Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))


## Hasta donde se llega desde `a` hacia `b` sin meterse en una pared
static func hasta_la_pared(quien: Luchador, a: Vector3, b: Vector3, hueco := 0.5) -> Vector3:
	var pide := PhysicsRayQueryParameters3D.create(a, b, 1)
	var c := quien.get_world_3d().direct_space_state.intersect_ray(pide)
	if c.is_empty() or (c["normal"] as Vector3).y > 0.6:
		return b
	return a + (b - a).normalized() * maxf(0.0, a.distance_to(c["position"]) - hueco)
