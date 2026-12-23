class_name EclipseRayos
extends MultiMeshInstance3D
## Todas las lanzas de luz de Eclipse en una sola llamada de dibujo. Se crea sola y se borra sola al rato de no usarse.
## EclipseRayos.de(mundo).rayo(desde, hasta, ancho)

const CABEN := 20
const DURA := 0.30
const TRAMOS := [0.0, 0.018, 0.07, 0.30, 0.60, 0.90, 1.0]     ## puntos del huso, de la mano a la punta
const LADOS := 22                                             ## de los anillos
const PUNTAS := 20                                            ## vertices del sol, los mismos que en el sombreador

static var _malla: ArrayMesh
static var _pintura: ShaderMaterial
static var _reloj := 0.0
static var _vivo: EclipseRayos

var _muere := PackedFloat64Array()     ## cuando acaba el de cada hueco
var _hasta := 0.0


static func de(mundo: Node) -> EclipseRayos:
	if not is_instance_valid(_vivo) or _vivo.is_queued_for_deletion() or _vivo.get_parent() != mundo:
		_vivo = _hazlo()
		mundo.add_child(_vivo)
	return _vivo


static func _hazlo() -> EclipseRayos:
	if _malla == null:
		_malla = _teje()
		_pintura = ShaderMaterial.new()
		_pintura.shader = load("res://sombreadores/eclipse_rayo.gdshader")
		_pintura.render_priority = 3
	var r := EclipseRayos.new()
	r.multimesh = MultiMesh.new()
	r.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	r.multimesh.use_custom_data = true
	r.multimesh.mesh = _malla
	r.multimesh.instance_count = CABEN
	r.multimesh.visible_instance_count = 0
	r._muere.resize(CABEN)
	r._muere.fill(-1.0)
	r.material_override = _pintura
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # los coloca el sombreador
	r._hasta = _reloj
	return r


## Copia quieta y diminuta, para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	var r := _hazlo()
	padre.add_child(r)
	r.set_process(false)
	r.rayo(Vector3.ZERO, Vector3(0.3, 0.3, 0.0), 0.1, 0.0, 0.1, 999.0, 0.0, -0.05)


## gruesa: 1 = centro negro; 2 = el sol es una estrella de cuatro puntas. sol: radio del estallido del final. disco: el de la mano. Devuelve su numero, para `ajusta`
func rayo(a: Vector3, b: Vector3, ancho := 0.34, gruesa := 0.0, sol := 0.45, dura := DURA, disco := 0.0, tarda := 0.0, anillos := 1.0) -> int:
	# el primer hueco libre, para que solo se dibujen los que hay; si no queda ninguno, el que antes acabe
	var i := 0
	for k in CABEN:
		if _muere[k] <= _reloj:
			i = k
			break
		if _muere[k] < _muere[i]:
			i = k
	_muere[i] = _reloj + tarda + dura
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	multimesh.set_instance_transform(i, Transform3D(Basis(b - a, Vector3(ancho, gruesa, sol), Vector3(disco, anillos, 0.0)), a))
	multimesh.set_instance_custom_data(i, Color(_reloj + tarda, dura, randf(), 0.0))
	_hasta = maxf(_hasta, _reloj + tarda + dura)
	visible = true
	return i


## Solo el sol de un impacto
func destello(donde: Vector3, radio: float, dura := 0.26) -> void:
	rayo(donde, donde, 0.0, 0.0, radio, dura)


## El diamante: una estrella de cuatro puntas
func diamante(donde: Vector3, radio: float, dura := 0.4) -> int:
	return rayo(donde, donde, 0.0, 2.0, radio, dura)


## Mueve los extremos de uno que sigue vivo: la mano no se esta quieta
func ajusta(i: int, a: Vector3, b: Vector3) -> void:
	var t := multimesh.get_instance_transform(i)
	multimesh.set_instance_transform(i, Transform3D(Basis(b - a, t.basis.y, t.basis.z), a))


func _process(dt: float) -> void:
	_reloj += dt
	_pintura.set_shader_parameter("reloj", _reloj)
	visible = _reloj <= _hasta
	var n := multimesh.visible_instance_count
	while n > 0 and _muere[n - 1] < _reloj:
		n -= 1
	multimesh.visible_instance_count = n
	if _reloj > _hasta + 2.0:
		queue_free()


## Primero los anillos, luego el huso, el disco y el sol: cada cosa tapa a la anterior
static func _teje() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedInt32Array()
	var pon := func(x: float, y: float, capa: int, parte: int) -> void:
		v.append(Vector3(x, y, 0.0))
		uv.append(Vector2(x, y))
		uv2.append(Vector2(capa, parte))
	for parte in [3, 2, 1]:
		for capa in [0, 2]:
			for k in LADOS + 1:
				pon.call(TAU * k / LADOS, -1.0, capa, parte)
				pon.call(TAU * k / LADOS, 1.0, capa, parte)
				if k > 0:
					var i := v.size() - 4
					c.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
	for capa in 4:
		for k in TRAMOS.size():
			pon.call(TRAMOS[k], -1.0, capa, 0)
			pon.call(TRAMOS[k], 1.0, capa, 0)
			if k > 0:
				var i := v.size() - 4
				c.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
	for par: Array in [[5, [0, 2, 3], LADOS], [4, [0, 1, 2, 3], PUNTAS]]:
		for capa: int in par[1]:
			var centro := v.size()
			pon.call(0.0, 0.0, capa, par[0])
			for k: int in par[2]:
				pon.call(float(k) if par[0] == 4 else TAU * k / float(par[2]), 1.0, capa, par[0])
				c.append_array([centro, centro + 1 + k, centro + 1 + (k + 1) % int(par[2])])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
