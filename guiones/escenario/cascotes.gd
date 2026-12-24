class_name Cascotes
extends MultiMeshInstance3D
## Los trozos de pared, de suelo o de lo que sea que saltan en una pelea. Hay uno para todo el juego (casa.heridas.cascotes): una sola llamada de dibujo,
## y ninguna cuando no queda ninguno. Todo su movimiento lo hace el sombreador con una formula: vuelan, botan dos veces, se quedan en el suelo y al final se encogen.

const CABEN := 170            ## a la vez; al pasarse se reutilizan los mas viejos
const DURA := 40.0            ## segundos que se quedan
const PESO := 14.0            ## como en el sombreador
const RAYOS := 6              ## direcciones en las que se mira cuanto hueco hay antes de lanzarlos, para que no acaben dentro de una casa

static var _piedra: ArrayMesh

var _i := 0
var _reloj := 0.0
var _hasta := 0.0
var _pintura := ShaderMaterial.new()


func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _malla()
	multimesh.instance_count = CABEN
	multimesh.visible_instance_count = 0
	_pintura.shader = load("res://sombreadores/cascotes.gdshader")
	material_override = _pintura
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)      # los mueve el sombreador: Godot no sabe donde estan
	visible = false


func _ready() -> void:
	set_process(visible)


## punto: de donde salen; normal: hacia donde; talla: metros de medio trozo; rapidez: metros por segundo de los mas lentos
func suelta(punto: Vector3, normal: Vector3, cuantos: int, talla: float, color: Color, rapidez: float) -> void:
	var n := normal.normalized() if normal != Vector3.ZERO else Vector3.UP
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(n)
	var hueco := _huecos(punto)
	for k in mini(cuantos, CABEN):
		var a := TAU * (k + randf_range(-0.4, 0.4)) / cuantos
		var abre := randf_range(0.15, 1.0)
		var v := (n * randf_range(0.7, 1.5) + (x * cos(a) + y * sin(a)) * abre + Vector3.UP * randf_range(0.15, 0.75)) * rapidez * randf_range(0.7, 1.45)
		var e := talla * (randf_range(0.35, 0.8) if k % 3 else randf_range(0.9, 1.5))
		var alto := maxf(punto.y - e * 0.4, 0.0)
		var cae := (v.y + sqrt(maxf(v.y * v.y + 2.0 * PESO * alto, 0.0))) / PESO
		var lleva := Vector2(v.x, v.z)
		var lejos := lleva.length() * cae * 1.7      # con los botes
		var cabe := hueco[int(fposmod(atan2(lleva.y, lleva.x), TAU) / TAU * RAYOS + 0.5) % RAYOS]
		if lejos > cabe:
			v.x *= cabe / lejos
			v.z *= cabe / lejos
		var tono := randf_range(0.90, 1.08)
		multimesh.set_instance_transform(_i, Transform3D(Basis(v, Vector3(e, _reloj, DURA * randf_range(0.92, 1.0)), Vector3(randf(), 0.0, 1.0)), punto + (x * cos(a) + y * sin(a)) * abre * talla * 1.5))
		multimesh.set_instance_color(_i, Color(color.r * tono, color.g * tono, color.b * tono, 1.0))
		multimesh.set_instance_custom_data(_i, Color(randf(), randf(), randf(), randf()))
		_i += 1
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _i)
		_i %= CABEN
	_hasta = _reloj + DURA
	visible = true
	set_process(true)


func vivos() -> int:
	return multimesh.visible_instance_count


func limpia() -> void:
	_i = 0
	_reloj = 0.0
	_hasta = 0.0
	multimesh.visible_instance_count = 0
	visible = false
	set_process(false)


## Metros libres en cada direccion, a ras de suelo
func _huecos(p: Vector3) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	var casa := Escenario.actual
	var de := Vector3(p.x, 0.3, p.z)
	for i in RAYOS:
		var a := TAU * i / RAYOS
		var c := casa.corta(de, de + Vector3(cos(a), 0.0, sin(a)) * 9.0, 0.15) if casa else {}
		r.append(9.0 if c.is_empty() else maxf(de.distance_to(c["punto"]) - 0.25, 0.1))
	return r


func _process(dt: float) -> void:
	_reloj += dt
	_pintura.set_shader_parameter("reloj", _reloj)
	if _reloj > _hasta:
		limpia()


## La pintura es solo suya: hay que soltarla antes que el nodo, o el motor protesta
func _exit_tree() -> void:
	material_override = null


## Un canto de veinte caras y, encima, su copia del reves (UV.y = 1), que el sombreador hincha y pinta de tinta
static func _malla() -> ArrayMesh:
	if _piedra:
		return _piedra
	var f := (1.0 + sqrt(5.0)) * 0.5
	var v := PackedVector3Array()
	for p: Vector3 in [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f), Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]:
		v.append(p.normalized())
	var caras := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var n := v.duplicate()
	var u := PackedVector2Array()
	var c := PackedInt32Array()
	for i in 12:
		u.append(Vector2.ZERO)
	v.append_array(v.duplicate())
	n.append_array(n.duplicate())
	for i in 12:
		u.append(Vector2(0.0, 1.0))
	for i in range(0, caras.size(), 3):      # Godot dibuja por delante las caras en el sentido de las agujas
		c.append_array([caras[i], caras[i + 2], caras[i + 1]])
	for i in range(0, caras.size(), 3):
		c.append_array([caras[i] + 12, caras[i + 1] + 12, caras[i + 2] + 12])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = c
	_piedra = ArrayMesh.new()
	_piedra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _piedra
