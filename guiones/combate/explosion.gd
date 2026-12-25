class_name Explosion
extends Node3D
## Explosion de dibujo: hace dano una vez a los que alcanza y se borra sola. Bola de fuego que se rompe en humo, onda en el suelo y trozos.
## Aqui estan tambien las piezas que comparten los canones: el humo (Nube), la estrella del fogonazo y el contorno de tinta metido en la malla.

const DESTELLA := 0.10       ## segundos de la estrella del principio
const HUELLA := 1.7          ## segundos que tarda en borrarse la mancha del suelo
const LADO := 3.0            ## lado del dibujo del suelo, en radios

static var _mallas := {}

var de: Luchador             ## quien la provoca: ni a el ni a los suyos les hace dano
var radio := 3.0
var dano := Vector2(36.0, 14.0)     ## en el centro y en el borde
var empuje := Vector2(9.0, 4.0)
var tras := Vector3.ZERO            ## hacia donde se empuja a quien pille justo en el centro
var alcanzados: Array[Luchador] = []

var _edad := 0.0
var _estrella: MeshInstance3D
var _suelo: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_estrella = fogonazo()
	_estrella.position.y = 0.1
	_estrella.rotation.y = randf() * TAU
	add_child(_estrella)
	if position.y < radio * 0.4:
		var plano := PlaneMesh.new()
		plano.size = Vector2.ONE * radio * LADO
		var m := MeshInstance3D.new()
		m.mesh = plano
		m.position.y = 0.014 - position.y
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_suelo = ShaderMaterial.new()
		_suelo.shader = load("res://sombreadores/explosion.gdshader")
		_suelo.set_shader_parameter("radio", radio)
		_suelo.set_shader_parameter("lado", radio * LADO)
		_suelo.set_shader_parameter("dura", HUELLA)
		_suelo.set_shader_parameter("azar", randf() * TAU)
		m.material_override = _suelo
		add_child(m)
	_process(0.0)


## Hace el dano y suelta los efectos. Llamar una vez, ya colocada
func estalla() -> void:
	Sonido.explota(global_position, radio)
	_dana()
	if Destrozos.actual:
		Destrozos.actual.estalla(global_position, radio, de)
	_fuego()
	var cam := get_viewport().get_camera_3d()
	if cam and cam.get_parent() is CamaraTercera:
		var lejos := cam.global_position.distance_to(global_position)
		(cam.get_parent() as CamaraTercera).sacude(0.13 * clampf(1.15 - lejos / 24.0, 0.12, 1.0), 0.45)


func _dana() -> void:
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e == de or (de != null and e.bando == de.bando) or not e.en_pie():
			continue
		var p := global_position
		var cerca := Vector3(e.global_position.x, clampf(p.y, e.global_position.y, e.global_position.y + e.alto), e.global_position.z)
		var d := cerca.distance_to(p)
		# una barrera entre la explosion y el lo protege
		if d > radio or Barrera.detiene(get_tree(), p + Vector3.UP * 0.3, e.pecho(), 0.0, de) != null:
			continue
		var fuera := cerca - p
		fuera.y = 0.0
		alcanzados.append(e)
		e.recibe(lerpf(dano.x, dano.y, d / radio), fuera if fuera.length() > 0.05 else tras, lerpf(empuje.x, empuje.y, d / radio))


