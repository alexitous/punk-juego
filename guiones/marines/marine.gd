class_name Marine
extends Bot
## Marine raso: no tiene fruta. Pelea con un sable de abordaje o con un fusil de cerrojo, que se sortea cada vez que vuelve, y no ataca a otros marines.
## La cabeza es la de cualquier bot; cambian el cuerpo, las armas y como se mueve con cada una.

enum Arma { SABLE, FUSIL }

const BANDO := 2                       ## el de todos los marines
const RASO := 45.0                     ## su vida: menos de la mitad que un rival con fruta
const ROJO := Color(0.80, 0.16, 0.18)  ## panuelo, borla y cinta
const AZUL := Color(0.24, 0.34, 0.62)  ## su humo y su ficha
const GUARDIA := 5.0                   ## metros a los que levanta el sable
const VIGILA := 16.0                   ## metros a los que el del fusil ya no le quita ojo a su presa
const CALMA := 0.62                    ## como de deprisa anda el del fusil mientras no tenga que correr (parte del joystick)
const ENCIMA := 2.6                    ## metros a los que ya piensa en el culatazo
const ENCARA := 0.17                   ## segundos en llevarse el fusil a la cara
const DESCOMPONE := 8.0                ## un golpe de tanto dano le quita la punteria
const FOGONAZO := 0.09
const RESUELLO := Vector2(1.1, 2.5)    ## segundos entre un ataque y el siguiente: mas que un rival con fruta, que ellos vienen de tres en tres
const RONDA := {"desde": 2.0, "hasta": 4.5}     ## metros a los que da vueltas el del sable mientras recobra el aliento

## Como queda el sable en la mano derecha: la hoja sale por el lado del pulgar, algo caida hacia delante, y el filo mira a donde los nudillos
const EN_MANO := Vector3(-0.024, 0.100, 0.0)
const CAIDA := 0.21
## gesto -> [toma, solo de cintura para arriba, fundido de salida]
const GESTOS_MARINE := {
	"carga": ["sable/estocada", false, 0.22],
	"fusil_dispara": ["fusil/dispara", true, 0.10], "fusil_cerrojo": ["fusil/cerrojo", true, 0.15],
	"fusil_culatazo": ["fusil/culatazo", true, 0.15], "fusil_encaja": ["fusil/encaja", true, 0.12],
}

static var _tomas_fusil: AnimationLibrary
static var _tomas_sable: AnimationLibrary

var arma := Arma.SABLE
var encarado := false                  ## el fusil en la cara
var mira := MiraMarine.new()

var _sable: MeshInstance3D
var _fusil: MeshInstance3D
var _encara := 0.0
var _fuego_t := 0.0


func _init() -> void:
	super()
	bando = BANDO
	salud = RASO
	cede = 0.0
	respiro = RESUELLO


func _ready() -> void:
	add_child(mira)
	super()


static func en_mano() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -CAIDA) * Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), EN_MANO)


## Lleva siempre las dos armas y se ve una: asi cambiar no cuesta nada
func _carga_modelo() -> void:
	_piel = Uniforme.pintura()
	_piel.set_shader_parameter("color_zona", ROJO)
	_modelo = Uniforme.viste(_piel)
	_pinturas = [_piel]
	_sable = Armeria.sable()
	_sable.name = "Sable"
	_sable.transform = en_mano()
	_fusil = Armeria.fusil()
	_fusil.name = "Fusil"
	var esq: Skeleton3D = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	for par: Array in [["Mano", "hand_r", _sable], ["Pecho", "spine_03", _fusil]]:
		var cuelga := BoneAttachment3D.new()
		cuelga.name = par[0]
		cuelga.bone_name = par[1]
		cuelga.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # va con el hueso, que se mueve en cada cuadro
		esq.add_child(cuelga)
		cuelga.add_child(par[2])


