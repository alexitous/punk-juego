class_name Montones
extends MultiMeshInstance3D
## Los escombros de todo lo que se cae solo (Derrumbes): una malla pequena, Monton, repetida por el solar de cada casa con los colores de su pared y de su tejado. Un solo
## dibujo para la isla entera, y ninguno si no falta nada. Solo van los de las que se verian desde la camara (Escenario._mira), los mas cercanos primero.
## Cuando salen y cuando se van lo dice el sombreador (monton.gdshader) con lo mismo que mueve las piezas: que le ha pasado a su objeto.

const CABEN := 90             ## a la vez, de los buenos...
const CERCA := 20.0           ## ...que son los de las casas a menos de estos metros. De mas lejos, o si ya no cabe mas en lo que se dibuja, otros mas sencillos...
const LEJOS := 48.0           ## ...y desde aqui, uno por casa
const CABEN_LEJOS := 420
const CABEN_CASAS := 110      ## casas en sencillo: las que se ven por un hueco y ya no caben
const EN_PIE := 100.0         ## en el ultimo numero: no son escombros, estan ahi siempre
const NUMEROS := 20           ## por monton: doce de sitio, cuatro de color y cuatro mas
const SOBRA := 1.12           ## lo que se pisan unos a otros

static var _malla: ArrayMesh
static var _malla_lejos: ArrayMesh
static var _malla_casa: ArrayMesh

var _pintura := ShaderMaterial.new()
var _lejos := MultiMeshInstance3D.new()
var _casas := MultiMeshInstance3D.new()
var _bulto := {}              ## casa -> los numeros del que se ve de lejos
var _suyos := {}              ## casa -> los numeros de todos los suyos, seguidos


func _init() -> void:
	_pintura.shader = load("res://sombreadores/monton.gdshader")
	_haz(self, malla(), CABEN)
	_haz(_lejos, malla_de_lejos(), CABEN_LEJOS)
	_haz(_casas, malla_de_casa(), CABEN_CASAS)
	add_child(_lejos)
	add_child(_casas)