func _fuego() -> void:
	var p := global_position
	var k := radio / 3.0
	var n := Nube.crea(get_parent(), p, 25, 5.5, 0.9, true)
	n.bocanada(p + Vector3.UP * 0.75 * k, Vector3.UP * 1.5 * k, 1.12 * k, 0.95, 0.55)
	for i in 7:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / 7.0
		var d := Vector3(cos(a), 0.0, sin(a))
		n.bocanada(p + (d * 0.45 + Vector3.UP * 0.42) * k, (d * randf_range(6.2, 7.8) + Vector3.UP * randf_range(0.2, 1.4)) * k, randf_range(0.60, 0.82) * k, randf_range(0.75, 1.05), randf_range(0.40, 0.55))
	for i in 5:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 5.0
		var d := Vector3(cos(a), 0.0, sin(a))
		n.bocanada(p + (d * 0.35 + Vector3.UP * 1.0) * k, (d * randf_range(2.6, 4.2) + Vector3.UP * randf_range(4.5, 7.5)) * k, randf_range(0.55, 0.80) * k, randf_range(0.85, 1.2), randf_range(0.38, 0.52))
	for i in 8:   # salpicaduras que se adelantan
		var a := randf() * TAU
		var d := Vector3(cos(a), randf_range(0.25, 1.5), sin(a)).normalized()
		n.bocanada(p + (d * 0.6 + Vector3.UP * 0.3) * k, d * randf_range(11.0, 15.5) * k, randf_range(0.18, 0.32) * k, randf_range(0.45, 0.75), randf_range(0.45, 0.7))
	for i in 4:   # lo ultimo que queda es una columna de humo
		n.bocanada(p + Vector3(randf_range(-0.5, 0.5), 0.9 + 0.35 * i, randf_range(-0.5, 0.5)) * k, Vector3.UP * randf_range(2.0, 4.0) * k, randf_range(0.45, 0.65) * k, randf_range(1.0, 1.35), 0.0, 0.16 + 0.05 * i)
	n.acaba()
	var r := Remaches.crea(get_parent(), p, 0, 26)
	for i in 14:
		var a := TAU * (i + randf()) / 14.0
		r.trozo(p + Vector3.UP * 0.35, Vector3(cos(a) * randf_range(3.5, 8.0), randf_range(3.5, 8.5), sin(a) * randf_range(3.5, 8.0)) * k, randf_range(0.055, 0.13), randf_range(0.8, 1.15))
	for i in 12:
		var a := randf() * TAU
		r.chispa(p + Vector3.UP * 0.4, Vector3(cos(a) * randf_range(7.0, 12.0), randf_range(2.0, 9.0), sin(a) * randf_range(7.0, 12.0)) * k, randf_range(0.16, 0.26), randf_range(0.28, 0.45))
	r.acaba()


func _process(dt: float) -> void:
	_edad += dt
	_estrella.visible = _edad < DESTELLA
	_estrella.scale = Vector3.ONE * radio * lerpf(0.62, 1.0, clampf(_edad / DESTELLA * 1.6, 0.0, 1.0))
	if _suelo:
		_suelo.set_shader_parameter("edad", _edad)
	if _edad > HUELLA:
		queue_free()


## Copia de una malla con otra del reves encima (UV.y = 1), que el sombreador hincha y pinta de tinta
static func con_tinta(m: PrimitiveMesh) -> ArrayMesh:
	var a := m.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var cuantos := v.size()
	var caras := c.size()
	v.append_array(v.duplicate())
	n.append_array(n.duplicate())
	for i in cuantos:
		u[i] = Vector2(u[i].x, 0.0)
	for i in cuantos:
		u.append(Vector2(u[i].x, 1.0))
	for i in range(0, caras, 3):
		c.append_array([c[i] + cuantos, c[i + 2] + cuantos, c[i + 1] + cuantos])
	return _malla(v, n, u, c)


static func _malla(v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, c: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Bola de radio 1 con su contorno
static func bola(lados: int, anillos: int) -> ArrayMesh:
	var k := "bola%d" % lados
	if not _mallas.has(k):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = lados
		s.rings = anillos
		_mallas[k] = con_tinta(s)
	return _mallas[k]


## Estrella de puas abierta hacia +Y, con su contorno. Mide 1 de largo; la pintan los fogonazos y el principio de la explosion
static func fogonazo() -> MeshInstance3D:
	if not _mallas.has("estrella"):
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		var c := PackedInt32Array()
		# cada corona: grados desde el eje, cuantas puas y lo que miden las largas y las cortas
		for corona: Array in [[0.0, 1, 1.0, 1.0], [40.0, 6, 0.86, 0.56], [84.0, 8, 0.66, 0.40]]:
			for i: int in corona[1]:
				var b := deg_to_rad(corona[0])
				var a := TAU * (i + 0.5 * float(corona[0] > 50.0)) / float(corona[1])
				_pua(v, n, u, c, Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b)), corona[2 + i % 2], 0.15)
		_mallas["estrella"] = _malla(v, n, u, c)
		var p := ShaderMaterial.new()
		p.shader = load("res://sombreadores/fogonazo.gdshader")
		_mallas["pintura"] = p
	var m := MeshInstance3D.new()
	m.mesh = _mallas["estrella"]
	m.material_override = _mallas["pintura"]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.tree_exiting.connect(desviste.bind(m))
	return m


