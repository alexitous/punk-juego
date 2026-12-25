class_name Montones
extends MultiMeshInstance3D
## Los escombros de todo lo que se cae solo (Derrumbes): una malla pequena, Monton, repetida por el solar de cada casa con los colores de su pared y de su tejado. Un solo
## dibujo para la isla entera, y ninguno si no falta nada. Solo van los de las que se verian desde la camara (Escenario._mira), los mas cercanos primero.
## Cuando salen y cuando se van lo dice el sombreador (monton.gdshader) con lo mismo que mueve las piezas: que le ha pasado a su objeto.

const CABEN := 260            ## a la vez
const NUMEROS := 20           ## por monton: doce de sitio, cuatro de color y cuatro mas
const SOBRA := 1.12           ## lo que se pisan unos a otros

static var _malla: ArrayMesh

var _pintura := ShaderMaterial.new()
var _suyos := {}              ## casa -> los numeros de todos los suyos, seguidos


func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = malla()
	multimesh.instance_count = CABEN
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-500.0, -5.0, -500.0), Vector3(1000.0, 20.0, 1000.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pintura.shader = load("res://sombreadores/monton.gdshader")
	material_override = _pintura
	visible = false


## La pintura es solo suya: hay que soltarla antes que el nodo, o el motor protesta
func _exit_tree() -> void:
	material_override = null


static func malla() -> ArrayMesh:
	if _malla != null:
		return _malla
	var n := Monton.CAMPOS
	var v := Destrozos._crudo(Monton.V, Monton.VERTICES * n * 4).to_float32_array()
	var sitio := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var uno := PackedFloat32Array()
	var dos := PackedFloat32Array()
	for i in Monton.VERTICES:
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
	a[Mesh.ARRAY_INDEX] = Destrozos._crudo(Monton.I, Monton.INDICES * 4).to_int32_array()
	_malla = ArrayMesh.new()
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return _malla


## Su material, con lo pintado y la luz de la isla. Lo demas se lo pone Destrozos.prepara
func pintura(casa: Escenario) -> ShaderMaterial:
	_pintura.set_shader_parameter("capas", casa._capas())
	casa._de_isla(_pintura)
	return _pintura


## Los de esa casa, ya repartidos: que no haya que hacerlo al mirar
func prepara(c: Derrumbes.Casa) -> void:
	if not _suyos.has(c):
		_suyos[c] = reparte(c)


## Estos son los que se ven. Si no caben todos, los de mas cerca. Devuelve los triangulos que cuestan
func pinta(cuales: Array, ojo: Vector2) -> int:
	var n := 0
	for c: Derrumbes.Casa in cuales:
		prepara(c)
		n += _suyos[c].size() / NUMEROS
	if n > CABEN:
		var orden := PackedInt64Array()
		for k in cuales.size():
			orden.append(roundi((cuales[k] as Derrumbes.Casa).falta(ojo) * 100.0) << 16 | k)
		orden.sort()
		cuales = Array(orden).map(func(k: int) -> Derrumbes.Casa: return cuales[k & 0xffff])
		n = CABEN
	visible = n > 0
	multimesh.visible_instance_count = n
	if n == 0:
		return 0
	var l := PackedFloat32Array()
	for c: Derrumbes.Casa in cuales:
		l.append_array(_suyos[c])
		if l.size() >= CABEN * NUMEROS:
			break
	l.resize(CABEN * NUMEROS)
	multimesh.buffer = l
	return n * Monton.INDICES / 3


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
	m.multimesh.visible_instance_count = 1
	m.visible = true
	return m
