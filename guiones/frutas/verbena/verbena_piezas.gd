class_name VerbenaPiezas
extends RefCounted
## Paleta y piezas de la fruta Verbena. Las construye Forjado (cantos y normales) y aqui se juntan en una sola malla con el color en cada punto
## y el contorno de tinta dentro (caras del reves con alfa 0): cada pieza es una sola llamada de dibujo y todas comparten material.

const MAGENTA := Color(0.86, 0.15, 0.47)
const AMARILLO := Color(1.0, 0.80, 0.18)
const TURQUESA := Color(0.10, 0.64, 0.66)
const CREMA := Color(1.0, 0.93, 0.80)
const NATA := Color(1.0, 0.80, 0.85)
const CARTON := Color(0.80, 0.60, 0.40)
const HONDO := Color(0.20, 0.09, 0.20)
const NEGRO := Color(0.13, 0.10, 0.13)
const TRES: Array[Color] = [MAGENTA, AMARILLO, TURQUESA]
const COLORES := {"magenta": MAGENTA, "amarillo": AMARILLO, "turquesa": TURQUESA, "crema": CREMA, "nata": NATA, "carton": CARTON, "hondo": HONDO, "negro": NEGRO, "blanco": Color(1.0, 0.97, 0.93)}

static var _pintura: ShaderMaterial
static var _hechas := {}
static var _mengua: Curve


static func pintura() -> ShaderMaterial:
	if _pintura == null:
		_pintura = ShaderMaterial.new()
		_pintura.shader = load("res://sombreadores/verbena_pieza.gdshader")
	return _pintura


## La pieza de ese nombre (canon, ruedas, estallido, globo, hilo, pinata, pico, caramelo, tarta, gorro, piso, cuerda, pegote), construida una sola vez
static func malla(cual: String) -> ArrayMesh:
	if not _hechas.has(cual):
		_hechas[cual] = junta(new().call("_" + cual), 1.0 if cual == "globo" else 0.0)
	return _hechas[cual]


