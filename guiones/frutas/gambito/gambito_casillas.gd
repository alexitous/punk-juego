class_name GambitoCasillas
extends MultiMeshInstance3D
## Casillas de tablero que se encienden en el suelo bajo cada movimiento, cada una a su hora, y luego se cierran. Un solo dibujo. Se borra sola.

enum { EBANO, MARFIL, GRANATE, HUECA }

const SALE := 0.17
const CIERRA := 0.24
const ALTURA := 0.018
const ENCIMA := 0.04           ## para lo que se dibuja por encima de unas casillas

var reloj := 0.0
var fin := 0.0                 ## segundo en que se ha cerrado la ultima
var _q := ShaderMaterial.new()
static var _cuadro: PlaneMesh


## lista: [[centro en el mundo, lado en metros, giro, tipo, segundo en que sale, segundo en que se va], ...]
## alza: metros de mas, para las que salen encima de otras
static func crea(mundo: Node3D, lista: Array, alza := 0.0) -> GambitoCasillas:
	if _cuadro == null:
		_cuadro = PlaneMesh.new()
		_cuadro.size = Vector2.ONE
	var g := GambitoCasillas.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true          # sin colores, en Compatibilidad los datos propios no llegan bien
	m.use_custom_data = true
	m.mesh = _cuadro
	m.instance_count = lista.size()
	var origen: Vector3 = lista[0][0] if lista else Vector3.ZERO
	origen.y = 0.0
	var caja := AABB(Vector3.ZERO, Vector3.ZERO)
	for i in lista.size():
		var c: Array = lista[i]
		var p := Vector3(c[0].x, ALTURA + alza + 0.0006 * (i % 5), c[0].z) - origen
		m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, c[2]).scaled_local(Vector3(c[1], 1.0, c[1])), p))
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(c[4], c[5], c[3], 0.0))
		g.fin = maxf(g.fin, c[5] + CIERRA)
		caja = caja.expand(p)
	m.custom_aabb = caja.grow(3.0)
	g.multimesh = m
	g._q.shader = load("res://sombreadores/gambito_casillas.gdshader")
	g._q.set_shader_parameter("sale", SALE)
	g._q.set_shader_parameter("hunde", CIERRA)
	g.material_override = g._q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.position = mundo.to_local(origen)
	mundo.add_child(g)
	return g


## Nueve casillas que saltan desde el centro: hasta donde ha llegado un golpe de ese radio
static func onda(mundo: Node3D, centro: Vector3, radio: float, giro: float) -> GambitoCasillas:
	var lista := []
	var lado := radio * 0.66
	for x in range(-1, 2):
		for z in range(-1, 2):
			var lejos := Vector2(x, z).length()
			lista.append([centro + Vector3(x, 0.0, z).rotated(Vector3.UP, giro) * lado, lado, giro, GRANATE if lejos == 0.0 else absi(x + z) % 2, 0.05 * lejos, 0.55 + 0.10 * lejos])
	return crea(mundo, lista, 0.008)


## Casillas huecas que se recolocan mientras se apunta. caben: las que puede llegar a haber
static func guia(mundo: Node3D, caben: int) -> GambitoCasillas:
	var lista := []
	for i in caben:
		lista.append([Vector3.ZERO, 1.0, 0.0, HUECA, -9.0, 999.0])
	var g := crea(mundo, lista)
	g.multimesh.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	g.multimesh.visible_instance_count = 0
	return g


func recoloca(lista: Array) -> void:
	var n := mini(lista.size(), multimesh.instance_count)
	multimesh.visible_instance_count = n
	for i in n:
		var c: Array = lista[i]
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, c[2]).scaled_local(Vector3(c[1], 1.0, c[1])), Vector3(c[0].x, ALTURA + 0.0006 * (i % 5), c[0].z) - position))


## Cambia el tipo y las horas de una casilla ya puesta
func cambia(i: int, tipo: int, sale := -1.0, se_va := -1.0) -> void:
	var c := multimesh.get_instance_custom_data(i)
	multimesh.set_instance_custom_data(i, Color(c.r if sale < 0.0 else sale, c.g if se_va < 0.0 else se_va, float(tipo), 0.0))


## Las que aun no han salido ya no salen y las demas se cierran enseguida, desde la mas vieja
func recoge(tarda := 0.15) -> void:
	fin = reloj + CIERRA + tarda
	for i in multimesh.instance_count:
		var c := multimesh.get_instance_custom_data(i)
		var cuando := reloj + tarda * i / multimesh.instance_count
		multimesh.set_instance_custom_data(i, Color(c.r if c.r <= reloj else 999.0, minf(c.g, cuando), c.b, 0.0))


func _process(dt: float) -> void:
	reloj += dt
	_q.set_shader_parameter("reloj", reloj)
	if reloj > fin:
		queue_free()
