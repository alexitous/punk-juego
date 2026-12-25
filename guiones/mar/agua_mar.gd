class_name AguaMar
extends MeshInstance3D
## El agua que rodea al barco: un corro de anillos que va con el y llega al horizonte. Todo lo demas es sombreadores/mar_agua.gdshader, que tambien pinta la orilla
## de las islas y la estela con materiales hermanos (de()). Lleva el reloj del mar: el agua y el barco suben y bajan con el mismo.

const LADOS := 72
const LEJOS := 6800.0          ## hasta donde llega
const CIELOS := [      ## arriba, medio, el aire del horizonte, nube y su sombra, en cada mar
	[0x3d9eee, 0x7fcdf8, 0xbde6f7, 0xffffff, 0xcce6fa],
	[0x5f9fc4, 0xa8cfd0, 0xf2dcbe, 0xfff4e2, 0xecc9a8],
	[0x4a3a78, 0x93608f, 0xdb8f8c, 0xb693b4, 0x6d517f],
]
const NUBLADO := [0x7d93ab, 0x9db0c1, 0xb7c6d0, 0xd3dbe3, 0x8fa1b4]      ## a donde tiran esos cinco con un chubasco
const OLAS := [Vector3(0.18, 0.12, 0.06), Vector3(0.28, 0.18, 0.08), Vector3(0.36, 0.22, 0.10)]
const SOL := Vector3(-0.326, 0.848, 0.418)      ## hacia el, como la luz de la escena

var zona := 0.0                ## 0.4: cuatro decimas partes del camino entre el mar 0 y el 1
var t := 0.0
var _hermanos: Array[ShaderMaterial] = []


func _init(cual := 0) -> void:
	zona = cual
	mesh = _corro()
	material_override = de(cual)
	_hermanos.append(material_override)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-LEJOS, -3.0, -LEJOS), Vector3(LEJOS * 2.0, 6.0, LEJOS * 2.0))


## Otro material con el mismo mar: para la orilla o la estela. Se mueve a la vez
func hermano() -> ShaderMaterial:
	var h := de(int(zona))
	_hermanos.append(h)
	return h


## Uno de ellos ya no hace falta
func olvida(h: ShaderMaterial) -> void:
	_hermanos.erase(h)


## Les dice algo a todos
func pon(que: String, cuanto: Variant) -> void:
	for h in _hermanos:
		h.set_shader_parameter(que, cuanto)


static func aire(cual: int) -> Color:
	return TallerMar.color(CIELOS[cual][2])


static func vector(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## El Mar de Nacar y el de Cobre se ven el uno desde el otro: su agua lleva los colores de los dos, primero los de Nacar, y cambia en la raya (AguaMar.pon("raya", ...))
static func de(cual: int) -> ShaderMaterial:
	var r := ShaderMaterial.new()
	r.shader = load("res://sombreadores/mar_agua.gdshader")
	r.set_shader_parameter("ondas", load("res://mar/ondas.png"))
	for par: Array in ([[0, ""], [1, "_b"]] if cual < 2 else [[cual, ""]]):
		var suyo: Dictionary = CartaDatos.ZONAS[par[0]]
		var a: Array = suyo["agua"]
		for q: Array in [["hondo", a[5]], ["medio", a[4]], ["bajo", a[2]], ["clara", suyo["clara"]], ["veta", suyo["veta"]]]:
			r.set_shader_parameter(q[0] + par[1], vector(TallerMar.color(q[1])))
		r.set_shader_parameter("fuerza" + par[1], suyo["fuerza"])
	var z: Dictionary = CartaDatos.ZONAS[cual]
	r.set_shader_parameter("brillo", vector(TallerMar.color(z["brillo"])))
	r.set_shader_parameter("aire", vector(aire(cual)))
	r.set_shader_parameter("corriente", float(z["corriente"]))
	r.set_shader_parameter("olas", OLAS[cual])
	return r


## Lo que sube el agua en ese punto. La misma cuenta que ola() en el sombreador; las tres olas y sus dibujos se repiten cada 480 m, y por eso se puede cambiar el origen a saltos de eso
static func altura(p: Vector2, reloj: float, cual: float) -> float:
	var o: Vector3 = OLAS[int(cual)]
	if cual != floorf(cual):      # cruzando de uno a otro
		o = o.lerp(OLAS[int(cual) + 1], cual - floorf(cual))
	return o.x * sin(p.x * 0.03927 - p.y * 0.10472 + reloj * 0.95) + o.y * sin(-p.x * 0.15708 + p.y * 0.24871 + reloj * 1.45) + o.z * sin(p.x * 0.40579 + p.y * 0.26180 + reloj * 2.10)


func sigue(donde: Vector3, barco: Vector2, reloj: float) -> void:
	t = reloj
	position = Vector3(donde.x, 0.0, donde.z)
	for h in _hermanos:
		h.set_shader_parameter("t", reloj)
	_hermanos[0].set_shader_parameter("barco", barco)


## Anillos cada vez mas anchos: finos donde se ven las olas y enormes hacia el horizonte
static func _corro() -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var c := PackedColorArray([Color.BLACK])
	var q := PackedInt32Array()
	var r := 2.0
	var n := 0
	while r < LEJOS * 1.001:
		n += 1
		for k in LADOS:
			v.append(Vector3(cos(TAU * k / LADOS), 0.0, sin(TAU * k / LADOS)) * r)
			c.append(Color.BLACK)
		for k in LADOS:
			var a := 1 + (n - 1) * LADOS + k
			var b := 1 + (n - 1) * LADOS + (k + 1) % LADOS
			if n == 1:
				q.append_array([0, a, b])
			else:
				q.append_array([a - LADOS, a, b, a - LADOS, b, b - LADOS])
		if r >= LEJOS:
			break
		r = minf(LEJOS, r + maxf(2.2, r * (0.075 if r < 160.0 else 0.30)))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = q
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## La cupula del cielo de ese mar
static func cielo(cual: int) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = LEJOS * 1.02
	e.height = LEJOS * 2.04
	e.radial_segments = 24
	e.rings = 12
	var r := ShaderMaterial.new()
	r.shader = load("res://sombreadores/mar_cielo.gdshader")
	r.set_shader_parameter("fondo", load("res://escenario/fondo.png"))
	for i in 5:
		var c := TallerMar.color(CIELOS[cual][i])
		r.set_shader_parameter(["arriba", "medio", "aire", "nube", "nube_sombra"][i], Vector3(c.r, c.g, c.b))
	var b := TallerMar.color(CartaDatos.ZONAS[cual]["brillo"])
	r.set_shader_parameter("brillo", Vector3(b.r, b.g, b.b))
	var m := MeshInstance3D.new()
	m.mesh = e
	m.material_override = r
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return m