## Las tomas del personaje y, por encima, las del fusil, que solo mueven de cintura para arriba, y la embestida con el sable
func _prepara_animacion() -> void:
	var repro: AnimationPlayer = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	var raiz := repro.get_node(repro.root_node)
	var toma := repro.get_animation("idle")
	var arriba: Array[NodePath] = [raiz.get_path_to(_fusil), raiz.get_path_to(_fusil.get_node("Cerrojo"))]
	if _tomas_sable == null:
		var suyo: Node = load("res://personaje/marine_tomas.glb").instantiate()
		_tomas_sable = (suyo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library("")
		suyo.free()
		_tomas_fusil = PosesFusil.biblioteca(_fusil.get_parent().get_parent(), toma, arriba[0], arriba[1])
	repro.add_animation_library("sable", _tomas_sable)
	repro.add_animation_library("fusil", _tomas_fusil)
	super()
	for i in toma.get_track_count():
		if String(toma.track_get_path(i).get_concatenated_subnames()) in ARRIBA:
			arriba.append(toma.track_get_path(i))
	var arbol := _arbol.tree_root as AnimationNodeBlendTree
	_arbol.active = false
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
	arbol.connect_node("armado", 0, "toma_" + GESTOS[-1])
	arbol.connect_node("armado", 1, "punteria")
	var ultimo := "armado"
	for n: String in GESTOS_MARINE:
		var g: Array = GESTOS_MARINE[n]
		repro.get_animation(g[0]).loop_mode = Animation.LOOP_NONE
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
	_arbol.active = true
	for d: Dictionary in TecnicaSable.TAJOS + [TecnicaCarga.TOMA]:
		_recorta(repro, d)


## Esa toma empieza en su tramo bueno y va a su ritmo. El arbol es solo suyo: se dice una vez y vale siempre
func _recorta(repro: AnimationPlayer, d: Dictionary) -> void:
	var a := (_arbol.tree_root as AnimationNodeBlendTree).get_node(d["toma"]) as AnimationNodeAnimation
	a.use_custom_timeline = true
	a.stretch_time_scale = true
	a.timeline_length = repro.get_animation(a.animation).length / float(d["ritmo"])
	a.start_offset = float(d["desde"]) / float(d["ritmo"])


# ---------------------------------------------------------------- el arma

## Al azar, pero que no vayan todos con la misma
func _sortea(_tenia: String) -> String:
	var otros := get_tree().get_nodes_in_group(GRUPO).filter(func(n: Node) -> bool: return n is Marine and n != self)
	var con_fusil := otros.filter(func(n: Marine) -> bool: return n.arma == Arma.FUSIL).size()
	if otros.size() > 1 and con_fusil in [0, otros.size()]:
		return "fusil" if con_fusil == 0 else "sable"
	return ["sable", "fusil"].pick_random()


func _equipa(id: String) -> void:
	for t in repertorio.fisico:
		t.deja()
	arma = Arma.FUSIL if id == "fusil" else Arma.SABLE
	var suyas: Array[Tecnica] = []
	suyas.assign([TecnicaFusil.new(), TecnicaCulatazo.new()] if arma == Arma.FUSIL else [TecnicaSable.new(), TecnicaCarga.new()])
	repertorio.fisico = suyas
	repertorio.fruta.clear()
	repertorio.id_fruta = ""
	repertorio.nombre_fruta = ""
	repertorio.modo = Repertorio.Modo.FISICO
	_sable.visible = arma == Arma.SABLE
	_fusil.visible = arma == Arma.FUSIL
	encarado = false
	_encara = 0.0
	_arbol.set("parameters/armado/blend_amount", 1.0 if arma == Arma.FUSIL else 0.0)
	_arbol.set("parameters/punteria/blend_amount", 0.0)


func color() -> Color:
	return AZUL


func rotulo() -> String:
	return "Fusil" if arma == Arma.FUSIL else "Sable"


## Donde esta ahora la boca del fusil
func boca() -> Vector3:
	return _fusil.global_transform * Vector3(0.0, Armeria.BOCA, Armeria.ANIMA)


## Donde se abre el cerrojo, y hacia donde salta el casquillo
func recamara() -> Array[Vector3]:
	return [_fusil.global_transform * Vector3(0.02, 0.09, Armeria.ANIMA + 0.02), (_fusil.global_basis * Vector3(0.8, -0.1, 0.6)).normalized()]


func fogonazo() -> void:
	_fuego_t = FOGONAZO
	var f: Node3D = _fusil.get_node("Fogonazo")
	f.visible = true
	f.rotation.y = randf() * TAU
	f.scale = Vector3.ONE * randf_range(1.45, 1.8)
	Efectos.humo(get_parent(), boca() + global_basis.z * 0.12, Color(0.84, 0.84, 0.88), 5, 0.12, 1.3, 0.6, 0.8)


## Con el fusil en las manos no puede encogerse como los demas: lo soltaria. Y si esta apuntando, aguanta
func gesto(toma: String) -> void:
	if toma == "dano" and arma == Arma.FUSIL:
		if encarado:
			return
		toma = "fusil_encaja"
	super(toma)


## Un golpe de verdad le quita la punteria; un rasguno, no
func _al_recibir(cantidad: float) -> void:
	if encarado and cantidad >= DESCOMPONE:
		for t in repertorio.fisico:
			if t is TecnicaFusil:
				(t as TecnicaFusil).falla(self)
	super(cantidad)


func _anima(dt: float) -> void:
	super(dt)
	_encara = move_toward(_encara, 1.0 if encarado else 0.0, dt / ENCARA)
	_arbol.set("parameters/punteria/blend_amount", smoothstep(0.0, 1.0, _encara))
	if _fuego_t > 0.0:
		_fuego_t -= dt
		if _fuego_t <= 0.0:
			_fusil.get_node("Fogonazo").visible = false


# ---------------------------------------------------------------- como se mueve

func _piensa(dt: float) -> void:
	super(dt)
	if not puede_actuar():
		return
	var d := presa.global_position - global_position if presa != null else Vector3.ZERO
	d.y = 0.0
	if arma == Arma.FUSIL:
		if _usa == null:   # anda hacia donde haga falta sin darle la espalda
			apunta = atan2(d.x, d.z) if presa != null and _a_la_vista and d.length() < VIGILA else NAN
	else:
		postura(presa != null and d.length() < GUARDIA and _usa == null, 0.0, "sable/sable_guardia")


## Mientras no tenga nada listo, cada uno guarda la distancia que le conviene a su arma
func _ten_una_idea(lejos: float) -> void:
	super(lejos)
	if _idea == null:
		_plan = Tacticas.de("fusil") if arma == Arma.FUSIL else Tacticas.BASE.merged(RONDA, true)


## Con el fusil no va a buscar el cuerpo a cuerpo; pero si se le echan encima, primero el culatazo
func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if arma == Arma.FUSIL and (t is TecnicaCulatazo) != (lejos < ENCIMA and _culatazo_listo()):
		return 0.0
	return super(t, p, lejos)


func _culatazo_listo() -> bool:
	return repertorio.fisico[1].recarga <= 0.0


func _anda(lejos: float) -> void:
	if arma == Arma.FUSIL and _idea is TecnicaFusil and lejos < ENCIMA and _culatazo_listo():      # iba a disparar y se le han echado encima
		_ten_una_idea(lejos)
	super(lejos)
	if arma == Arma.FUSIL and lejos < VIGILA:
		entrada.vector = entrada.vector.limit_length(CALMA)


func _limpia() -> void:
	super()
	mira.quita()
	encarado = false
	_fusil.get_node("Fogonazo").visible = false


## Copia quieta de todo lo que pueden ensenar, para compilar los sombreadores durante la carga
static func muestra(padre: Node3D) -> void:
	padre.add_child(Armeria.sable())
	var f := Armeria.fusil()
	f.get_node("Fogonazo").visible = true
	padre.add_child(f)
	MiraMarine.muestra(padre)
	Bala.muestra(padre)
	TecnicaSable.ensena(padre)
