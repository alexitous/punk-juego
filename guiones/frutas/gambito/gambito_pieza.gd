class_name GambitoPieza
extends MeshInstance3D
## Una pieza de ajedrez gigante. La malla se comparte; el color es suyo. Mira hacia +Z y pisa en el origen.

const COLOR_EBANO := Color(0.27, 0.185, 0.20)
const COLOR_MARFIL := Color(0.90, 0.80, 0.62)
const COLOR_GRANATE := Color(0.72, 0.12, 0.19)

var cual := "peon"
var claro := 0.0                ## 0 ebano, 1 marfil
var pintura := ShaderMaterial.new()
var _clarea := 0.0


## despejable: la que cae cerca de alguien y puede tapar al que mira. Hay que llamar a `despeja` en cada paso
static func crea(cual_: String, claro_ := 0.0, despejable := false) -> GambitoPieza:
	var g := GambitoPieza.new()
	g.cual = cual_
	g.claro = claro_
	g.mesh = GambitoTalla.malla(cual_)
	g.pintura.shader = load("res://sombreadores/gambito_pieza_clara.gdshader" if despejable else "res://sombreadores/gambito_pieza.gdshader")
	g.pintura.set_shader_parameter("claro", claro_)
	g.material_override = g.pintura
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.extra_cull_margin = 0.5
	return g


func alto() -> float:
	return GambitoTalla.ALTO[cual]


func destella(cuanto: float) -> void:
	pintura.set_shader_parameter("destello", cuanto)


func pinta(claro_: float) -> void:
	claro = claro_
	pintura.set_shader_parameter("claro", claro_)


## Si se pone entre la camara de la pantalla y su personaje, se vuelve una reja de puntos
func despeja(dt: float) -> void:
	var lente := get_viewport().get_camera_3d()
	var camara := lente.get_parent() as CamaraTercera if lente else null
	var tapa := false
	if camara != null and camara.objetivo != null:
		var c := GambitoMano.llano(global_position)
		var ojo := GambitoMano.llano(lente.global_position)
		var p := GambitoMano.llano(camara.objetivo.global_position)
		tapa = Geometry3D.get_closest_point_to_segment(c, ojo, p).distance_to(c) < GambitoTalla.PIE[cual] * global_basis.y.length() + 0.1
	_clarea = move_toward(_clarea, 0.78 if tapa else 0.0, dt * 6.0)
	pintura.set_shader_parameter("clarea", _clarea)


## Salta en pedazos de su madera a lo largo de toda su altura. hacia: velocidad comun que llevan
func astilla(cuantos: int, fuerza: float, hacia := Vector3.ZERO, gordos := 1.0) -> void:
	var mundo := _mundo()
	if mundo == null:
		return
	var talla := global_basis.y.length()
	var lista := []
	var pie: float = GambitoTalla.PIE[cual] * talla
	for i in cuantos:
		var h := (i + 0.5) / cuantos
		var a := i * 2.4
		var d := Vector3(cos(a), 0.0, sin(a))
		var tam := pie * lerpf(0.62, 0.40, h) * randf_range(0.8, 1.2) * gordos
		var donde := global_position + global_basis.y * alto() * h * 0.92 + d * pie * 0.45
		lista.append([Vector3(donde.x, maxf(0.1, donde.y), donde.z), d * fuerza * randf_range(0.6, 1.1) + Vector3.UP * fuerza * randf_range(0.25, 0.75) + hacia, tam, claro, i % 4 == 1])
	GambitoTrozos.lanza(mundo, lista)


func _mundo() -> Node3D:
	var n := get_parent()
	while n != null and not n.has_method("_estado"):
		n = n.get_parent()
	return n if n is Node3D else get_parent() as Node3D
