class_name Armeria
extends RefCounted
## Las armas de los marines rasos: un sable de abordaje y un fusil corto de cerrojo. Cada una es una sola malla con una sola pintura
## (los colores salen de una paleta), asi que cuesta dos llamadas de dibujo, y todos los marines comparten las mismas.
## Sable: origen en el puno, +Y hacia la punta, +X hacia el filo. Fusil: origen en la garganta de la culata, +Y hacia la boca, +Z hacia arriba, +X a su derecha.

# el sable, en metros desde el centro del puno
const GUARDA := 0.066         ## donde acaba el puno y empieza la hoja
const HOJA := 0.66            ## lo que mide la hoja
const PUNTA := GUARDA + HOJA

# el fusil, en metros desde la garganta, donde agarra la mano derecha
const CULATA := 0.27          ## hacia atras, hasta el hombro
const BOCA := 0.70            ## hacia delante, hasta la boca
const ANIMA := 0.030          ## altura del canon
const CERROJO := 0.052        ## donde nace la palanca del cerrojo
const PALANCA := 0.054        ## lo que sale la bola de la palanca
const RECORRIDO := 0.078      ## lo que retrocede el cerrojo
const CAE := 0.62             ## radianes por debajo de la horizontal en que descansa la palanca
const SUBE := 1.40            ## radianes que gira para abrirse

const COLORES := {
	"madera": Color(0.60, 0.35, 0.20), "madera_osc": Color(0.45, 0.25, 0.15), "pavon": Color(0.27, 0.28, 0.35), "acero": Color(0.52, 0.54, 0.62),
	"pulido": Color(0.86, 0.87, 0.92), "hoja": Color(0.74, 0.77, 0.84), "canal": Color(0.50, 0.54, 0.64), "filo": Color(0.94, 0.95, 0.98),
	"laton": Color(0.87, 0.65, 0.28), "laton_osc": Color(0.62, 0.42, 0.16), "puno": Color(0.16, 0.19, 0.34), "cuero": Color(0.40, 0.24, 0.15),
}
const DE_CANTO := Transform3D(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3.ZERO)    ## placas del fusil: silueta (alto, largo) y grosor de lado a lado

static var _sable: ArrayMesh
static var _fusil: ArrayMesh
static var _cerrojo: ArrayMesh
static var _fogonazo: ArrayMesh
static var _pintura: ShaderMaterial
static var _fuego: ShaderMaterial


static func pintura() -> ShaderMaterial:
	if _pintura == null:
		var n := COLORES.size()
		var im := Image.create(n * 4, 4, false, Image.FORMAT_RGB8)
		for i in n:
			im.fill_rect(Rect2i(i * 4, 0, 4, 4), COLORES.values()[i])
		_pintura = Aspecto.liso(Color.WHITE, 0.0)
		_pintura.set_shader_parameter("textura", ImageTexture.create_from_image(im))
		_pintura.set_shader_parameter("metal", 0.45)
		var borde := ShaderMaterial.new()
		borde.shader = load("res://sombreadores/forja_tinta.gdshader")
		borde.set_shader_parameter("grosor", 0.0030)
		_pintura.next_pass = borde
	return _pintura


static func fuego() -> ShaderMaterial:
	if _fuego == null:
		_fuego = Aspecto.liso(Color(1.0, 0.80, 0.26), 0.009)
		_fuego.set_shader_parameter("color_sombra", Color(1.0, 0.72, 0.52))
	return _fuego