static func pieza(cual: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla(cual)
	m.material_override = pintura()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 0.5
	return m


## Muchas iguales en una llamada
static func varias(cual: String, cuantas: int) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true
	m.multimesh.mesh = malla(cual)
	m.multimesh.instance_count = cuantas
	for i in cuantas:
		m.multimesh.set_instance_color(i, Color.WHITE)
	m.material_override = pintura()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	return m


## Pegotes de nata montada que saltan y caen
static func pegotes(padre: Node, punto: Vector3, cuantos: int, tam: float, fuerza: float, dura := 0.8) -> void:
	if _mengua == null:
		_mengua = Curve.new()
		_mengua.add_point(Vector2(0.0, 0.5))
		_mengua.add_point(Vector2(0.15, 1.0))
		_mengua.add_point(Vector2(0.6, 0.9))
		_mengua.add_point(Vector2(1.0, 0.0))
	var c := CPUParticles3D.new()
	c.mesh = malla("pegote")
	c.material_override = pintura()
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.amount = cuantos
	c.one_shot = true
	c.explosiveness = 1.0
	c.lifetime = dura
	c.direction = Vector3.UP
	c.spread = 62.0
	c.initial_velocity_min = fuerza * 0.45
	c.initial_velocity_max = fuerza
	c.gravity = Vector3(0.0, -13.0, 0.0)
	c.scale_amount_min = tam * 0.6
	c.scale_amount_max = tam * 1.3
	c.scale_amount_curve = _mengua
	c.finished.connect(c.queue_free)
	c.position = (padre as Node3D).to_local(punto)
	padre.add_child(c)
	c.emitting = true


static func muestra(padre: Node3D, cuales: Array) -> void:
	for c: String in cuales:
		var p := pieza(c)
		padre.add_child(p)


## Las capas de Forjado (una por color) en una sola superficie, mas su contorno
static func junta(f: Forjado, brillo := 0.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for nombre: String in f._capas:
		var capa: Array = f._capas[nombre]
		var tono: Color = COLORES[nombre]
		var pv: PackedVector3Array = capa[0]
		var pn: PackedVector3Array = capa[1]
		var pc: PackedFloat32Array = capa[2]
		for i in pv.size():
			v.append(pv[i])
			n.append(pn[i])
			c.append(tono)
			uv.append(Vector2(brillo, 0.0))
		for i in range(0, pv.size(), 3):
			for k: int in [i, i + 2, i + 1]:
				v.append(pv[k])
				n.append(Vector3(pc[k * 3], pc[k * 3 + 1], pc[k * 3 + 2]))
				c.append(Color(0.0, 0.0, 0.0, 0.0))
				uv.append(Vector2.ZERO)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	var s := SurfaceTool.new()
	s.create_from_arrays(a)
	s.index()
	return s.commit()


## Torno cuyos gajos van cambiando de color, como la lona de un circo
static func gajos(f: Forjado, colores: Array, perfil: PackedVector2Array, donde := Transform3D(), lados := 16) -> Forjado:
	var g := {}
	for nombre: String in colores:
		g[nombre] = PackedVector3Array()
	for i in perfil.size() - 1:
		for k in lados:
			var a := TAU * k / lados
			var b := TAU * (k + 1) / lados
			var p := perfil[i]
			var q := perfil[i + 1]
			var v0 := Vector3(p.x * cos(a), p.y, p.x * sin(a))
			var v1 := Vector3(p.x * cos(b), p.y, p.x * sin(b))
			var v2 := Vector3(q.x * cos(b), q.y, q.x * sin(b))
			var v3 := Vector3(q.x * cos(a), q.y, q.x * sin(a))
			var t: PackedVector3Array = g[colores[k % colores.size()]]
			t.append_array([v0, v3, v1, v1, v3, v2])
			g[colores[k % colores.size()]] = t
	return f._funde(g, donde)


static func estrella(puntas: int, fuera: float, dentro: float, giro := PI / 2.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in puntas * 2:
		p.append(Vector2.from_angle(giro + PI * i / puntas) * (fuera if i % 2 == 0 else dentro))
	return p


# ---------------------------------------------------------------- las piezas

## Cannon de circo: el tubo apunta a +Z y se abre en la boca
func _canon() -> Forjado:
	var f := Forjado.new()
	var g := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)      # +Y del torno, hacia +Z
	gajos(f, ["magenta", "crema"], PackedVector2Array([Vector2(0.24, -0.42), Vector2(0.27, 0.10), Vector2(0.30, 0.62)]), g, 16)
	f.torno("amarillo", PackedVector2Array([Vector2(0.0, -0.60), Vector2(0.15, -0.57), Vector2(0.24, -0.50), Vector2(0.285, -0.44), Vector2(0.285, -0.36), Vector2(0.25, -0.35)]), g, 16)
	f.torno("turquesa", PackedVector2Array([Vector2(0.29, 0.58), Vector2(0.36, 0.60), Vector2(0.43, 0.74), Vector2(0.43, 0.80), Vector2(0.33, 0.80)]), g, 16)
	f.torno("hondo", PackedVector2Array([Vector2(0.33, 0.80), Vector2(0.27, 0.62), Vector2(0.24, 0.30), Vector2(0.0, 0.28)]), g, 16)
	return f


## Fogonazo de carton: dos estrellas, una dentro de otra, de cara a +Z
func _estallido() -> Forjado:
	return Forjado.new().placa("amarillo", estrella(11, 1.0, 0.56), 0.05, Transform3D(), 0.015) \
		.placa("magenta", estrella(11, 0.62, 0.34, 1.3), 0.12, Transform3D(), 0.015).placa("crema", estrella(9, 0.33, 0.20), 0.18, Transform3D(), 0.015)


## Curena: dos ruedas de carton con radios en estrella y el eje
func _ruedas() -> Forjado:
	var f := Forjado.new()
	for s: float in [-1.0, 1.0]:
		var d := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.40 * s, 0.36, 0.0))
		var aro := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.40 * s, 0.36, 0.0))
		f.torno("turquesa", PackedVector2Array([Vector2(0.28, -0.035), Vector2(0.36, -0.035), Vector2(0.36, 0.035), Vector2(0.28, 0.035), Vector2(0.28, -0.035)]), aro, 14)
		f.placa("amarillo", estrella(5, 0.31, 0.12), 0.05, d, 0.008)
	f.caja("carton", Vector3(0.80, 0.09, 0.09), Forjado.en(Vector3(0.0, 0.36, 0.0)))
	f.caja("carton", Vector3(0.10, 0.10, 0.72), Forjado.en(Vector3(0.0, 0.20, -0.40), Vector3(-24.0, 0.0, 0.0)))
	return f


