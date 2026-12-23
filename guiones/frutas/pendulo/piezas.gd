class_name PenduloPiezas
extends RefCounted
## Lo comun de la fruta Pendulo: colores, manecilla, esfera de reloj y a quien toca un golpe.

const LATON := Color(0.70, 0.53, 0.22)
const NOCHE := Color(0.12, 0.18, 0.34)
const MARFIL := Color(0.93, 0.88, 0.74)
const CELESTE := Color(0.62, 0.80, 0.96)
const AZUL := Color(0.25, 0.42, 0.66)      ## celeste oscuro: el que se lee sobre el suelo claro
const TINTA := Color(0.05, 0.04, 0.047)

const COLA := 0.16         ## la manecilla mide 0,7 m: del eje a la cola y del eje a la punta
const PUNTA := 0.54

static var _manecilla: ArrayMesh
static var _pintura: ShaderMaterial
static var _plano: PlaneMesh


## Manecilla de reloj: eje en el origen y punta hacia +Y; cana y anilla de laton y hoja de marfil
static func manecilla() -> ArrayMesh:
	if _manecilla == null:
		var anilla := TorusMesh.new()
		anilla.inner_radius = 0.052
		anilla.outer_radius = 0.098
		anilla.rings = 12
		anilla.ring_segments = 5
		_manecilla = funde(Forjado.new() \
			.placa("laton", PackedVector2Array([Vector2(-0.028, -0.10), Vector2(0.028, -0.10), Vector2(0.020, 0.20), Vector2(-0.020, 0.20)]), 0.044, Transform3D(), 0.006) \
			.placa("laton", _disco(0.066, 9), 0.040, Forjado.en(Vector3(0.0, -0.110, 0.0))) \
			.placa("noche", _disco(0.046, 8), 0.064) \
			.suma("laton", anilla, Forjado.en(Vector3(0.0, 0.280, 0.0), Vector3(90.0, 0.0, 0.0))) \
			.placa("marfil", PackedVector2Array([Vector2(-0.022, 0.352), Vector2(0.022, 0.352), Vector2(0.088, 0.405), Vector2(0.0, PUNTA), Vector2(-0.088, 0.405)]), 0.044, Transform3D(), 0.012) \
			.malla(), {"laton": LATON, "noche": NOCHE, "marfil": MARFIL})
	return _manecilla


static func _disco(r: float, lados: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in lados:
		p.append(Vector2.from_angle(TAU * i / lados + PI / 2.0) * r)
	return p


## Une las superficies de una pieza de Forjado en una sola, con el color de cada metal en los vertices: una llamada de dibujo
static func funde(malla: ArrayMesh, colores: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var k := PackedFloat32Array()
	var c := PackedColorArray()
	for i in malla.get_surface_count():
		var a := malla.surface_get_arrays(i)
		v.append_array(a[Mesh.ARRAY_VERTEX])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		k.append_array(a[Mesh.ARRAY_CUSTOM0])
		var tono := (colores[malla.surface_get_material(i).resource_name] as Color).srgb_to_linear()
		for j in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			c.append(tono)
	var todo := []
	todo.resize(Mesh.ARRAY_MAX)
	todo[Mesh.ARRAY_VERTEX] = v
	todo[Mesh.ARRAY_NORMAL] = n
	todo[Mesh.ARRAY_COLOR] = c
	todo[Mesh.ARRAY_CUSTOM0] = k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, todo, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## Material de las piezas unidas con `funde`. Es el mismo para todas: el frio y el destello van en cada copia del MultiMesh
static func pintura() -> ShaderMaterial:
	if _pintura == null:
		_pintura = _hazla(0.0024)
	return _pintura


static func _hazla(grosor: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/pendulo_pieza.gdshader")
	var borde := ShaderMaterial.new()
	borde.shader = load("res://sombreadores/forja_tinta.gdshader")
	borde.set_shader_parameter("grosor", grosor)
	m.next_pass = borde
	return m


## Varias copias de una pieza en una sola llamada (dos, con el contorno)
static func copias(malla: Mesh, cuantas: int, material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true   # sin el, en Compatibilidad el color de los vertices sale negro
	mm.mesh = malla
	mm.instance_count = cuantas
	for i in cuantas:
		mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	return n


## Esfera de reloj tumbada en el suelo; las doce quedan hacia -Z. Los ajustes son parametros de su sombreador
static func esfera(radio: float, ajustes := {}) -> MeshInstance3D:
	if _plano == null:
		_plano = PlaneMesh.new()
		_plano.size = Vector2(2.2, 2.2)
	var m := MeshInstance3D.new()
	m.mesh = _plano
	m.scale = Vector3(radio, 1.0, radio)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/pendulo_esfera.gdshader")
	for k: String in ajustes:
		q.set_shader_parameter(k, ajustes[k])
	m.material_override = q
	return m


## Vuelve al jugador hacia ese angulo aunque ande hacia otro lado. Si cambia de fruta antes de soltarlo, se suelta solo
static func mira(j: Jugador, angulo: float) -> float:
	j.apunta = angulo
	if not j.has_meta(&"pendulo_mira"):
		j.set_meta(&"pendulo_mira", true)
		j.fruta_cambiada.connect(func() -> void: j.apunta = NAN)
	return angulo


## Deja de mirar hacia `angulo`, salvo que otra habilidad ya lo tenga vuelto hacia otro sitio
static func deja_de_mirar(j: Jugador, angulo: float) -> void:
	if is_equal_approx(j.apunta, angulo):
		j.apunta = NAN


## Los rivales en pie de `quien` a menos de `radio` metros de `centro`, medidos en el suelo
static func rivales(quien: Luchador, centro: Vector3, radio: float) -> Array[Luchador]:
	var l: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and not e.intocable and Vector2(e.global_position.x - centro.x, e.global_position.z - centro.z).length() < radio:
			l.append(e)
	return l
