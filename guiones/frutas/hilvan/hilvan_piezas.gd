class_name HilvanPiezas
extends RefCounted
## Lo comun de la fruta Hilvan: colores, mallas (aguja, puntada, alfiler, acerico, tijera y parches), su unico material y a quien toca un golpe.
## Cada malla es una sola superficie: el color de cada cara va apuntado en UV2.x, asi que se dibuja en dos llamadas (pieza y contorno).

const ROJO := Color(0.82, 0.09, 0.15)
const GRANATE := Color(0.62, 0.07, 0.14)
const VAQUERO := Color(0.25, 0.42, 0.68)
const ACERO := Color(0.66, 0.72, 0.80)
const ACERO_OSC := Color(0.32, 0.35, 0.43)
const FILO := Color(0.88, 0.91, 0.95)
const LATON := Color(0.84, 0.60, 0.20)
const CREMA := Color(0.96, 0.90, 0.77)
const MOSTAZA := Color(0.93, 0.66, 0.13)
const LANA := Color(0.97, 0.94, 0.87)

## nombre del material de Forjado -> numero en la paleta del sombreador
const TONOS := {"acero": 0, "acero_osc": 1, "filo": 2, "rojo": 3, "granate": 4, "laton": 5, "crema": 6, "vaquero": 7, "cuadros": 8, "lunares": 9, "tinte": 10}
const PALETA := [ACERO, ACERO_OSC, FILO, ROJO, GRANATE, LATON, CREMA, VAQUERO, Color(0.80, 0.16, 0.20), MOSTAZA, Color.WHITE]
const CABEZAS := [Color(0.90, 0.13, 0.18), Color(0.98, 0.74, 0.14), Color(0.08, 0.62, 0.60), Color(0.97, 0.93, 0.84), Color(0.30, 0.50, 0.90)]

const PUNTA := 1.30            ## la aguja mide 1,8 m: del agarre a la punta...
const OJO := -0.40             ## ...y al centro del ojo
const PUNTADA := 0.36          ## largo de una puntada suelta
const ALFILER := 0.62          ## del centro del alfiler a la punta
const TELAS := ["vaquero", "cuadros", "lunares"]

static var _mallas := {}
static var _pinturas := {}


# ---------------------------------------------------------------- material

static func pintura(grosor := 0.0032) -> ShaderMaterial:
	if not _pinturas.has(grosor):
		var m := ShaderMaterial.new()
		m.shader = load("res://sombreadores/hilvan_pieza.gdshader")
		m.set_shader_parameter("paleta", _lista(PALETA))
		m.set_shader_parameter("cabezas", _lista(CABEZAS))
		var borde := ShaderMaterial.new()
		borde.shader = load("res://sombreadores/forja_tinta.gdshader")
		borde.set_shader_parameter("grosor", grosor)
		m.next_pass = borde
		_pinturas[grosor] = m
	return _pinturas[grosor]


## Tal cual: en Compatibilidad el color llega a la pantalla como se escribe; pasado a lineal, sale casi negro
static func _lista(colores: Array) -> PackedVector3Array:
	var l := PackedVector3Array()
	for c: Color in colores:
		l.append(Vector3(c.r, c.g, c.b))
	return l


static func pieza(malla: Mesh, grosor := 0.0032) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 1.0
	m.set_surface_override_material(0, pintura(grosor))
	return m


## Transforma viste lo que cuelga con los metales de la Forja: despues de `pon`, esto le devuelve lo suyo
static func viste(m: MeshInstance3D, grosor := 0.0032) -> void:
	m.set_surface_override_material(0, pintura(grosor))


static func copias(malla: Mesh, cuantas: int, grosor := 0.0032) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = cuantas
	for i in cuantas:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = pintura(grosor)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	return n


# ---------------------------------------------------------------- mallas

## Junta las capas de un Forjado en una sola superficie, con el numero de su color en UV2.x
static func _funde(f: Forjado) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var k := PackedFloat32Array()
	var uv := PackedVector2Array()
	for nombre: String in f._capas:
		var c: Array = f._capas[nombre]
		v.append_array(c[0])
		n.append_array(c[1])
		k.append_array(c[2])
		var tono := Vector2(TONOS[nombre], 0.0)
		for i in (c[0] as PackedVector3Array).size():
			uv.append(tono)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV2] = uv
	a[Mesh.ARRAY_CUSTOM0] = k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