static func _nodo(malla: Mesh, pintura_: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = pintura_      # y no por superficie: Pendulo tine las de la superficie, y esta es de todos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 0.4
	return m


static func sable() -> MeshInstance3D:
	if _sable == null:
		_sable = _una(_forja_sable())
	return _nodo(_sable, pintura())


## Con el cerrojo aparte ("Cerrojo", que gira y corre por el anima) y el fogonazo escondido en la boca ("Fogonazo")
static func fusil() -> MeshInstance3D:
	if _fusil == null:
		_fusil = _una(_forja_fusil())
		_cerrojo = _una(_forja_cerrojo())
		_fogonazo = _forja_fogonazo()
	var f := _nodo(_fusil, pintura())
	var c := _nodo(_cerrojo, pintura())
	c.name = "Cerrojo"
	c.position = Vector3(0.0, CERROJO, ANIMA)
	f.add_child(c)
	var g := _nodo(_fogonazo, fuego())
	g.name = "Fogonazo"
	g.position = Vector3(0.0, BOCA + 0.02, ANIMA)
	g.visible = false
	f.add_child(g)
	return f


## Todas las capas de la pieza en una sola superficie: el color de cada metal es una casilla de la paleta
static func _una(f: Forjado) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedFloat32Array()
	var uv := PackedVector2Array()
	for metal: String in f._capas:
		var capa: Array = f._capas[metal]
		var u := Vector2((COLORES.keys().find(metal) + 0.5) / COLORES.size(), 0.5)
		v.append_array(capa[0])
		n.append_array(capa[1])
		c.append_array(capa[2])
		for i in capa[0].size():
			uv.append(u)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_CUSTOM0] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


# ---------------------------------------------------------------- sable

## Eje de la hoja a esa parte de su largo: sale recta y la punta cae hacia el lomo
static func _eje(u: float) -> float:
	return 0.050 * u - 0.118 * u * u


static func _tira(de: float, a: float, izquierda: Callable, derecha: Callable, pasos := 10) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in pasos + 1:
		var u := lerpf(de, a, float(i) / pasos)
		p.append(Vector2(derecha.call(u), GUARDA + HOJA * u))
	for i in range(pasos, -1, -1):
		var u := lerpf(de, a, float(i) / pasos)
		p.append(Vector2(izquierda.call(u), GUARDA + HOJA * u))
	return p


static func _forja_sable() -> Forjado:
	var f := Forjado.new()
	# la hoja: ancha, con el filo en la curva de fuera y la punta tajada hacia el lomo
	var ancho := func(u: float) -> float: return 0.0235 - 0.004 * u
	var hoja := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		hoja.append(Vector2(_eje(u * 0.97) + ancho.call(u) * (1.0 if u < 0.80 else sqrt(maxf(0.0, 1.0 - pow((u - 0.80) / 0.20, 2.0))) * 1.0), GUARDA + HOJA * u))
	for i in range(10, -1, -1):
		var u := i / 10.0 * 0.86
		hoja.append(Vector2(_eje(u * 0.97) - ancho.call(u), GUARDA + HOJA * u))
	f.placa("hoja", hoja, 0.013, Transform3D(), 0.0105, 0.0012, "filo")
	f.placa("canal", _tira(0.05, 0.70, func(u: float) -> float: return _eje(u) - 0.0125, func(u: float) -> float: return _eje(u) - 0.0040), 0.0142, Transform3D(), 0.0008)
	# el puno, con sus vueltas de alambre, y el pomo
	f.torno("puno", PackedVector2Array([Vector2(0.0, -0.066), Vector2(0.0150, -0.066), Vector2(0.0175, -0.030), Vector2(0.0160, 0.010), Vector2(0.0170, 0.050), Vector2(0.0, 0.052)]), Transform3D(), 10)
	f.torno("laton", PackedVector2Array([Vector2(0.0, -0.098), Vector2(0.012, -0.096), Vector2(0.0205, -0.084), Vector2(0.0205, -0.074), Vector2(0.0135, -0.064), Vector2(0.0, -0.063)]), Transform3D(), 12)
	# la cazoleta: un cuenco de laton que tapa los nudillos, mas ancho por el lado del filo
	f.torno("laton", PackedVector2Array([Vector2(0.0, 0.062), Vector2(0.044, 0.054), Vector2(0.058, 0.040), Vector2(0.065, 0.024), Vector2(0.072, 0.024), Vector2(0.070, 0.036), Vector2(0.056, 0.060), Vector2(0.030, 0.072), Vector2(0.0, 0.074)]),
		Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.82)), Vector3(0.012, 0.0, 0.0)), 16)
	# el guardamano: un arco de la cazoleta al pomo
	var arco := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 11:
		var g := lerpf(-1.42, 0.62, i / 10.0)
		arco.append(Vector2(0.004 + cos(g) * 0.082, -0.014 + sin(g) * 0.078))
		dentro.insert(0, Vector2(0.004 + cos(g) * 0.069, -0.014 + sin(g) * 0.066))
	f.placa("laton", arco + dentro, 0.020, Transform3D(), 0.004)
	# y el gavilan, corto, por el lado del lomo
	f.caja("laton_osc", Vector3(0.046, 0.013, 0.018), Forjado.en(Vector3(-0.060, 0.056, 0.0), Vector3(0, 0, 14)), 0.005)
	f.torno("laton", PackedVector2Array([Vector2(0.0, -0.011), Vector2(0.0105, -0.005), Vector2(0.0105, 0.005), Vector2(0.0, 0.011)]), Transform3D(Basis(), Vector3(-0.086, 0.050, 0.0)), 8)
	return f


