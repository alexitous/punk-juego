class_name ZarzaPlanta
extends MeshInstance3D
## Una planta de la fruta Zarza en escena: malla de ZarzaMalla con su sombreado y su contorno (dos llamadas de dibujo).
## crece: de 0 (bajo tierra) a 1 (entera). seca: de 0 a 1, se marchita. Si es flexible, dobla() le da la curva en cada fotograma.

const PUNTOS := 16

var crece := 1.0:
	set(v):
		crece = v
		_pon("crece", v)
var seca := 0.0:
	set(v):
		seca = v
		_pon("seca", v)
var destello := 0.0:
	set(v):
		destello = v
		material_override.set_shader_parameter("destello", v)

var _tinta: ShaderMaterial


static func crea(malla_: Mesh, crece_ := 1.0, flexible := false, grosor := 0.0032, sombra := false) -> ZarzaPlanta:
	var p := ZarzaPlanta.new()
	p.mesh = malla_
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p._tinta = ShaderMaterial.new()
	p._tinta.shader = load("res://sombreadores/%s.gdshader" % ("zarza_liana_tinta" if flexible else "zarza_planta_tinta"))
	p._tinta.set_shader_parameter("grosor", grosor)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/%s.gdshader" % ("zarza_liana" if flexible else "zarza_planta"))
	m.next_pass = p._tinta
	p.material_override = m
	if flexible:
		p.custom_aabb = AABB(Vector3(-8.0, -3.0, -8.0), Vector3(16.0, 10.0, 16.0))
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	else:
		p.extra_cull_margin = 0.3
	p.crece = crece_
	return p


## Pinta con el mismo dibujo una pieza que cuelga de un hueso (Transforma.pon ya le ha puesto otros materiales)
static func viste(pieza: MeshInstance3D, grosor := 0.0026) -> void:
	var p := crea(pieza.mesh, 1.0, false, grosor)
	pieza.set_surface_override_material(0, p.material_override)
	p.free()


func _pon(que: String, v: Variant) -> void:
	material_override.set_shader_parameter(que, v)
	_tinta.set_shader_parameter(que, v)


## Metros que la mueve la brisa por metro de altura
func mece(v: float) -> void:
	_pon("mece", v)


func afila(v: float) -> void:
	_pon("afila", v)


## La curva de un tallo flexible: PUNTOS puntos en los ejes de este nodo. lado: hacia donde mira su costado en la base
func dobla(p: PackedVector3Array, lado := Vector3.UP) -> void:
	_pon("puntos", p)
	_pon("lados", ZarzaMalla.lados(p, lado))


## Curva flexible quieta, para muestra()
func estira(largo := 1.0) -> void:
	var p := PackedVector3Array()
	for i in PUNTOS:
		p.append(Vector3(0.0, largo * i / (PUNTOS - 1), 0.0))
	dobla(p, Vector3.RIGHT)
