class_name VerbenaPapeles
extends MultiMeshInstance3D
## Bocanada de papelitos de colores. La mueve el sombreador: aqui solo se dice de donde salen y con que fuerza. Se borra sola.
## VerbenaPapeles.lanza(mundo, donde, hacia, 24, 9.0, 0.4)

const TALLA := 0.115              ## medio lado, en metros

static var _cuadro: QuadMesh
static var _sombra: Shader

var _t := 0.0
var _vive := 3.0


## abre: radianes que se abre el chorro; dura: segundos que se ven, contando los que pasan en el suelo
static func lanza(padre: Node, donde: Vector3, hacia: Vector3, cuantos: int, fuerza: float, abre := 0.42, dura := 2.8, talla := 1.0) -> VerbenaPapeles:
	var p := _hazlo(cuantos)
	p._vive = dura
	var d := hacia.normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := x.cross(d)
	for i in cuantos:
		var a := randf() * TAU
		var o := sqrt(randf()) * abre
		var v := (d * cos(o) + (x * cos(a) + y * sin(a)) * sin(o)) * fuerza * randf_range(0.45, 1.0)
		var forma := 3.0 if i % 6 == 5 else float((i / 3) % 3)
		p._pon(i, donde, v, TALLA * talla * randf_range(0.8, 1.35), randf_range(5.0, 11.0) * (1.0 if i % 2 == 0 else -1.0), randf_range(1.3, 2.3), 0.0, randf() * 0.05, 2.6, dura * randf_range(0.75, 1.0), forma, VerbenaPiezas.TRES[(i + i / 6) % 3])
	padre.add_child(p)
	return p


static func _hazlo(cuantos: int) -> VerbenaPapeles:
	if _cuadro == null:
		_cuadro = QuadMesh.new()
		_cuadro.size = Vector2(2.0, 2.0)
		_cuadro.subdivide_depth = 5
		_sombra = load("res://sombreadores/verbena_papel.gdshader")
	var p := VerbenaPapeles.new()
	p.multimesh = MultiMesh.new()
	p.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	p.multimesh.use_colors = true
	p.multimesh.use_custom_data = true
	p.multimesh.mesh = _cuadro
	p.multimesh.instance_count = cuantos
	var q := ShaderMaterial.new()
	q.shader = _sombra
	p.material_override = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # los coloca el sombreador
	return p


func _pon(i: int, donde: Vector3, v: Vector3, talla: float, giro: float, cae: float, suelo: float, tarda: float, roza: float, vive: float, forma: float, color: Color) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis(v, Vector3(talla, giro, cae), Vector3(suelo, tarda, roza)), donde))
	multimesh.set_instance_color(i, color)
	multimesh.set_instance_custom_data(i, Color(randf(), vive, forma, 0.0))


## Topan con algo a esos metros: de ahi no pasan
func corta(hacia: Vector3, lejos: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("pared", Vector4(hacia.x, hacia.y, hacia.z, maxf(lejos, 0.2)))


static func muestra(padre: Node3D) -> void:
	var p := _hazlo(1)
	p._pon(0, Vector3.ZERO, Vector3.UP, 1.0, 1.0, 1.0, 0.0, 0.0, 2.0, 9.0, 0.0, Color.WHITE)
	(p.material_override as ShaderMaterial).set_shader_parameter("reloj", 0.3)
	padre.add_child(p)
	p.set_process(false)


func _process(dt: float) -> void:
	_t += dt
	(material_override as ShaderMaterial).set_shader_parameter("reloj", _t)
	if _t > _vive + 0.1:
		queue_free()