# ---------------------------------------------------------------- fusil

static func _forja_fusil() -> Forjado:
	var f := Forjado.new()
	# la caja de madera, de la cantonera a la abrazadera de delante: silueta (alto, largo)
	var caja := PackedVector2Array([Vector2(0.002, -0.264), Vector2(0.011, -0.150), Vector2(0.007, -0.080), Vector2(0.004, -0.040), Vector2(0.012, -0.004), Vector2(0.022, 0.024), Vector2(0.027, 0.060), Vector2(0.028, 0.300), Vector2(0.027, 0.530),
		Vector2(0.012, 0.545), Vector2(-0.001, 0.530), Vector2(-0.008, 0.380), Vector2(-0.017, 0.240), Vector2(-0.024, 0.160), Vector2(-0.026, 0.040), Vector2(-0.030, 0.000), Vector2(-0.046, -0.022), Vector2(-0.044, -0.050), Vector2(-0.056, -0.110), Vector2(-0.108, -0.250), Vector2(-0.104, -0.264)])
	f.placa("madera", caja, 0.042, DE_CANTO, 0.011)
	# cantonera de laton y guardamanos de madera por encima del canon
	f.placa("laton", PackedVector2Array([Vector2(0.006, -0.282), Vector2(0.006, -0.262), Vector2(-0.110, -0.262), Vector2(-0.112, -0.282)]), 0.046, DE_CANTO, 0.005)
	var tubo := func(metal: String, r: float, de: float, a: float, alto := ANIMA, lados := 12) -> void:
		f.torno(metal, PackedVector2Array([Vector2(0.0, de), Vector2(r, de), Vector2(r, a), Vector2(0.0, a)]), Transform3D(Basis(), Vector3(0, 0, alto)), lados)
	tubo.call("madera_osc", 0.0205, 0.195, 0.440)
	# canon, cajon de mecanismos y su anillo
	tubo.call("pavon", 0.0128, 0.150, BOCA)
	tubo.call("pavon", 0.0205, 0.118, 0.196)
	tubo.call("acero", 0.0165, BOCA - 0.030, BOCA + 0.002)
	f.caja("pavon", Vector3(0.036, 0.150, 0.020), Forjado.en(Vector3(0, 0.060, 0.020)), 0.006)
	# abrazaderas: dos anillos que cogen la caja y el canon
	for y: float in [0.300, 0.505]:
		f.torno("acero", PackedVector2Array([Vector2(0.0, y - 0.011), Vector2(0.027, y - 0.011), Vector2(0.027, y + 0.011), Vector2(0.0, y + 0.011)]), Transform3D(Basis.from_scale(Vector3(0.98, 1.0, 1.06)), Vector3(0, 0, 0.018 if y > 0.4 else 0.014)), 12)
	# alza, punto de mira con sus orejas, deposito y guardamonte con su gatillo
	f.caja("pavon", Vector3(0.020, 0.052, 0.014), Forjado.en(Vector3(0, 0.222, 0.053), Vector3(-7, 0, 0)), 0.004)
	f.placa("pavon", PackedVector2Array([Vector2(0.036, 0.655), Vector2(0.066, 0.668), Vector2(0.066, 0.678), Vector2(0.036, 0.690)]), 0.010, DE_CANTO, 0.002)
	f.caja("acero", Vector3(0.030, 0.088, 0.016), Forjado.en(Vector3(0, 0.104, -0.030)), 0.005)
	var arco := PackedVector2Array()
	var dentro := PackedVector2Array()
	for i in 10:
		var g := PI * i / 9.0
		arco.append(Vector2(-0.022 - sin(g) * 0.036, 0.034 - cos(g) * 0.036))
		dentro.insert(0, Vector2(-0.022 - sin(g) * 0.027, 0.034 - cos(g) * 0.027))
	f.placa("acero", arco + dentro, 0.014, DE_CANTO, 0.003)
	f.caja("pulido", Vector3(0.007, 0.007, 0.026), Forjado.en(Vector3(0, 0.030, -0.038), Vector3(-16, 0, 0)), 0.002)
	# la correa, con su panza, de la culata a la abrazadera
	var fuera := PackedVector2Array()
	var cerca := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		var p := Vector2(lerpf(-0.092, -0.016, u) - 0.070 * sin(PI * u) * (1.0 - 0.25 * u), lerpf(-0.205, 0.300, u))
		fuera.append(p + Vector2(-0.004, 0.0))
		cerca.insert(0, p + Vector2(0.004, 0.0))
	f.placa("cuero", fuera + cerca, 0.024, DE_CANTO, 0.002)
	return f


