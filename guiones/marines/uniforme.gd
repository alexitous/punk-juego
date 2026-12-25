class_name Uniforme
extends RefCounted
## La ropa de los que no son el protagonista: el marine raso, el contrabandista y la pregonera. Una sola malla cada uno, con el esqueleto y las
## animaciones del personaje. Lo que lleva el color de su bando se tine aparte (`color_zona`): en la textura es gris y con un cuarto de opacidad.
## En el marine son el panuelo, la borla y la cinta de la gorra; en el contrabandista, el panuelo que le tapa la cara; en la
## pregonera, la pajarita y la cinta de la chistera. Los que no son marines ya traen puesto
## el suyo (TINTE); quien los saque lo cambia igual que en el marine, poniendo `color_zona`: dorado (Escalafon.ORO) para un mando.

const ROPA := {      ## de quien -> [malla, textura]
	"marine": ["marine.glb", "marine.png"],
	"contrabandista": ["contrabandista.glb", "contrabandista.png"],
	"pregonera": ["pregonera.glb", "pregonera.png"],
	"encuadernadora": ["encuadernadora.glb", "encuadernadora.png"],
	"cabo": ["cabo.glb", "cabo.png"],
	"comandante": ["marine.glb", "marine.png"],
	"sereno": ["contrabandista.glb", "contrabandista.png"],
	"sastra": ["encuadernadora.glb", "encuadernadora.png"],
	"vecina_1": ["contrabandista.glb", "contrabandista.png"],
	"vecina_2": ["contrabandista.glb", "contrabandista.png"],
	"vecina_3": ["contrabandista.glb", "contrabandista.png"],
	"vecino_1": ["contrabandista.glb", "contrabandista.png"],
	"vecino_2": ["contrabandista.glb", "contrabandista.png"],
	"vecino_3": ["contrabandista.glb", "contrabandista.png"],
}
const TINTE := {"sastra": Color(0.22, 0.30, 0.56), "contrabandista": Color(0.76, 0.26, 0.15), "pregonera": Color(0.05, 0.74, 0.70), "encuadernadora": Color(0.80, 0.25, 0.18), "cabo": Escalafon.ORO, "comandante": Color(0.70, 0.11, 0.17), "sereno": Color(0.30, 0.34, 0.62)}
const GROSOR := 0.0034        ## contorno de tinta, en metros


## El modelo del personaje con la malla de otro en lugar de las suyas
static func viste(pintura: Material, de := "marine") -> Node3D:
	var m: Node3D = load("res://personaje/punk.glb").instantiate()
	for n in m.find_children("*", "MeshInstance3D", true, false):
		n.free()
	var suyo: Node3D = load("res://personaje/" + ROPA[de][0]).instantiate()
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


static func pintura(de := "marine") -> ShaderMaterial:
	var p := Aspecto.liso(Color.WHITE, GROSOR)
	p.set_shader_parameter("textura", load("res://personaje/" + ROPA[de][1]))
	if de in TINTE:
		p.set_shader_parameter("color_zona", TINTE[de])
	return p
