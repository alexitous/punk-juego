class_name Uniforme
extends RefCounted
## La ropa de los que no son el protagonista: el marine raso, el contrabandista y la pregonera. Una sola malla cada uno, con el esqueleto y las
## animaciones del personaje. Lo que lleva el color de su bando se tine aparte (`color_zona`): en la textura es gris y con un cuarto de opacidad.
## En el marine son el panuelo, la borla y la cinta de la gorra; en el contrabandista, el panuelo que le tapa la cara; en la
## pregonera, la pajarita y la cinta de la chistera; en la comandante, el forro de la capa, el fajin y el cordon; en el sereno, la lana (gorro, mitones, calcetines,
## zapatillas) y el cordon del capote; en la sastra, el anil: medio corpino, su manga y dos panos de cada cuatro de la falda. Los que no son marines ya traen puesto
## el suyo (TINTE); quien los saque lo cambia igual que en el marine, poniendo `color_zona`: dorado (Escalafon.ORO) para un mando.
## Los piratas (`pirata_al_azar`): tres cuerpos con dos personas cada uno; se tine un buen trozo de la ropa, distinto en cada persona, y lo que lleven en la cabeza.
## Los vecinos son dos cuerpos con tres personas cada uno (1, joven; 2, de mediana edad; 3, mayor); se tinen el delantal y el chaleco. Lo que cambia la silueta de cada
## uno va suelto (`cuelga`): sombreros, gafas, cesta... Ellos llevan gorra si no se les cuelga otra cosa en la cabeza.

const ROPA := {      ## de quien -> [malla, textura]
	"marine": ["marine.glb", "marine.png"],
	"contrabandista": ["contrabandista.glb", "contrabandista.png"],
	"pregonera": ["pregonera.glb", "pregonera.png"],
	"encuadernadora": ["encuadernadora.glb", "encuadernadora.png"],
	"cabo": ["cabo.glb", "cabo.png"],
	"comandante": ["comandante.glb", "comandante.png"],
	"sereno": ["sereno.glb", "sereno.png"],
	"sastra": ["sastra.glb", "sastra.png"],
	"herrera": ["herrera.glb", "herrera.png"],
	"crupier": ["crupier.glb", "crupier.png"],
	"minero": ["minero.glb", "minero.png"],
	"alcaide": ["alcaide.glb", "alcaide.png"],
	"capitana": ["capitana.glb", "capitana.png"],
	"vecina_1": ["vecina.glb", "vecina_1.png"],
	"vecina_2": ["vecina.glb", "vecina_2.png"],
	"vecina_3": ["vecina.glb", "vecina_3.png"],
	"vecino_1": ["vecino.glb", "vecino_1.png"],
	"vecino_2": ["vecino.glb", "vecino_2.png"],
	"vecino_3": ["vecino.glb", "vecino_3.png"],
	"pirata_1a": ["pirata_1.glb", "pirata_1a.png"],
	"pirata_1b": ["pirata_1.glb", "pirata_1b.png"],
	"pirata_2a": ["pirata_2.glb", "pirata_2a.png"],
	"pirata_2b": ["pirata_2.glb", "pirata_2b.png"],
	"pirata_3a": ["pirata_3.glb", "pirata_3a.png"],
	"pirata_3b": ["pirata_3.glb", "pirata_3b.png"],
}
const TINTE := {"sastra": Color(0.38, 0.30, 0.66), "herrera": Color(0.50, 0.59, 0.72), "crupier": Color(0.10, 0.46, 0.30), "minero": Color(0.16, 0.50, 0.42), "alcaide": Color(0.52, 0.11, 0.18), "capitana": Color(0.95, 0.52, 0.10), "contrabandista": Color(0.76, 0.26, 0.15), "pregonera": Color(0.05, 0.74, 0.70), "encuadernadora": Color(0.80, 0.25, 0.18), "cabo": Escalafon.ORO, "comandante": Color(0.70, 0.11, 0.17), "sereno": Color(0.88, 0.60, 0.18),
	"vecina_1": Color(0.93, 0.42, 0.56), "vecina_2": Color(0.86, 0.36, 0.22), "vecina_3": Color(0.92, 0.70, 0.20), "vecino_1": Color(0.25, 0.42, 0.66), "vecino_2": Color(0.55, 0.62, 0.30), "vecino_3": Color(0.27, 0.45, 0.50)}
