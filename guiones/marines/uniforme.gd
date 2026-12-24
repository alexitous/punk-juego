class_name Uniforme
extends RefCounted
## La ropa de los marines rasos. Una sola malla, con el esqueleto y las animaciones del personaje.
## El panuelo, la borla y la cinta de la gorra se tinen aparte (`color_zona`): en la textura son grises y con un cuarto de opacidad.

const MALLA := "res://personaje/marine.glb"
const TEXTURA := "res://personaje/marine.png"
const GROSOR := 0.0034        ## contorno de tinta, en metros


## El modelo del personaje con la malla del marine en lugar de las suyas
static func viste(pintura: Material) -> Node3D:
	var m: Node3D = load("res://personaje/punk.glb").instantiate()
	for n in m.find_children("*", "MeshInstance3D", true, false):
		n.free()
	var suyo: Node3D = load(MALLA).instantiate()
	var malla: MeshInstance3D = suyo.find_children("*", "MeshInstance3D", true, false)[0]
	malla.owner = null
	malla.get_parent().remove_child(malla)
	suyo.free()
	malla.name = "Sombra"     # por ese nombre buscan las habilidades la malla sencilla de cada uno
	malla.transform = Transform3D.IDENTITY
	malla.material_override = pintura
	malla.extra_cull_margin = 1.0
	m.find_children("*", "Skeleton3D", true, false)[0].add_child(malla)
	malla.skeleton = NodePath("..")
	return m


static func pintura() -> ShaderMaterial:
	var p := Aspecto.liso(Color.WHITE, GROSOR)
	p.set_shader_parameter("textura", load(TEXTURA))
	return p