func _haz(m: MultiMeshInstance3D, que: ArrayMesh, caben: int) -> void:
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = que
	m.multimesh.instance_count = caben
	m.multimesh.visible_instance_count = 0
	m.custom_aabb = AABB(Vector3(-500.0, -5.0, -500.0), Vector3(1000.0, 20.0, 1000.0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.material_override = _pintura
	m.visible = false


## La pintura es solo suya: hay que soltarla antes que el nodo, o el motor protesta
func _exit_tree() -> void:
	material_override = null
	_lejos.material_override = null
	_casas.material_override = null


static func malla() -> ArrayMesh:
	if _malla == null:
		_malla = _monta(Monton.V, Monton.VERTICES, Monton.I, Monton.INDICES)
	return _malla


static func malla_de_lejos() -> ArrayMesh:
	if _malla_lejos == null:
		_malla_lejos = _monta(Monton.V_LEJOS, Monton.VERTICES_LEJOS, Monton.I_LEJOS, Monton.INDICES_LEJOS)
	return _malla_lejos


static func malla_de_casa() -> ArrayMesh:
	if _malla_casa == null:
		_malla_casa = _monta(Monton.V_CASA, Monton.VERTICES_CASA, Monton.I_CASA, Monton.INDICES_CASA)
	return _malla_casa


static func _monta(que: String, vertices: int, orden: String, indices: int) -> ArrayMesh:
	var n := Monton.CAMPOS
	var v := Destrozos._crudo(que, vertices * n * 4).to_float32_array()
	var sitio := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uno := PackedFloat32Array()
	var dos := PackedFloat32Array()
	for i in vertices:
		var k := i * n
		sitio.append(Vector3(v[k], v[k + 1], v[k + 2]))
		normal.append(Vector3(v[k + 3], v[k + 4], v[k + 5]))
		uv.append(Vector2(v[k + 6], v[k + 7]))
		uno.append_array(PackedFloat32Array([v[k + 13], v[k + 14], v[k + 15], v[k + 16]]))
		dos.append_array(PackedFloat32Array([v[k + 10], v[k + 11], v[k + 12], v[k + 8] * 2.0 + v[k + 9]]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = sitio
	a[Mesh.ARRAY_NORMAL] = normal
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = uno
	a[Mesh.ARRAY_CUSTOM1] = dos
	a[Mesh.ARRAY_INDEX] = Destrozos._crudo(orden, indices * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return m


## Su material, con lo pintado y la luz de la isla. Lo demas se lo pone Destrozos.prepara
func pintura(casa: Escenario) -> ShaderMaterial:
	_pintura.set_shader_parameter("capas", casa._capas())
	casa._de_isla(_pintura)
	return _pintura


## Los de esa casa, ya repartidos: que no haya que hacerlo al mirar
func prepara(c: Derrumbes.Casa) -> void:
	if _suyos.has(c):
		return
	_suyos[c] = reparte(c)
	var col: Array = c.ficha["col"]
	var b := Basis(Vector3.UP, atan2(c.sa, c.ca)) * Basis.from_scale(Vector3(c.medio.x * 2.0 / Monton.LADO, 1.45 if c.cierra else clampf(0.35 + minf(c.medio.x, c.medio.y) * 0.22, 0.4, 1.3), c.medio.y * 2.0 / Monton.LADO))
	var p := c.centro()
	_bulto[c] = PackedFloat32Array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, 0.0, b.x.z, b.y.z, b.z.z, p.z, col[0], col[1], col[2], int(c.ficha["capa"]) + 16 * (c.o % 128), col[3], col[4], col[5], c.o / 128])


## Estos son los que se verian; de ellos se dibujan los que entran en la camara: los de cerca, buenos y sin pasar de esos triangulos. Devuelve los que cuestan todos
func pinta(cuales: Array, ojo: Vector2, casa: Escenario, caben: int) -> int:
	var orden := PackedInt64Array()
	for k in cuales.size():
		var c: Derrumbes.Casa = cuales[k]
		if c.choque >= 0 and casa.entra(c.cajon):
			orden.append(roundi(c.falta(ojo) * 100.0) << 16 | k)
	orden.sort()
	var cerca := PackedFloat32Array()
	var lejos := PackedFloat32Array()
	for k in orden:
		var c: Derrumbes.Casa = cuales[k & 0xffff]
		prepara(c)
		var suyos: PackedFloat32Array = _suyos[c]
		var n := cerca.size() + suyos.size()
		if (k >> 16) < CERCA * 100.0 and n <= CABEN * NUMEROS and n / NUMEROS * Monton.INDICES / 3 <= caben:
			cerca.append_array(suyos)
		elif (k >> 16) < LEJOS * 100.0 and lejos.size() + suyos.size() < (CABEN_LEJOS - 120) * NUMEROS:
			lejos.append_array(suyos)
		else:
			lejos.append_array(_bulto[c])
	_pon(self, cerca, CABEN)
	_pon(_lejos, lejos, CABEN_LEJOS)
	visible = not orden.is_empty()      # con el se apagan los otros dos
	return (cerca.size() * Monton.INDICES + lejos.size() * Monton.INDICES_LEJOS) / NUMEROS / 3


## Casas que siguen en pie y se ven por un hueco, pero ya no caben: un bulto de su tamano y sus colores, con ventanas. Va un poco por dentro, que puede que se vea a la vez parte de la de verdad
func pon_casas(cuales: Array[Derrumbes.Casa]) -> void:
	var l := PackedFloat32Array()
	for c in cuales:
		var col: Array = c.ficha["col"]
		var p := c.centro()
		var alto := minf(float(c.ficha["cumbre"]), c.alto * 1.35)
		l.append_array(PackedFloat32Array([c.ca * c.medio.x * 0.96, 0.0, c.sa * c.medio.y * 0.96, p.x, 0.0, alto, 0.0, 0.0, -c.sa * c.medio.x * 0.96, 0.0, c.ca * c.medio.y * 0.96, p.z,
			col[0], col[1], col[2], int(c.ficha["capa"]), col[3], col[4], col[5], EN_PIE]))
	_pon(_casas, l, CABEN_CASAS)


static func _pon(m: MultiMeshInstance3D, l: PackedFloat32Array, caben: int) -> void:
	var n := mini(l.size() / NUMEROS, caben)
	m.visible = n > 0
	m.multimesh.visible_instance_count = n
	if n > 0:
		l.resize(caben * NUMEROS)
		m.multimesh.buffer = l


## Los de una casa. Lo mismo que `reparte_montones` en edificios.py, salvo el azar
static func reparte(c: Derrumbes.Casa) -> PackedFloat32Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = c.o * 7 + 1
	var nx := maxi(1, roundi(c.medio.x * 2.0 / Monton.LADO))
	var nz := maxi(1, roundi(c.medio.y * 2.0 / Monton.LADO))
	var menor := minf(c.medio.x, c.medio.y)
	var giro := atan2(c.sa, c.ca)
	var ancho := Vector2(c.medio.x * 2.0 / nx, c.medio.y * 2.0 / nz) / Monton.LADO * (SOBRA if not c.redonda else 1.0)
	var col: Array = c.ficha["col"]
	var l := PackedFloat32Array()
	for i in nx:
		for j in nz:
			var u := c.medio.x * (2.0 * (i + 0.5) / nx - 1.0)
			var w := c.medio.y * (2.0 * (j + 0.5) / nz - 1.0)
			var alto := minf(0.6, 0.25 + menor * 0.4)
			if c.cierra:
				alto = azar.randf_range(1.25, 1.55)
			elif menor > 2.3 and absf(u) < c.medio.x * 0.5 and absf(w) < c.medio.y * 0.5:
				alto = azar.randf_range(0.85, 1.1) * clampf(sqrt(c.alto / 5.0), 1.0, 1.6)      # cuanto mas alta era, mas monton
			elif menor > 1.2:
				alto = azar.randf_range(0.34, 0.5) * clampf(c.alto / 4.0, 1.0, 2.2)
			var q := azar.randi() % 4
			var b := Basis(Vector3.UP, giro + q * PI * 0.5) * Basis.from_scale(Vector3(maxf(ancho.x if q % 2 == 0 else ancho.y, 0.2), alto, maxf(ancho.y if q % 2 == 0 else ancho.x, 0.2)))
			var p := c.en(u, w)
			l.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, 0.0, b.x.z, b.y.z, b.z.z, p.z,
				col[0], col[1], col[2], int(c.ficha["capa"]) + 16 * (c.o % 128), col[3], col[4], col[5], c.o / 128]))
	return l


## Uno suelto, para que el sombreador se prepare durante la carga
static func muestra() -> Montones:
	var m := Montones.new()
	m._pintura.set_shader_parameter("capas", load(IslaDatos.COMUN + "capas.png"))
	m.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	m._lejos.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	m.multimesh.visible_instance_count = 1
	m._lejos.multimesh.visible_instance_count = 1
	m._casas.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	m._casas.multimesh.visible_instance_count = 1
	m.visible = true
	m._lejos.visible = true
	m._casas.visible = true
	return m