## Lo que en la web no va en la descarga del juego sino en el paquete GENTE (Paquetes): todo lo que no sale en Albada
const APARTE: Array[String] = ["contrabandista", "pregonera", "encuadernadora", "cabo", "comandante", "sereno", "sastra", "crupier", "alcaide", "herrera", "capitana", "minero"]
const GROSOR := 0.0034        ## contorno de tinta, en metros

## Lo que se cuelga -> [hueso, sitio, grosor del contorno]. Van en complementos.glb, cada uno con su nombre y modelado ya puesto (el cuerpo en reposo, en metros), asi que
## la transformacion es la inversa del reposo de su hueso; `EN_ELLA` corrige la cabeza de la vecina, que va mas derecha. En cada sitio cabe uno: el nuevo quita al anterior.
const COMPLEMENTOS := {
	"gorra": ["Head", "cabeza", 0.0034], "gorro": ["Head", "cabeza", 0.0034], "sombrero": ["Head", "cabeza", 0.0034],
	"gafas": ["Head", "cara", 0.0], "pipa": ["Head", "boca", 0.0020], "agujas": ["Head", "mono", 0.0020],
	"tubo": ["spine_03", "espalda", 0.0034], "sombrero_espalda": ["spine_03", "espalda", 0.0034], "cartera": ["spine_03", "cadera", 0.0034], "cesta": ["hand_r", "mano", 0.0030],
	"tricornio": ["Head", "cabeza", 0.0034, "piratas"], "panuelo": ["Head", "cabeza", 0.0030, "piratas"], "parche": ["Head", "cara", 0.0016, "piratas"],
	"loro": ["clavicle_l", "hombro", 0.0022, "piratas"],
}
const EN_ELLA := Vector3(0.0, 0.010, -0.024)
const EN_PIRATA := Transform3D(Vector3(0.984, 0, 0), Vector3(0, 0.984, 0), Vector3(0, 0, 0.976), Vector3(0, 0.0458, -0.0157))      ## lo de los vecinos, en la cabeza de un pirata
const LLEVA := {"vecino_1": ["gorra"], "vecino_2": ["gorra"], "vecino_3": ["gorra"]}      ## de serie, con la ropa
## Con lo que se distingue a cada vecino de los otros que visten igual (`complementa`)
const CADA_UNO := {
	"barquero": ["pipa"], "pescador": ["sombrero", "cesta"], "mariscador": ["gorro", "cesta"], "cartero": ["cartera"], "desertor": ["gorro"], "tendero": ["gafas"],
	"posadera": ["cesta"], "maestra": ["agujas", "tubo"], "globera": ["sombrero_espalda"], "farolera": ["gafas"], "farera": ["agujas"], "pastora": ["agujas", "cesta"], "aprendiza": ["gafas"], "apostador": ["pipa"], "damista": ["agujas"], "trilera": ["gafas"], "picador": ["gorro"], "cocinera": ["agujas"], "guardesa": ["cartera"], "mulero": ["sombrero"], "quincallera": ["gafas", "cesta"], "carbonero": ["gorro", "pipa"], "arqueologa": ["gafas", "sombrero_espalda"],
	"cantinera": ["agujas", "cartera"], "cribadora": ["sombrero_espalda", "cesta"], "centinela": ["gafas"], "artillera": ["gafas", "cartera"], "siguiente": ["cartera"], "engrasadora": ["sombrero_espalda"],
}


