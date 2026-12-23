class_name TintaSalpica
extends MeshInstance3D
## Salpicadura de gotas grandes que vuelan, caen y se secan en el suelo. Una sola malla: el vuelo lo hace el sombreador.

const GOTAS := 20

static var _malla: ArrayMesh

var dura := 0.7
var _t := 0.0
var _material: ShaderMaterial


## fuerza: m/s de las mas rapidas; talla: tamano de las gotas; abre: 0 todas hacia `hacia`, 1 en abanico; cuantas: parte de las 20
static func lanza(padre: Node, punto: Vector3, hacia: Vector3, fuerza := 4.0, talla := 1.0, abre := 0.8, cuantas := 1.0, dura_ := 0.75) -> void:
	var s := _hazlo()
	s.dura = dura_
	s._material.set_shader_parameter("dura", dura_)
	s._material.set_shader_parameter("fuerza", fuerza)
	s._material.set_shader_parameter("talla", talla)
	s._material.set_shader_parameter("abre", abre)
	s._material.set_shader_parameter("cuantas", cuantas)
	s._material.set_shader_parameter("hacia", hacia.normalized())
	s._material.set_shader_parameter("suelo", minf(-punto.y, -0.01))
	s.position = (padre as Node3D).to_local(punto)
	padre.add_child(s)


static func _hazlo() -> TintaSalpica:
	if _malla == null:
		_malla = _teje()
	var s := TintaSalpica.new()
	s.mesh = _malla
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s._material = Tintero.pintura("salpica")
	s.material_override = s._material
	return s


## Copia quieta para compilar el sombreador durante la carga
static func muestra(padre: Node3D) -> void:
	var s := _hazlo()
	s._material.set_shader_parameter("t", 0.2)
	padre.add_child(s)
	s.set_process(false)


static func _teje() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	# gotas con cola: la punta va por detras
	var una := Tintero.torno(PackedVector2Array([Vector2(0, -0.95), Vector2(0.72, -0.68), Vector2(1.0, -0.05), Vector2(0.70, 0.62), Vector2(0.26, 1.35), Vector2(0, 2.0)]), 8).surface_get_arrays(0)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var extra := PackedFloat32Array()
	var ind := PackedInt32Array()
	for i in GOTAS:
		var base := v.size()
		v.append_array(una[Mesh.ARRAY_VERTEX])
		n.append_array(una[Mesh.ARRAY_NORMAL])
		uv.append_array(una[Mesh.ARRAY_TEX_UV])
		# repartidas en espiral para que no se amontonen
		var y := lerpf(-0.55, 1.0, (i + 0.5) / GOTAS)
		var a := i * 2.39996 + azar.randf() * 0.5
		var r := sqrt(1.0 - y * y)
		var rapidez := azar.randf_range(0.42, 1.0)
		var talla := azar.randf_range(0.040, 0.078) * (1.7 if i % 4 == 0 else 1.0)
		var turno := fposmod(i * 0.618, 1.0)
		for k in (una[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			extra.append_array([r * cos(a), y, r * sin(a), rapidez])
			uv2.append(Vector2(talla, turno))
		for k: int in una[Mesh.ARRAY_INDEX]:
			ind.append(base + k)
	var m := Tintero.malla(v, n, uv, ind, extra, uv2)
	m.custom_aabb = AABB(Vector3(-5, -4, -5), Vector3(10, 9, 10))
	return m


func _process(dt: float) -> void:
	_t += dt
	if _t > dura:
		queue_free()
		return
	_material.set_shader_parameter("t", _t)
