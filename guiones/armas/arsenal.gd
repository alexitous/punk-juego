class_name Arsenal
extends RefCounted
## El sable y el fusil en manos de un personaje: donde van colgados, como se empunnan, sus tomas y la boca del canon. Lleva los dos y se ve uno: asi
## cambiar no cuesta nada. Lo usan los marines y, cuando aprende el talento, quien juega.

enum { NADA, SABLE, FUSIL }

const ENCARA := 0.17                   ## segundos en llevarse el fusil a la cara
const EMPUNNA := 0.16                  ## y en coger el arma, en quien cambia de postura en plena pelea
const FOGONAZO := 0.09
const GUARDIA := 5.0                   ## metros a los que levanta el sable
## Como queda el sable en la mano derecha: la hoja sale por el lado del pulgar, algo caida hacia delante, y el filo mira a donde los nudillos
const EN_MANO := Vector3(-0.024, 0.100, 0.0)
const CAIDA := 0.50      # con menos, al correr la hoja atraviesa la cabeza
## gesto -> [toma, solo de cintura para arriba, fundido de salida]
const GESTOS := {
	"carga": ["sable/estocada", false, 0.22],
	"fusil_dispara": ["fusil/dispara", true, 0.10], "fusil_cerrojo": ["fusil/cerrojo", true, 0.15],
	"fusil_culatazo": ["fusil/culatazo", true, 0.15], "fusil_encaja": ["fusil/encaja", true, 0.12],
}
## las de quien juega: sus tajos no pueden ser los mismos nodos que los de las frutas, que van a otro ritmo
const PROPIOS := {"s_tajo1": ["tajo1", false, 0.18], "s_tajo2": ["tajo2", false, 0.18], "s_tajo3": ["tajo3", false, 0.18]}

static var _tomas_fusil: AnimationLibrary
static var _tomas_sable: AnimationLibrary

var quien: Jugador
var arma := NADA
var sable: MeshInstance3D
var fusil: MeshInstance3D
var mira := MiraMarine.new()
var encarado := false                  ## el fusil en la cara

var _repro: AnimationPlayer
var _encara := 0.0
var _armado := 0.0
var _fuego_t := 0.0
var _en_guardia := false


func _init(j: Jugador) -> void:
	quien = j


static func en_mano() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -CAIDA) * Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), EN_MANO)


## Cuelga las dos armas del esqueleto
func cuelga(modelo: Node3D) -> void:
	sable = Armeria.sable()
	sable.name = "Sable"
	sable.transform = en_mano()
	fusil = Armeria.fusil()
	fusil.name = "Fusil"
	var esq: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for par: Array in [["Mano", "hand_r", sable], ["Pecho", "spine_03", fusil]]:
		var cuelga_ := BoneAttachment3D.new()
		cuelga_.name = par[0]
		cuelga_.bone_name = par[1]
		cuelga_.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # va con el hueso, que se mueve en cada cuadro
		esq.add_child(cuelga_)
		cuelga_.add_child(par[2])


