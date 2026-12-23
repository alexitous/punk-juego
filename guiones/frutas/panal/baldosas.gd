class_name Baldosas
extends MultiMeshInstance3D
## Baldosas hexagonales de vidrio, todas en una sola llamada de dibujo. Cada una nace con un rebote, aguanta un poco y se rompe.

const CUANTAS := 20            ## las que caben a la vez
const RADIO := 0.50            ## metros del centro a una punta
const GRUESO := 0.13           ## alto de la baldosa, en radios
const NUCLEO := 0.46           ## hexagono interior, en radios
const DURA := 1.0              ## segundos entera desde la ultima pisada
const MUERE := 0.45            ## segundos que tarda en deshacerse
const NACIDA := 0.03           ## edad con la que aparece: ya se ve bajo el pie en el primer cuadro
const MISMO_NIVEL := 0.12      ## diferencia de altura con la que un pie se da por apoyado en ella


class Baldosa:
	var punto := Vector3.ZERO  ## centro de la cara de arriba
	var base := Basis.IDENTITY
	var radio := 0.5
	var edad := 0.0
	var pisada := 0.0          ## segundos desde la ultima pisada
	var rota := 0.0            ## 0 entera, 1 deshecha
	var espera := 0.0          ## segundos que faltan para que empiece a romperse, si es que va a romperse
	var fija := false          ## no se rompe sola
	var estalla := false       ## al romperse salta hacia fuera en vez de caerse a trozos

	func entera() -> bool:
		return rota <= 0.0

	## Ese punto cae sobre ella, a `margen` metros o mas de su borde
	func cubre(p: Vector3, margen: float) -> bool:
		return entera() and absf(punto.y - p.y) < MISMO_NIVEL and Baldosas.hexa(base.inverse() * (p - punto)) < radio - margen * 1.155


static var _malla: ArrayMesh

var vivas: Array[Baldosa] = []
var aviso := 0.0               ## 0..1: tinte naranja de todas


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _malla == null:
		_malla = _crea()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _malla
	multimesh.instance_count = CUANTAS
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/baldosa.gdshader")
	m.render_priority = 1
	material_override = m


func pon(punto: Vector3, base: Basis, radio := RADIO) -> Baldosa:
	if vivas.size() >= CUANTAS:
		vivas.pop_front()
	var b := Baldosa.new()
	b.punto = punto
	b.base = base
	b.radio = radio
	b.edad = NACIDA
	b.espera = DURA
	vivas.append(b)
	return b


## La baldosa entera que hay bajo ese punto, a `margen` metros o mas de su borde, o null
func bajo(p: Vector3, margen := 0.0) -> Baldosa:
	for i in range(vivas.size() - 1, -1, -1):
		if vivas[i].cubre(p, margen):
			return vivas[i]
	return null


## Distancia medida en hexagonos con una punta hacia +Z: vale R en todo el borde de uno de radio R
static func hexa(p: Vector3) -> float:
	return maxf(absf(p.x), absf(p.x) * 0.5 + absf(p.z) * 0.866) / 0.866


## Vuelve a contar desde ahora: alguien la ha pisado
func pisa(b: Baldosa) -> void:
	b.pisada = 0.0
	b.espera = DURA


## Se rompen todas seguidas, de la mas vieja a la mas nueva
func rompe_todas(entre := 0.04) -> void:
	for i in vivas.size():
		vivas[i].fija = false
		vivas[i].espera = minf(vivas[i].espera, entre * i)


func avanza(dt: float) -> void:
	for b in vivas:
		b.edad += dt
		b.pisada += dt
		if b.fija:
			continue
		if b.espera > 0.0:
			b.espera -= dt
		else:
			b.rota += dt / MUERE
	vivas = vivas.filter(func(b: Baldosa) -> bool: return b.rota < 1.0)
	_vuelca()


func _vuelca() -> void:
	# de la mas lejana a la mas cercana, para que el vidrio se mezcle en orden
	var orden := vivas
	var cam := get_viewport().get_camera_3d()
	if cam:
		var ojo := cam.global_position
		orden = vivas.duplicate()
		orden.sort_custom(func(a: Baldosa, b: Baldosa) -> bool: return a.punto.distance_squared_to(ojo) > b.punto.distance_squared_to(ojo))
	multimesh.visible_instance_count = orden.size()
	for i in orden.size():
		var b := orden[i]
		multimesh.set_instance_transform(i, Transform3D(b.base.scaled(Vector3.ONE * b.radio), b.punto))
		multimesh.set_instance_custom_data(i, Color(b.edad, b.rota + float(b.estalla), aviso, b.pisada))


## Siete trozos: el nucleo y seis lados, con la cara de arriba en y = 0. UV: 1 en los costados, y altura. CUSTOM0: centro del trozo y numero al azar
static func _crea() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var fuera := puntas(1.0)
	var dentro := puntas(NUCLEO)
	losa(st, dentro, -GRUESO, 0.0, [], Color(0.0, 0.0, 0.0, 0.5))
	for i in 6:
		var k := (i + 1) % 6
		var c := (dentro[i] + dentro[k] + fuera[i] + fuera[k]) * 0.25
		losa(st, [dentro[i], fuera[i], fuera[k], dentro[k]], -GRUESO, 0.0, [1], Color(c.x, -GRUESO * 0.5, c.z, azar.randf()))
	return st.commit()


static func puntas(r: float) -> Array[Vector3]:
	var p: Array[Vector3] = []
	for i in 6:
		p.append(Vector3(sin(TAU * i / 6.0), 0.0, cos(TAU * i / 6.0)) * r)
	return p


## Prisma de contorno convexo entre las alturas y0 e y1: tapa, fondo y los costados de los lados que se pidan
static func losa(st: SurfaceTool, contorno: Array[Vector3], y0: float, y1: float, costados: Array, dato: Color) -> void:
	var n := contorno.size()
	for i in range(1, n - 1):
		_triangulo(st, [contorno[0], contorno[i + 1], contorno[i]], [y1, y1, y1], 0.0, Vector3.UP, dato)
		_triangulo(st, [contorno[0], contorno[i], contorno[i + 1]], [y0, y0, y0], 0.0, Vector3.DOWN, dato)
	for i: int in costados:
		var a := contorno[i]
		var b := contorno[(i + 1) % n]
		var fuera := (b - a).cross(Vector3.UP).normalized() * -1.0
		_triangulo(st, [a, b, b], [y1, y1, y0], 1.0, fuera, dato)
		_triangulo(st, [a, b, a], [y1, y0, y0], 1.0, fuera, dato)


static func _triangulo(st: SurfaceTool, p: Array, y: Array, lado: float, normal: Vector3, dato: Color) -> void:
	var arriba: float = maxf(y[0], maxf(y[1], y[2]))
	for i in 3:
		st.set_normal(normal)
		st.set_uv(Vector2(lado, 1.0 if is_equal_approx(y[i], arriba) else 0.0))
		st.set_custom(0, dato)
		st.add_vertex(Vector3(p[i].x, y[i], p[i].z))