## Ese cuerpo es de mujer
static func es_ella(de: String) -> bool:
	return ROPA[de][0] in ["vecina.glb", "pirata_3.glb"]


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
	for c: String in LLEVA.get(de, []):
		var suya: Variant = (pintura as ShaderMaterial).get_shader_parameter("color_zona") if pintura is ShaderMaterial else null
		cuelga(m, c, de, suya if suya != null else TINTE.get(de, Color.WHITE))
	return m


## Cuelga un complemento de un modelo ya vestido. `tinte`: el de su cinta, su lana o su pano (lo suyo es el mismo del delantal o el chaleco)
static func cuelga(m: Node3D, cual: String, de := "vecino_1", tinte := Color.WHITE) -> MeshInstance3D:
	var c: Array = COMPLEMENTOS[cual]
	var de_donde: String = "res://personaje/%s." % (c[3] if c.size() > 3 else "complementos")
	var esq: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	descuelga(m, c[1])
	var gancho := BoneAttachment3D.new()
	gancho.name = "Lleva_" + c[1]
	gancho.bone_name = c[0]
	esq.add_child(gancho)
	var todos: Node3D = load(de_donde + "glb").instantiate()
	var malla := MeshInstance3D.new()
	malla.name = cual
	malla.mesh = (todos.find_child(cual.trim_suffix("_espalda"), true, false) as MeshInstance3D).mesh
	todos.free()
	var p := Aspecto.liso(Color.WHITE, c[2])
	p.set_shader_parameter("textura", load(de_donde + "png"))
	p.set_shader_parameter("color_zona", tinte)
	if c[2] <= 0.0:
		p.next_pass = null
	malla.material_override = p
	var puesto := Transform3D.IDENTITY
	if cual == "sombrero_espalda":      # el mismo de paja, caido a la espalda
		puesto = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-78.0)), Vector3(0.0, 1.330, -0.150)) * Transform3D(Basis.IDENTITY, -Vector3(0.0, 1.721, 0.0195))
	elif c[0] == "Head" and cual != "agujas" and de.begins_with("vecina"):
		puesto.origin = EN_ELLA
	elif c[0] == "Head" and c.size() == 3 and de.begins_with("pirata"):
		puesto = EN_PIRATA
	malla.transform = esq.get_bone_global_rest(esq.find_bone(c[0])).affine_inverse() * puesto
	gancho.add_child(malla)
	return malla


## Le pone a un vecino ya vestido lo suyo. En Vecino, detras de `Uniforme.viste`: Uniforme.complementa(_modelo, quien, d["ropa"], d.get("tinte", Color.WHITE))
static func complementa(m: Node3D, quien: String, de: String, tinte := Color.WHITE) -> void:
	for c: String in CADA_UNO.get(quien, []):
		cuelga(m, c, de, tinte)


static func descuelga(m: Node3D, sitio: String) -> void:
	var gancho: Node = m.find_children("*", "Skeleton3D", true, false)[0].get_node_or_null("Lleva_" + sitio)
	if gancho != null:
		gancho.free()


static func pintura(de := "marine") -> ShaderMaterial:
	var p := Aspecto.liso(Color.WHITE, GROSOR)
	p.set_shader_parameter("textura", load("res://personaje/" + ROPA[de][1]))
	if de in TINTE:
		p.set_shader_parameter("color_zona", TINTE[de])
	return p


# ---------------------------------------------------------------- piratas al azar
## 1, flaco y joven; 2, grande y barrigon; 3, una mujer. Con la misma talla de cabeza: todo lo que se cuelga de la cabeza vale en todos
const PIRATAS: Array[String] = ["pirata_1a", "pirata_1b", "pirata_2a", "pirata_2b", "pirata_3a", "pirata_3b"]
const CON_FUSIL := 0.6      ## de los que pueden: el grande va siempre con sable, que la panza se le come el fusil. En total, cuatro de cada diez
const TRAPOS: Array[Color] = [Color(0.62, 0.16, 0.17), Color(0.80, 0.38, 0.18), Color(0.46, 0.50, 0.20), Color(0.13, 0.40, 0.28), Color(0.16, 0.50, 0.52), Color(0.25, 0.30, 0.56), Color(0.46, 0.20, 0.42), Color(0.80, 0.45, 0.48)]
const TOCADOS := ["tricornio", "panuelo", "gorro"]      ## uno como mucho
static var _dado := 0      ## el de la pandilla que se esta repartiendo
static var _pandilla: Array[Dictionary] = []