## Origen en el eje del anima. Descansa con la palanca hacia la derecha y abajo
static func _forja_cerrojo() -> Forjado:
	var f := Forjado.new()
	f.torno("pulido", PackedVector2Array([Vector2(0.0, -0.066), Vector2(0.0110, -0.063), Vector2(0.0125, -0.050), Vector2(0.0085, -0.046), Vector2(0.0085, -0.030), Vector2(0.0140, -0.028), Vector2(0.0140, 0.062), Vector2(0.0, 0.062)]), Transform3D(), 12)
	var d := Vector3(cos(CAE), 0.0, -sin(CAE))
	var eje := Basis(d.cross(Vector3.UP).normalized(), d, Vector3.UP).orthonormalized()     # el eje Y del torno, a lo largo de la palanca
	eje = Basis(Quaternion(Vector3.UP, d))
	f.torno("pulido", PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.0062, 0.004), Vector2(0.0052, PALANCA - 0.008), Vector2(0.0, PALANCA - 0.008)]), Transform3D(eje, Vector3.ZERO), 8)
	f.torno("pulido", PackedVector2Array([Vector2(0.0, PALANCA - 0.013), Vector2(0.0085, PALANCA - 0.010), Vector2(0.0125, PALANCA), Vector2(0.0085, PALANCA + 0.010), Vector2(0.0, PALANCA + 0.013)]), Transform3D(eje, Vector3.ZERO), 10)
	return f


## Una estrella de puntas largas hacia delante. +Y sale por la boca
static func _forja_fogonazo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puntas := [[Vector3(0, 1, 0), 0.34, 0.045]]
	for k in 7:
		var a := TAU * k / 7.0
		puntas.append([Vector3(cos(a), 0.55 if k % 2 == 0 else 0.15, sin(a)).normalized(), 0.19 if k % 2 == 0 else 0.13, 0.030])
	for p: Array in puntas:
		var d: Vector3 = p[0]
		var x := d.cross(Vector3(0.31, 0.2, 0.93)).normalized() * float(p[2])
		for k in 5:
			var a := x.rotated(d, TAU * k / 5.0)
			var b := x.rotated(d, TAU * (k + 1) / 5.0)
			for q: Array in [[a - d * 0.02, a], [d * float(p[1]), d], [b - d * 0.02, b]]:
				st.set_normal((q[1] as Vector3).normalized())
				st.set_uv(Vector2.ZERO)
				st.add_vertex(q[0])
	return st.commit()