static func _pf(l: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, l.size(), 2):
		p.append(Vector2(l[i], l[i + 1]))
	return p


static func _anilla(dentro: float, fuera: float, vueltas := 16, lados := 6) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = dentro
	t.outer_radius = fuera
	t.rings = vueltas
	t.ring_segments = lados
	return t


## Aguja de coser: agarre en el origen, punta hacia +Y y ojo alargado por detras
static func aguja() -> ArrayMesh:
	if not _mallas.has("aguja"):
		var f := Forjado.new()
		f.torno("acero", _pf([0.0, -0.265, 0.040, -0.260, 0.052, -0.190, 0.055, 0.45, 0.046, 0.85, 0.026, 1.12, 0.0, PUNTA]), Transform3D(), 10)
		f.suma("acero", _anilla(0.046, 0.100), Forjado.en(Vector3(0.0, OJO, 0.0), Vector3(90.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.75)))
		for i in 3:   # unas vueltas de hilo donde se empuna
			f.suma("rojo", _anilla(0.040, 0.082, 12, 5), Forjado.en(Vector3(0.0, 0.10 + 0.045 * i, 0.0), Vector3(6.0, 0.0, 0.0)))
		_mallas["aguja"] = _funde(f)
	return _mallas["aguja"]


## Una puntada de hilo gordo, a lo largo de Y y un poco abombada hacia +Z
static func puntada() -> ArrayMesh:
	if not _mallas.has("puntada"):
		_mallas["puntada"] = _funde(Forjado.new().suma("rojo", _fideo(PUNTADA, 0.046, 0.05)))
	return _mallas["puntada"]