## Un pirata cualquiera: {"ropa": clave de ROPA, "tinte": Color, "lleva": lo que se cuelga, "arma": "sable" o "fusil"}. Se viste asi:
##     _piel = Uniforme.pintura(d.ropa); _piel.set_shader_parameter("color_zona", d.tinte); _modelo = Uniforme.viste(_piel, d.ropa)
##     for c: String in d.lleva: Uniforme.cuelga(_modelo, c, d.ropa, d.tinte)
## Los que salen seguidos del mismo dado son una pandilla, y cada uno se elige para que no se parezca a los siete de antes. Cada dado nuevo empieza pandilla,
## asi que la misma semilla da siempre los mismos: para cada isla, su RandomNumberGenerator.
## `con`: "sable" o "fusil", si en esa isla llevan todos lo mismo; "", se sortea.
static func pirata_al_azar(r: RandomNumberGenerator, con := "") -> Dictionary:
	if r.get_instance_id() != _dado:
		_dado = r.get_instance_id()
		_pandilla.clear()
	var mejor := {}
	var menos := INF
	for k in 40:
		var p := _un_pirata(r, con)
		var parecido := 0.0
		for i in _pandilla.size():      # los ultimos cuatro, que se ven juntos, cuentan mas
			parecido += pow(se_parecen(p, _pandilla[i]), 2.0) * (3.0 if i >= _pandilla.size() - 4 else 1.0)
		if parecido < menos:
			menos = parecido
			mejor = p
	_pandilla.append(mejor)
	if _pandilla.size() > 7:
		_pandilla.pop_front()
	return mejor


static func _un_pirata(r: RandomNumberGenerator, con: String) -> Dictionary:
	var ropa := PIRATAS[r.randi_range(0, PIRATAS.size() - 1)]
	while con == "fusil" and ropa.begins_with("pirata_2"):
		ropa = PIRATAS[r.randi_range(0, PIRATAS.size() - 1)]
	var arma := con if con != "" else ("fusil" if r.randf() < CON_FUSIL and not ropa.begins_with("pirata_2") else "sable")
	var lleva: Array[String] = []
	var x := r.randf()
	if x < 0.82:
		lleva.append("tricornio" if x < 0.32 else ("panuelo" if x < 0.68 else "gorro"))
	if r.randf() < 0.25:
		lleva.append("parche")
	if r.randf() < 0.12 and ropa != "pirata_3b":      # ella ya muerde una paja
		lleva.append("pipa")
	if r.randf() < 0.2 and arma == "sable" and not ropa.begins_with("pirata_3"):      # al apuntar le daria en la cara, y ella tiene ahi la melena
		lleva.append("loro")
	return {"ropa": ropa, "tinte": TRAPOS[r.randi_range(0, TRAPOS.size() - 1)], "lleva": lleva, "arma": arma}


## De 0 (nada) a 9 (el mismo)
static func se_parecen(a: Dictionary, b: Dictionary) -> int:
	var tocado := func(p: Dictionary) -> String:
		for t: String in TOCADOS:
			if t in p.lleva:
				return t
		return ""
	var mismo: bool = a.ropa == b.ropa
	return (4 if mismo else (1 if a.ropa.left(-1) == b.ropa.left(-1) else 0)) + (2 if a.tinte == b.tinte else 0) + ((3 if mismo else 1) if tocado.call(a) == tocado.call(b) else 0)
