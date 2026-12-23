class_name HilvanHilo
extends MeshInstance3D
## El hilo rojo, la firma de la fruta: una cinta gruesa con borde de tinta que pasa por catorce puntos del mundo. Una llamada de dibujo.
## tiende(a, b, comba, onda): entre dos sitios. pon(puntos): por donde se le diga. tension: 0 flojo, 1 tirante.

const NUDOS := 14
const TRAMOS := 72
const GRUESO := 0.045
const SUELO := 0.05

static var _cinta: ArrayMesh
static var _larga: ArrayMesh

var pintura := ShaderMaterial.new()
var puntos := PackedVector3Array()
var _ondea := 0.0
var tension := 0.0:
	set(v):
		tension = v
		pintura.set_shader_parameter("tension", clampf(v, 0.0, 1.0))
var gasta := 0.0:
	set(v):
		gasta = v
		pintura.set_shader_parameter("gasta", clampf(v, 0.0, 1.0))


static func nuevo(padre: Node, ancho := GRUESO) -> HilvanHilo:
	var h := HilvanHilo.new()
	h.pintura.set_shader_parameter("ancho", ancho)
	padre.add_child(h)
	return h


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)   # lo coloca el sombreador
	if _cinta == null:
		_cinta = _hazla(TRAMOS)
		_larga = _hazla(TRAMOS * 3)
	mesh = _cinta
	pintura.shader = load("res://sombreadores/hilvan_hilo.gdshader")
	material_override = pintura
	visible = false


static func _hazla(tramos: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedInt32Array()
	for i in tramos + 1:
		for s: float in [-1.0, 1.0]:
			v.append(Vector3(s, 0.0, float(i) / tramos))
			uv.append(Vector2(s, float(i) / tramos))
		if i < tramos:
			var k := i * 2
			c.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func pon(p: PackedVector3Array) -> void:
	puntos = p
	var largo := 0.0
	for i in p.size() - 1:
		largo += p[i].distance_to(p[i + 1])
	pintura.set_shader_parameter("puntos", p)
	pintura.set_shader_parameter("largo", largo)
	visible = true


## Que parte se ve, de 0 a 1
func tramo(desde: float, hasta: float) -> void:
	pintura.set_shader_parameter("desde", desde)
	pintura.set_shader_parameter("hasta", hasta)


## Entre dos puntos. comba: metros que cuelga en medio (se posa en el suelo si llega); onda: metros que serpentea; fase: la que la mueve
func tiende(a: Vector3, b: Vector3, comba := 0.0, onda := 0.0, fase := 0.0, piso := 0.0) -> void:
	var p := PackedVector3Array()
	var eje := b - a
	var lado := eje.cross(Vector3.UP)
	lado = lado.normalized() if lado.length() > 0.01 else Vector3.RIGHT
	for i in NUDOS:
		var u := float(i) / (NUDOS - 1)
		var m := sin(PI * u)
		var q := a.lerp(b, u) + lado * sin(u * 9.0 + fase) * onda * m
		q.y += cos(u * 7.0 + fase * 0.8) * onda * 0.6 * m - comba * 4.0 * u * (1.0 - u)
		if i > 0 and i < NUDOS - 1:
			q.y = maxf(q.y, minf(piso + SUELO, maxf(a.y, b.y)))
		p.append(q)
	pon(p)


## Vueltas alrededor de un eje vertical: el hilo con que se ata una cintura. sube: metros de la primera a la ultima
func enrolla(centro: Vector3, radio: float, vueltas: float, sube: float, giro := 0.0, eje := Vector3.UP) -> void:
	var p := PackedVector3Array()
	var x := eje.cross(Vector3.FORWARD if absf(eje.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(eje)
	for i in NUDOS:
		var u := float(i) / (NUDOS - 1)
		var a := giro + TAU * vueltas * u
		p.append(centro + (x * cos(a) + z * sin(a)) * radio + eje * sube * (u - 0.5))
	pon(p)


## Un redondel de puntadas que entran y salen del suelo. dadas: parte que ya se ve; tirante: junto a ese punto se abomban con el tiron
func rodea(centro: Vector3, radio: float, dadas := 1.0, tirante := Vector3.ZERO) -> void:
	mesh = _larga
	pintura.set_shader_parameter("corro", Vector4(centro.x, centro.y, centro.z, radio))
	pintura.set_shader_parameter("puntadas", roundf(TAU * radio / 0.60))
	pintura.set_shader_parameter("largo", TAU * radio)
	pintura.set_shader_parameter("dadas", dadas)
	pintura.set_shader_parameter("tirante", tirante)
	visible = true


## Una linea recta de puntadas en el suelo, que crece desde el centro: por ahi va a cortar la tijera
func hilvana(centro: Vector3, eje: Vector3, medio: float, dadas := 1.0) -> void:
	mesh = _larga
	pintura.set_shader_parameter("corro", Vector4(centro.x, centro.y, centro.z, -medio))
	pintura.set_shader_parameter("puntadas", roundf(medio * 2.0 / 0.46))
	pintura.set_shader_parameter("largo", medio * 2.0)
	pintura.set_shader_parameter("dadas", dadas)
	pintura.set_shader_parameter("tirante", eje)
	visible = true


## Un cabo suelto que va detras de `cabeza`: cada punto sigue al anterior y cae. Se llama en cada fotograma
func arrastra(cabeza: Vector3, largo: float, dt: float, piso := 0.0) -> void:
	var paso := largo / (NUDOS - 1)
	var p := puntos
	if p.size() != NUDOS:
		p = PackedVector3Array()
		for i in NUDOS:
			p.append(cabeza + Vector3.DOWN * paso * i)
	p[0] = cabeza
	_ondea += dt * 3.0
	for i in range(1, NUDOS):
		# cae ondeando: colgado a plomo parecia un palo
		var g := _ondea - i * 0.55
		var q := p[i] + (Vector3.DOWN * 3.2 + Vector3(cos(g), 0.0, sin(g)) * 1.9) * dt
		var d := q - p[i - 1]
		p[i] = p[i - 1] + (d.normalized() if d.length() > 0.001 else Vector3.DOWN) * paso
		p[i].y = maxf(p[i].y, piso + SUELO)
	pon(p)


## Copia quieta para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	var h := nuevo(padre)
	var o := padre.global_position
	h.tiende(o, o + Vector3(0.001, 0.001, 0.0), 0.0, 0.0, 0.0, -INF)