## Globo de radio 1 con el nudo abajo, en el origen. Blanco: el color lo pone cada uno
func _globo() -> Forjado:
	return Forjado.new().torno("blanco", PackedVector2Array([Vector2(0.0, -0.04), Vector2(0.17, -0.10), Vector2(0.07, 0.06), Vector2(0.34, 0.24), Vector2(0.72, 0.62), Vector2(0.95, 1.10), Vector2(0.96, 1.52), Vector2(0.72, 1.98), Vector2(0.36, 2.20), Vector2(0.0, 2.27)]), Transform3D(), 14)


## Pegote de nata montada, con su remolino y su pico
func _pegote() -> Forjado:
	return gajos(Forjado.new(), ["nata", "blanco"], PackedVector2Array([Vector2(0.0, -0.60), Vector2(0.62, -0.52), Vector2(0.92, -0.12), Vector2(0.74, 0.22), Vector2(0.50, 0.34), Vector2(0.46, 0.55), Vector2(0.18, 0.80), Vector2(0.0, 1.10)]), Transform3D(), 10)


## Hilo: palo fino de un metro hacia +Y
func _hilo() -> Forjado:
	return Forjado.new().torno("negro", PackedVector2Array([Vector2(1.0, 0.0), Vector2(1.0, 1.0)]), Transform3D(), 4)


func _cuerda() -> Forjado:
	var f := Forjado.new()
	gajos(f, ["amarillo", "magenta"], PackedVector2Array([Vector2(1.0, 0.0), Vector2(1.0, 1.0)]), Transform3D(), 6)
	return f


## Un pico de la pinata: capas de papel rizado, cada una asomando sobre la siguiente, y una borla en la punta. Hacia +Y
func _pico() -> Forjado:
	var f := Forjado.new()
	f.torno("carton", PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.262, 0.0)]), Transform3D(), 8)   # por dentro es de carton
	_un_pico(f, Transform3D(), 0)
	return f


func _un_pico(f: Forjado, donde: Transform3D, i: int) -> void:
	var tonos := ["magenta", "amarillo", "turquesa", "crema"]
	var r := 0.235
	var y := 0.0
	for k in 4:
		var r2 := r - 0.050
		f.torno(tonos[(k + i) % 3 if k < 3 else 1], PackedVector2Array([Vector2(r + 0.030, y), Vector2(r2 + 0.012, y + 0.155)]), donde, 8)
		y += 0.145
		r = r2
	f.torno("crema", PackedVector2Array([Vector2(r + 0.02, y), Vector2(0.0, y + 0.10)]), donde, 6)
	# borla: tres tiras que cuelgan de la punta
	for k in 3:
		var g := donde * Transform3D(Basis(Vector3.UP, TAU * k / 3.0 + i) * Basis(Vector3.RIGHT, 0.35), Vector3.UP * (y + 0.05))
		f.placa(tonos[(i + k) % 3], PackedVector2Array([Vector2(-0.030, 0.0), Vector2(0.030, 0.0), Vector2(0.055, 0.20), Vector2(0.0, 0.15), Vector2(-0.055, 0.20)]), 0.014, g, 0.003)


## Estrella de siete picos en el plano XY, con el centro en el origen
func _pinata() -> Forjado:
	var f := Forjado.new()
	for i in 7:
		var a := TAU * i / 7.0
		var b := Basis(Vector3.BACK, -a)
		_un_pico(f, Transform3D(b, b * Vector3.UP * 0.20), i)
	var medio := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	gajos(f, ["magenta", "amarillo"], PackedVector2Array([Vector2(0.0, -0.26), Vector2(0.17, -0.24), Vector2(0.31, -0.13), Vector2(0.35, 0.0), Vector2(0.31, 0.13), Vector2(0.17, 0.24), Vector2(0.0, 0.26)]), medio, 14)
	return f


## Caramelo envuelto: bola a rayas y los dos lazos del papel
func _caramelo() -> Forjado:
	var f := Forjado.new()
	var g := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
	gajos(f, ["magenta", "crema"], PackedVector2Array([Vector2(0.045, -0.17), Vector2(0.13, -0.12), Vector2(0.17, 0.0), Vector2(0.13, 0.12), Vector2(0.045, 0.17)]), g, 10)
	for s: float in [-1.0, 1.0]:
		f.placa("turquesa", PackedVector2Array([Vector2(0.15 * s, 0.035), Vector2(0.15 * s, -0.035), Vector2(0.36 * s, -0.15), Vector2(0.32 * s, -0.05), Vector2(0.37 * s, 0.0), Vector2(0.32 * s, 0.05), Vector2(0.36 * s, 0.15)]), 0.05, Transform3D(), 0.008)
	return f


