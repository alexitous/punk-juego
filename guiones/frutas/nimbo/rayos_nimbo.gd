class_name RayosNimbo
extends MultiMeshInstance3D
## Todos los rayos de la fruta Nimbo en una sola llamada de dibujo: zigzags planos con borde de tinta que miran a la camara,
## cambian de forma tres veces y se apagan. Se crea solo y se borra solo al rato de no usarse.
## RayosNimbo.de(mundo).rayo(desde, hasta, ancho)

const CABEN := 24
const DURA := 0.16
const CALAMBRE := 0.10        ## cada cuanto le salta una chispa a un aturdido
const AMARILLO := Color(1.0, 0.80, 0.16)
const COBALTO := Color(0.16, 0.34, 0.86)
const NUDOS := 9              ## los mismos que en el sombreador
const PUNTAS := 16

static var _malla: ArrayMesh
static var _pintura: ShaderMaterial
static var _reloj := 0.0
static var _vivo: RayosNimbo

var _muere := PackedFloat64Array()     ## cuando acaba el de cada hueco
var _hasta := 0.0
var _presas: Array[Dictionary] = []    ## aturdidos: quien, hasta cuando y cuando le toca la siguiente chispa


static func de(mundo: Node) -> RayosNimbo:
	if not is_instance_valid(_vivo) or _vivo.is_queued_for_deletion() or _vivo.get_parent() != mundo:
		_vivo = _hazlo()
		mundo.add_child(_vivo)
	return _vivo


static func _hazlo() -> RayosNimbo:
	if _malla == null:
		_malla = _teje()
		_pintura = ShaderMaterial.new()
		_pintura.shader = load("res://sombreadores/nimbo_rayo.gdshader")
	var r := RayosNimbo.new()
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
	r.rayo(Vector3.ZERO, Vector3(0.3, 0.3, 0.0), 0.1, 0.0, 0.1, 999.0, -0.05)


## fuerte: 1 = azul cobalto con el centro amarillo. estrella: radio del fogonazo del final. Devuelve su numero, para `ajusta`
func rayo(a: Vector3, b: Vector3, ancho := 0.15, fuerte := 0.0, estrella := 0.30, dura := DURA, tarda := 0.0) -> int:
	# el primer hueco libre, para que solo se dibujen los que hay; si no queda ninguno, el que antes acabe
	var i := 0
	while i < CABEN and _muere[i] > _reloj:
		i += 1
	if i == CABEN:
		i = 0
		for k in CABEN:
			if _muere[k] < _muere[i]:
				i = k
	_muere[i] = _reloj + tarda + dura
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	multimesh.set_instance_transform(i, Transform3D(Basis(b - a, Vector3(ancho, fuerte, estrella), Vector3.BACK), a))
	multimesh.set_instance_custom_data(i, Color(_reloj + tarda, dura, randf(), 0.0))
	_hasta = maxf(_hasta, _reloj + tarda + dura)
	visible = true
	return i


## Mueve los extremos de un rayo que sigue vivo: la mano y el blanco no se estan quietos
func ajusta(i: int, a: Vector3, b: Vector3) -> void:
	var t := multimesh.get_instance_transform(i)
	multimesh.set_instance_transform(i, Transform3D(Basis(b - a, t.basis.y, t.basis.z), a))


## Le corren chispas por el cuerpo mientras dure el aturdimiento
func calambre(quien: Luchador, dura: float) -> void:
	for p in _presas:
		if p["quien"] == quien:
			p["hasta"] = maxf(p["hasta"], _reloj + dura)
			return
	_presas.append({"quien": quien, "hasta": _reloj + dura, "toca": _reloj + 0.12})


func _process(dt: float) -> void:
	_reloj += dt
	_pintura.set_shader_parameter("reloj", _reloj)
	for k in range(_presas.size() - 1, -1, -1):
		var p := _presas[k]
		if not is_instance_valid(p["quien"]) or _reloj > p["hasta"]:
			_presas.remove_at(k)
		elif _reloj >= p["toca"]:
			p["toca"] = _reloj + CALAMBRE
			var e: Luchador = p["quien"]
			var g := randf() * TAU
			var h := randf_range(0.25, 0.62) * e.alto
			var a := e.global_position + Vector3(cos(g) * e.radio * 1.25, h, sin(g) * e.radio * 1.25)
			g += randf_range(0.7, 1.5) * (1.0 if randf() < 0.5 else -1.0)
			rayo(a, e.global_position + Vector3(cos(g) * e.radio * 1.25, h + randf_range(0.25, 0.6), sin(g) * e.radio * 1.25), 0.075, 0.0, 0.0, 0.13)
	visible = _reloj <= _hasta
	var n := multimesh.visible_instance_count
	while n > 0 and _muere[n - 1] < _reloj:
		n -= 1
	multimesh.visible_instance_count = n
	if _reloj > _hasta + 2.0 and _presas.is_empty():
		queue_free()


## Tres capas (tinta, cuerpo y luz) de tronco, dos ramas y estrella
static func _teje() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedInt32Array()
	for capa in 3:
		for tira in 3:
			var n := NUDOS if tira == 0 else 2
			for k in n + 1:
				for lado: float in [-1.0, 1.0]:
					v.append(Vector3(k, lado, 0.0))
					uv.append(Vector2(k, lado))
					uv2.append(Vector2(capa, tira))
				if k > 0:
					var i := v.size() - 4
					c.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
		var centro := v.size()
		v.append(Vector3.ZERO)
		uv.append(Vector2.ZERO)
		uv2.append(Vector2(capa, 3))
		for k in PUNTAS:
			v.append(Vector3(k, 1.0, 1.0))
			uv.append(Vector2(k, 1.0))
			uv2.append(Vector2(capa, 3))
			c.append_array([centro, centro + 1 + k, centro + 1 + (k + 1) % PUNTAS])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
