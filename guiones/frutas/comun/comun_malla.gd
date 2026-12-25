class_name ComunMalla
extends SiestaMalla
## Las piezas de las frutas de los moldes. Construye como SiestaMalla (siluetas hinchadas, placas, tornos, tubos, telas) y annade cajas, bolas, gajos de
## colores y espirales; se pintan todas con `comun_pieza.gdshader`. Cada pieza, o un MultiMesh entero, es una sola llamada de dibujo.
## var m := ComunMalla.new();  m.pinta(ROJO, ComunMalla.PULIDO);  m.bola(0.4);  return m.malla()

## Los dibujos de comun_pieza.gdshader
const MATE := 0
const PULIDO := 1
const TABLA := 2
const PELIGRO := 3
const LISTAS := 4
const METAL := 5
const ROMBOS := 6

static var _hechas := {}
static var _pinturas := {}


## La malla de ese nombre: se hace una vez y se comparte
static func una(que: String, haz: Callable) -> ArrayMesh:
	if not _hechas.has(que):
		_hechas[que] = haz.call()
	return _hechas[que]


static func en(donde: Vector3, grados := Vector3.ZERO, talla := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(grados * PI / 180.0).scaled_local(talla), donde)


func caja(tam: Vector3, donde := Transform3D(), bisel := 0.02) -> ComunMalla:
	_forjado(Forjado.new().caja("x", tam, Transform3D(), bisel), donde)
	return self


func bola(r: float, donde := Transform3D(), lados := 18, anillos := 10, chata := 1.0) -> ComunMalla:
	torno(perfil_bola(r, anillos, chata), donde, lados)
	return self


static func perfil_bola(r: float, anillos := 10, chata := 1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in anillos + 1:
		var a := PI * i / anillos
		p.append(Vector2(0.0 if i in [0, anillos] else sin(a) * r, -cos(a) * r * chata))
	return p


## Un torno pintado a gajos: cada uno, del siguiente color. onda: radianes que culebrea el borde de los gajos de abajo arriba; vueltas, cuantas veces
func gajos(perfil: PackedVector2Array, tonos: Array[Color], cuantos: int, onda := 0.0, vueltas := 2.0, donde := Transform3D(), lados := 24) -> ComunMalla:
	var m := perfil.size()
	var fuera: Array[Vector2] = []
	for i in m:
		var de := perfil[maxi(i - 1, 0)]
		var a := perfil[mini(i + 1, m - 1)]
		var d := (a - de).normalized()
		fuera.append(Vector2(0.0, -1.0 if i == 0 else 1.0) if perfil[i].x < 0.001 else Vector2(d.y, -d.x))
	var cada := maxi(1, lados / cuantos)
	lados = cada * cuantos
	for capa in 2:
		for g in cuantos:
			var t: Color = tonos[g % tonos.size()]
			var c := Color(t.r, t.g, t.b, 1.0 - capa)
			var base := _v.size()
			for i in m:
				var tuerce := onda * sin(vueltas * PI * i / float(m - 1) + 0.6)
				for k in cada + 1:
					var a := TAU * (g * cada + k) / lados + tuerce
					var v := Vector2.from_angle(a)
					_punto(donde * Vector3(v.x * perfil[i].x, perfil[i].y, v.y * perfil[i].x), donde.basis * Vector3(v.x * fuera[i].x, fuera[i].y, v.y * fuera[i].x), c, Vector2(a, perfil[i].y))
			for i in m - 1:
				for k in cada:
					var x := base + i * (cada + 1) + k
					var y := x + cada + 1
					_i.append_array([x, y + 1, x + 1, x, y, y + 1] if capa == 1 else [x, x + 1, y + 1, x, y + 1, y])
	return self


## Caracola: un tubo que se enrolla en el plano XY y crece. r0, r1: grueso del tubo dentro y fuera. Se cierra en punta por dentro
func espiral(vueltas: float, radio: float, r0: float, r1: float, donde := Transform3D(), abomba := 0.0, tramos := 34, caras := 9) -> ComunMalla:
	var c := PackedVector3Array()
	var g := PackedFloat32Array()
	for i in tramos + 1:
		var u := float(i) / tramos
		var a := TAU * vueltas * u
		var r := radio * pow(u, 0.85)
		c.append(donde * Vector3(cos(a) * r, sin(a) * r, abomba * (1.0 - u)))
		g.append(lerpf(r0, r1, pow(u, 0.9)))
	tubo(c, g, caras)
	return self


func icosfera_tosca(r: float, azar: int, donde := Transform3D()) -> ComunMalla:
	# un pedrusco: pocas caras y cada punta a su altura
	var s := RandomNumberGenerator.new()
	s.seed = azar
	var p := PackedVector2Array()
	for i in 5:
		var a := PI * i / 4.0
		p.append(Vector2(0.0 if i in [0, 4] else sin(a) * r * s.randf_range(0.86, 1.10), -cos(a) * r * s.randf_range(0.80, 1.05)))
	var f := Forjado.new().torno("x", p, Transform3D(Basis.from_scale(Vector3(1.15, 0.86, 0.92)), Vector3.ZERO), 6)
	_forjado(f, donde)
	return self


# ---------------------------------------------------------------- materiales y nodos

static func tinta_de(grosor := 0.0055, otro := Color(0.10, 0.09, 0.10)) -> ShaderMaterial:
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/comun_pieza.gdshader")
	q.set_shader_parameter("grosor", grosor)
	q.set_shader_parameter("otro", otro)
	return q


## suya: con su propio material, para poder hacerla destellar o girar. Si no, comparte el de las demas iguales
static func pieza(m: Mesh, grosor := 0.0055, otro := Color(0.10, 0.09, 0.10), suya := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	if suya:
		n.material_override = tinta_de(grosor, otro)
	else:
		var k := "%.4f%s" % [grosor, otro]
		if not _pinturas.has(k):
			_pinturas[k] = tinta_de(grosor, otro)
		n.material_override = _pinturas[k]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 0.6
	return n


static func pon(n: GeometryInstance3D, que: String, v: Variant) -> void:
	(n.material_override as ShaderMaterial).set_shader_parameter(que, v)


## Varias copias en una sola llamada, colocadas en el mundo: el nodo se queda en el origen
static func banco(m: Mesh, cuantas: int, grosor := 0.0055, otro := Color(0.10, 0.09, 0.10)) -> MultiMeshInstance3D:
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
	n.material_override = tinta_de(grosor, otro)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.top_level = true
	return n


## Lo que se pone entre la camara y quien juega se vuelve una reja de puntos. ancho: el de la pieza. Devuelve lo clara que va, para guardarla
static func despeja(n: GeometryInstance3D, ancho: float, va: float, dt: float, prisa := 6.0) -> float:
	var lente := n.get_viewport().get_camera_3d()
	var camara := lente.get_parent() as CamaraTercera if lente else null
	var tapa := false
	if camara != null and is_instance_valid(camara.objetivo):
		var c := Comun.llano(n.global_position)
		var p := Comun.llano(camara.objetivo.global_position)
		tapa = Geometry3D.get_closest_point_to_segment(c, Comun.llano(lente.global_position), p).distance_to(c) < ancho
	va = move_toward(va, 0.78 if tapa else 0.0, dt * prisa)
	pon(n, "clarea", va)
	return va