## Gorro de fiesta: cucurucho con pompon
func _gorro() -> Forjado:
	var f := Forjado.new()
	gajos(f, ["magenta", "amarillo", "turquesa"], PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.012, 0.42)]), Transform3D(), 12)
	f.torno("crema", PackedVector2Array([Vector2(0.165, -0.02), Vector2(0.20, -0.005), Vector2(0.18, 0.04), Vector2(0.16, 0.045)]), Transform3D(), 12)
	f.placa("amarillo", estrella(8, 0.105, 0.05), 0.06, Forjado.en(Vector3(0.0, 0.45, 0.0)), 0.012)
	return f


## Un piso de tarta con chorretones: radio, alto, desde que altura y colores del bizcocho y del bano
func _un_piso(f: Forjado, r: float, alto: float, y: float, masa: String, bano: String, donde := Transform3D()) -> void:
	f.torno(masa, PackedVector2Array([Vector2(0.0, y), Vector2(r, y), Vector2(r, y + alto * 0.8)]), donde, 16)
	# el bano cae en gotas redondas, unas mas largas que otras
	var t := PackedVector3Array()
	var n := 28
	var baja := func(k: int) -> float: return y + alto * (0.62 - 0.17 * cos(TAU * (k % 4) / 4.0) * (1.55 if (k + 1) / 4 % 2 == 0 else 0.8))
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var q := r + 0.022
		var a0 := Vector3(q * cos(a), baja.call(k % n), q * sin(a))
		var b0 := Vector3(q * cos(b), baja.call((k + 1) % n), q * sin(b))
		var a1 := Vector3(q * cos(a), y + alto * 0.93, q * sin(a))
		var b1 := Vector3(q * cos(b), y + alto * 0.93, q * sin(b))
		var a2 := Vector3((q - 0.05) * cos(a), y + alto, (q - 0.05) * sin(a))
		var b2 := Vector3((q - 0.05) * cos(b), y + alto, (q - 0.05) * sin(b))
		t.append_array([a0, a1, b0, b0, a1, b1, a1, a2, b1, b1, a2, b2, a2, Vector3(0.0, y + alto, 0.0), b2])
	f._funde({bano: t}, donde)
	# rosetas de manga en el borde de abajo
	for k in 9:
		var a := TAU * (k + 0.5) / 9.0
		f.torno("crema", PackedVector2Array([Vector2(r * 0.19, 0.0), Vector2(r * 0.15, r * 0.13), Vector2(0.0, r * 0.26)]), donde * Transform3D(Basis(), Vector3(cos(a) * (r + 0.01), y, sin(a) * (r + 0.01))), 6)


## Tarta de tres pisos con una vela
func _tarta() -> Forjado:
	var f := Forjado.new()
	f.torno("turquesa", PackedVector2Array([Vector2(0.0, -0.045), Vector2(0.50, -0.045), Vector2(0.56, 0.0), Vector2(0.0, 0.0)]), Transform3D(), 18)
	_un_piso(f, 0.42, 0.26, 0.0, "magenta", "nata")
	_un_piso(f, 0.29, 0.23, 0.26, "amarillo", "nata")
	_un_piso(f, 0.17, 0.20, 0.49, "turquesa", "nata")
	_vela(f, 0.69)
	return f


func _vela(f: Forjado, y: float) -> void:
	gajos(f, ["magenta", "blanco"], PackedVector2Array([Vector2(0.035, y), Vector2(0.035, y + 0.20), Vector2(0.0, y + 0.20)]), Transform3D(), 6)
	f.placa("amarillo", PackedVector2Array([Vector2(0.0, y + 0.40), Vector2(0.055, y + 0.29), Vector2(0.040, y + 0.225), Vector2(-0.040, y + 0.225), Vector2(-0.055, y + 0.29)]), 0.05, Transform3D(), 0.012)


## El piso de arriba, que se le queda de sombrero a quien le cae la tarta
func _piso() -> Forjado:
	var f := Forjado.new()
	_un_piso(f, 0.21, 0.20, 0.0, "turquesa", "nata")
	_vela(f, 0.20)
	return f