## Las mallas se guardan para siempre, pero los metales que viste una pieza mueren con ella: si no los suelta al irse, el motor protesta
static func desviste(m: MeshInstance3D) -> void:
	for i in m.get_surface_override_material_count():
		m.set_surface_override_material(i, null)


static func _pua(v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, c: PackedInt32Array, d: Vector3, largo: float, grueso: float) -> void:
	const LADOS := 5
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(d)
	for tinta in 2:
		var i0 := v.size()
		v.append_array([d * largo, -d * 0.10])
		n.append_array([d, -d])
		u.append_array([Vector2(1.0, tinta), Vector2(0.0, tinta)])
		for i in LADOS:
			var r := x * cos(TAU * i / LADOS) + y * sin(TAU * i / LADOS)
			v.append(d * largo * 0.22 + r * grueso)
			n.append(r)
			u.append(Vector2(0.16, tinta))
		for i in LADOS:
			var p := i0 + 2 + i
			var q := i0 + 2 + (i + 1) % LADOS
			# Godot dibuja por delante las caras en el sentido de las agujas
			c.append_array([i0, p, q, i0 + 1, q, p] if tinta == 0 else [i0, q, p, i0 + 1, p, q])


## Bocanadas de humo, o bolas de fuego, en una sola llamada de dibujo. Se sueltan con bocanada() y el sombreador las mueve, las enfria y las rompe
class Nube extends MultiMeshInstance3D:
	static var _cuadro := QuadMesh.new()

	var _reloj := 0.0
	var _i := 0
	var _hasta := 0.0
	var _cierra := false
	var _pintura := ShaderMaterial.new()

	## bolas: con bulto, para la explosion; si no, nubes dibujadas de cara a la camara, que cuestan dos triangulos cada una
	static func crea(padre: Node, cerca: Vector3, cuantas: int, freno := 3.0, sube := 0.6, bolas := false) -> Nube:
		var n := Nube.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.use_colors = true
		n.multimesh.use_custom_data = true
		n.multimesh.mesh = Explosion.bola(16, 9) if bolas else _cuadro
		n.multimesh.instance_count = cuantas
		n.multimesh.visible_instance_count = 0
		n._pintura.shader = load("res://sombreadores/explosion_bolas.gdshader" if bolas else "res://sombreadores/humo.gdshader")
		n._pintura.set_shader_parameter("freno", freno)
		n._pintura.set_shader_parameter("sube", sube)
		n.material_override = n._pintura
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)   # las mueve el sombreador: Godot no sabe donde estan
		n.position = cerca
		padre.add_child(n)
		return n

	## arde: parte de su vida en que es de fuego. tarda: segundos hasta que sale
	func bocanada(punto: Vector3, velocidad: Vector3, talla: float, dura: float, arde := 0.0, tarda := 0.0) -> void:
		var nace := _reloj + tarda
		multimesh.set_instance_transform(_i, Transform3D(Basis.IDENTITY, punto - position))
		multimesh.set_instance_color(_i, Color(velocidad.x, velocidad.y, velocidad.z, talla))
		multimesh.set_instance_custom_data(_i, Color(nace, dura, randf(), arde))
		_hasta = maxf(_hasta, nace + dura)
		_i += 1
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _i)
		_i %= multimesh.instance_count

	## Ya no va a salir mas: se borra cuando se deshaga la ultima
	func acaba() -> void:
		_cierra = true

	## La pintura es solo suya: hay que soltarla antes que el nodo, o el motor protesta
	func _exit_tree() -> void:
		material_override = null

	func _process(dt: float) -> void:
		_reloj += dt
		_pintura.set_shader_parameter("reloj", _reloj)
		if _cierra and _reloj > _hasta:
			queue_free()