## Tubo corto de extremos redondos que se comba. sencillo: con pocas caras, para las puntadas pequenas que van a docenas
static func _fideo(largo: float, radio: float, comba: float, sencillo := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 5 if sencillo else 7
	var aros := [[-0.5, 0.0], [-0.42, 1.0], [0.0, 1.0], [0.42, 1.0], [0.5, 0.0]] if sencillo else [[-0.5, 0.0], [-0.47, 0.62], [-0.40, 1.0], [-0.14, 1.0], [0.14, 1.0], [0.40, 1.0], [0.47, 0.62], [0.5, 0.0]]
	var p := func(i: int, k: int) -> Vector3:
		var u: float = aros[i][0]
		var a := TAU * k / lados
		return Vector3(cos(a) * radio * aros[i][1], u * largo, sin(a) * radio * aros[i][1] + comba * (1.0 - 4.0 * u * u))
	for i in aros.size() - 1:
		for k in lados:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				st.add_vertex(p.call(i + q.x, (k + q.y) % lados))
	return st.commit()


## Alfiler: punta hacia +Y y cabeza de bola detras. El color de la cabeza va en cada copia
static func alfiler() -> ArrayMesh:
	if not _mallas.has("alfiler"):
		var bola := SphereMesh.new()
		bola.radius = 0.125
		bola.height = 0.25
		bola.radial_segments = 12
		bola.rings = 6
		var f := Forjado.new()
		f.torno("acero", _pf([0.0, -0.40, 0.030, -0.39, 0.028, 0.25, 0.0, ALFILER]), Transform3D(), 6)
		f.suma("tinte", bola, Forjado.en(Vector3(0.0, -0.46, 0.0)))
		_mallas["alfiler"] = _funde(f)
	return _mallas["alfiler"]


## Alfiletero redondo de gajos: tela vaquera, un hilo rojo en cada surco y un boton arriba. Centro en el origen, 1,6 m de ancho
static func acerico() -> ArrayMesh:
	if not _mallas.has("acerico"):
		var f := Forjado.new()
		f.suma("vaquero", _gajos(0.80, 0.56, 8))
		for i in 4:
			# el hilo va hundido en el surco: el aro es un poco menor que la bola
			f.suma("rojo", _anilla(0.655, 0.725, 24, 4), Forjado.en(Vector3.ZERO, Vector3(90.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.76)).rotated(Vector3.UP, PI * i / 4.0))
		f.torno("granate", _pf([0.0, 0.47, 0.20, 0.47, 0.235, 0.51, 0.20, 0.56, 0.12, 0.565, 0.09, 0.535, 0.0, 0.535]), Transform3D(), 14)
		f.torno("crema", _pf([0.0, -0.54, 0.30, -0.54, 0.30, -0.47, 0.0, -0.47]), Transform3D(), 12)
		_mallas["acerico"] = _funde(f)
	return _mallas["acerico"]


## Bola achatada con surcos de arriba abajo
static func _gajos(radio: float, alto: float, cuantos: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vueltas := cuantos * 4
	var p := func(i: int, k: int) -> Vector3:
		var v := PI * i / 9.0 - PI * 0.5
		var a := TAU * k / vueltas
		var gajo := pow(absf(sin(a * cuantos * 0.5)), 0.6)
		var r := radio * cos(v) * lerpf(0.86, 1.0, gajo)
		return Vector3(cos(a) * r, sin(v) * alto * lerpf(0.93, 1.0, gajo), sin(a) * r)
	for i in 9:
		for k in vueltas:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				st.add_vertex(p.call(i + q.x, (k + q.y) % vueltas))
	return st.commit()


const HOJA := 3.0              ## tijera: del tornillo a la punta; hasta el final de las anillas, otros dos

## Media tijera de sastre, con el tornillo en el origen y la hoja hacia +Y. La otra es la misma, en espejo y con la anilla mas pequena
static func media_tijera(grande: bool) -> ArrayMesh:
	var n := "tijera_%s" % grande
	if not _mallas.has(n):
		var s := 1.0 if grande else -1.0
		var espejo := Forjado.en(Vector3(0.0, 0.0, 0.055 * s), Vector3.ZERO, Vector3(s, 1.0, 1.0))
		var f := Forjado.new()
		f.placa("acero", _pf([0.10, -0.28, 0.10, 0.25, 0.055, HOJA - 0.03, 0.0, HOJA, -0.10, HOJA - 0.18, -0.30, 1.95, -0.43, 0.95, -0.45, 0.15, -0.34, -0.26]), 0.105, espejo, 0.075, 0.012, "filo")
		# el brazo cruza al otro lado y acaba en su anilla
		f.placa("granate", _pf([-0.30, -0.05, 0.02, 0.12, 0.17, -0.10, 0.36, -0.55, 0.50, -1.05, 0.22, -1.12, 0.05, -0.72, -0.18, -0.38]), 0.17, espejo, 0.035)
		if grande:
			f.suma("granate", _anilla(0.29, 0.47, 22, 8), espejo * Forjado.en(Vector3(0.50, -1.60, 0.0), Vector3(90.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.42)))
		else:
			f.suma("granate", _anilla(0.26, 0.43, 20, 8), espejo * Forjado.en(Vector3(0.48, -1.45, 0.0), Vector3(90.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.12)))
		if grande:
			f.torno("laton", _pf([0.0, -0.17, 0.15, -0.165, 0.17, -0.13, 0.17, 0.13, 0.15, 0.165, 0.0, 0.17]), Forjado.en(Vector3.ZERO, Vector3(90.0, 0.0, 0.0)), 14)
			f.caja("acero_osc", Vector3(0.24, 0.045, 0.36), Forjado.en(Vector3.ZERO, Vector3(0.0, 0.0, 35.0)), 0.008)
		_mallas[n] = _funde(f)
	return _mallas[n]


## Parche de esa tela, algo torcido y con puntadas gordas que cruzan el borde. Mira hacia +Z; lado: metros
static func parche(cual: int, lado: float) -> ArrayMesh:
	var n := "parche_%d_%.2f" % [cual, lado]
	if not _mallas.has(n):
		var h := lado * 0.5
		var esquinas: Array = [
			[Vector2(-1.04, -0.90), Vector2(0.98, -1.05), Vector2(1.06, 0.92), Vector2(-0.92, 1.04)],
			[Vector2(-0.96, -1.06), Vector2(1.06, -0.90), Vector2(0.92, 1.04), Vector2(-1.06, 0.88)],
			[Vector2(-1.00, -0.96), Vector2(0.94, -1.08), Vector2(1.04, 0.98), Vector2(-1.06, 1.00)]][cual % 3]
		var borde := PackedVector2Array()
		for i in 4:   # un punto en medio de cada lado, un poco hacia dentro: tela que tira de sus puntadas
			borde.append(esquinas[i] * h)
			borde.append((esquinas[i] + esquinas[(i + 1) % 4]) * 0.5 * h * 0.95)
		var f := Forjado.new()
		f.placa(TELAS[cual % 3], borde, 0.034, Transform3D(), 0.008)
		var hilo := _fideo(0.105, 0.0175, 0.012, true)
		for i in 4:
			var a: Vector2 = esquinas[i] * h
			var b: Vector2 = esquinas[(i + 1) % 4] * h
			var d := (b - a).normalized()
			for k in 3:
				var p := a.lerp(b, 0.20 + 0.30 * k) * (0.955 if k == 1 else 0.975)
				f.suma("rojo", hilo, Transform3D(Basis(Vector3(d.x, d.y, 0.0), Vector3(-d.y, d.x, 0.0), Vector3.BACK), Vector3(p.x, p.y, 0.012)))
		_mallas[n] = _funde(f)
	return _mallas[n]


## El mismo parche, ya colocado respecto al hueso del que va a colgar
static func parche_en(cual: int, lado: float, donde: Vector3, grados: Vector3) -> ArrayMesh:
	var n := "parche_en_%d_%s" % [cual, donde]
	if not _mallas.has(n):
		var m := parche(cual, lado)
		var a := m.surface_get_arrays(0)
		var g := Forjado.en(donde, grados)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var q: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var k: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var plano := PackedVector2Array()      # el dibujo de la tela, en los ejes del parche
		for i in v.size():
			plano.append(Vector2(v[i].x, v[i].y))
			v[i] = g * v[i]
			q[i] = g.basis * q[i]
			var c := g.basis * Vector3(k[i * 3], k[i * 3 + 1], k[i * 3 + 2])
			k[i * 3] = c.x
			k[i * 3 + 1] = c.y
			k[i * 3 + 2] = c.z
			uv[i].y = 1.0
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = q
		a[Mesh.ARRAY_CUSTOM0] = k
		a[Mesh.ARRAY_TEX_UV] = plano
		a[Mesh.ARRAY_TEX_UV2] = uv
		var r := ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_mallas[n] = r
	return _mallas[n]


# ---------------------------------------------------------------- cuerpo y golpes

static func esqueleto(e: Luchador) -> Skeleton3D:
	var l := e.find_children("*", "Skeleton3D", true, false)
	return l[0] if not l.is_empty() else null


## Donde se ve ese hueso en este fotograma
static func hueso(esq: Skeleton3D, nombre: String, si_no: Vector3) -> Vector3:
	if not is_instance_valid(esq):
		return si_no
	var i := esq.find_bone(nombre)
	return (esq.get_global_transform_interpolated() * esq.get_bone_global_pose(i)).origin if i >= 0 else si_no


static func llano(v: Vector3, si_no := Vector3.BACK) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else si_no


static func vale(e: Variant) -> bool:
	return is_instance_valid(e) and e.is_inside_tree() and not e.is_queued_for_deletion() and e.en_pie()


## Los rivales en pie a menos de `radio` metros de `centro`, medidos en el suelo
static func rivales(quien: Luchador, centro: Vector3, radio: float) -> Array[Luchador]:
	var l: Array[Luchador] = []
	for n in quien.get_tree().get_nodes_in_group(Luchador.GRUPO):
		var e := n as Luchador
		if e != quien and e.bando != quien.bando and e.en_pie() and not e.intocable and Vector2(e.global_position.x - centro.x, e.global_position.z - centro.z).length() < radio:
			l.append(e)
	return l


## Primer choque con el escenario (capa 1) entre dos puntos; {} si no hay
static func pared(quien: Node3D, a: Vector3, b: Vector3) -> Dictionary:
	if a.is_equal_approx(b):
		return {}
	return quien.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