## Las tomas del fusil, que solo mueven de cintura para arriba, y la embestida con el sable
func toma_bibliotecas(modelo: Node3D) -> void:
	_repro = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	if _tomas_sable == null:
		var raiz := _repro.get_node(_repro.root_node)
		var suyo: Node = load("res://personaje/marine_tomas.glb").instantiate()
		_tomas_sable = (suyo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library("")
		suyo.free()
		_tomas_fusil = PosesFusil.biblioteca(fusil.get_parent().get_parent(), _repro.get_animation("idle"), raiz.get_path_to(fusil), raiz.get_path_to(fusil.get_node("Cerrojo")))
	_repro.add_animation_library("sable", _tomas_sable)
	_repro.add_animation_library("fusil", _tomas_fusil)


## Annade al arbol de animaciones, por encima de todo lo demas, el fusil terciado o en la cara y los gestos de las dos armas
func engancha(tree: AnimationTree, propios := false) -> void:
	var raiz := _repro.get_node(_repro.root_node)
	var toma := _repro.get_animation("idle")
	var arriba: Array[NodePath] = [raiz.get_path_to(fusil), raiz.get_path_to(fusil.get_node("Cerrojo"))]
	for i in toma.get_track_count():
		if String(toma.track_get_path(i).get_concatenated_subnames()) in Jugador.ARRIBA:
			arriba.append(toma.track_get_path(i))
	var arbol := tree.tree_root as AnimationNodeBlendTree
	tree.active = false
	arbol.disconnect_node("output", 0)
	for par: Array in [["terciado", "fusil/porta"], ["en_la_cara", "fusil/apunta"]]:
		var a := AnimationNodeAnimation.new()
		a.animation = par[1]
		arbol.add_node(par[0], a)
	arbol.add_node("punteria", AnimationNodeBlend2.new())
	arbol.connect_node("punteria", 0, "terciado")
	arbol.connect_node("punteria", 1, "en_la_cara")
	var armado := AnimationNodeBlend2.new()
	armado.filter_enabled = true
	for p in arriba:
		armado.set_filter_path(p, true)
	arbol.add_node("armado", armado)
	arbol.connect_node("armado", 0, "toma_" + Jugador.GESTOS[-1])
	arbol.connect_node("armado", 1, "punteria")
	var ultimo := "armado"
	var gestos := GESTOS.merged(PROPIOS) if propios else GESTOS
	for n: String in gestos:
		var g: Array = gestos[n]
		_repro.get_animation(g[0]).loop_mode = Animation.LOOP_NONE
		var a := AnimationNodeAnimation.new()
		a.animation = g[0]
		var u := AnimationNodeOneShot.new()
		u.fadein_time = 0.05
		u.fadeout_time = g[2]
		if g[1]:
			u.filter_enabled = true
			for p in arriba:
				u.set_filter_path(p, true)
		arbol.add_node(n, a)
		arbol.add_node("toma_" + n, u)
		arbol.connect_node("toma_" + n, 0, ultimo)
		arbol.connect_node("toma_" + n, 1, n)
		ultimo = "toma_" + n
	arbol.connect_node("output", 0, ultimo)
	tree.active = true
	recorta(TecnicaCarga.TOMA)
	if not propios or quien is Marine:      # los tajos de un marine van siempre igual, con los nodos de todos
		for d in TecnicaSable.TAJOS:
			recorta(d)


## Todo lo anterior de una vez, para quien ya esta en la escena
func prepara() -> void:
	cuelga(quien._modelo)
	toma_bibliotecas(quien._modelo)
	for n in ["sable/sable_guardia", "fusil/porta", "fusil/apunta"]:
		_repro.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	engancha(quien._arbol, true)
	quien.add_child(mira)
	quien._propios.append(mira)      # al volver a la pelea o al embarcar borra todo lo que no sea suyo, y sin la mira el fusil cierra el juego de golpe
	empunna(NADA)


## Esa toma empieza en su tramo bueno y va a su ritmo
func recorta(d: Dictionary) -> void:
	var a := (quien._arbol.tree_root as AnimationNodeBlendTree).get_node(d["toma"]) as AnimationNodeAnimation
	a.use_custom_timeline = true
	a.stretch_time_scale = true
	a.timeline_length = _repro.get_animation(a.animation).length / float(d["ritmo"])
	a.start_offset = float(d["desde"]) / float(d["ritmo"])


## Coge esa y guarda la otra. de_golpe: sin fundido
func empunna(que: int, de_golpe := true) -> void:
	arma = que
	sable.visible = arma == SABLE
	fusil.visible = arma == FUSIL
	if arma != FUSIL:
		encarado = false
	if de_golpe:
		encarado = false
		_encara = 0.0
		_armado = 1.0 if arma == FUSIL else 0.0
		quien._arbol.set("parameters/armado/blend_amount", _armado)
		quien._arbol.set("parameters/punteria/blend_amount", 0.0)


## Donde esta ahora la boca del fusil
func boca() -> Vector3:
	return fusil.global_transform * Vector3(0.0, Armeria.BOCA, Armeria.ANIMA)


## Donde se abre el cerrojo, y hacia donde salta el casquillo
func recamara() -> Array[Vector3]:
	return [fusil.global_transform * Vector3(0.02, 0.09, Armeria.ANIMA + 0.02), (fusil.global_basis * Vector3(0.8, -0.1, 0.6)).normalized()]


func fogonazo() -> void:
	_fuego_t = FOGONAZO
	var f: Node3D = fusil.get_node("Fogonazo")
	f.visible = true
	f.rotation.y = randf() * TAU
	f.scale = Vector3.ONE * randf_range(1.45, 1.8)
	Efectos.humo(quien.get_parent(), boca() + quien.global_basis.z * 0.12, Color(0.84, 0.84, 0.88), 5, 0.12, 1.3, 0.6, 0.8)


## Con el fusil en las manos no puede encogerse como los demas: lo soltaria. Y si esta apuntando, aguanta. "": ningun gesto
func traduce(toma: String) -> String:
	if toma == "dano" and arma == FUSIL:
		return "" if encarado else "fusil_encaja"
	return toma


func anima(dt: float) -> void:
	_encara = move_toward(_encara, 1.0 if encarado else 0.0, dt / ENCARA)
	quien._arbol.set("parameters/punteria/blend_amount", smoothstep(0.0, 1.0, _encara))
	if _fuego_t > 0.0:
		_fuego_t -= dt
		if _fuego_t <= 0.0:
			fusil.get_node("Fogonazo").visible = false


## Quien juega cambia de arma con la postura del selector, y levanta el sable si tiene a alguien cerca. Los marines van por su cuenta
func con_la_postura(dt: float) -> void:
	var postura := quien.repertorio.postura()
	var toca := SABLE if postura == "espada" else (FUSIL if postura == "fusil" else NADA)
	if toca != arma:
		empunna(toca, false)
	_armado = move_toward(_armado, 1.0 if arma == FUSIL else 0.0, dt / EMPUNNA)
	quien._arbol.set("parameters/armado/blend_amount", smoothstep(0.0, 1.0, _armado))
	var guardia := arma == SABLE and quien.repertorio.en_marcha() == null and not Cuchillas.al_alcance(quien, GUARDIA).is_empty()
	if guardia != _en_guardia:
		_en_guardia = guardia
		if guardia or quien.repertorio.en_marcha() == null:      # si acaba de lanzar algo, la postura ya es la de esa habilidad
			quien.postura(guardia, 0.0, "sable/sable_guardia")
		elif arma == SABLE:
			quien.postura(false)


func limpia() -> void:
	mira.quita()
	encarado = false
	fusil.get_node("Fogonazo").visible = false
	_en_guardia = false
