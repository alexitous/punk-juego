class_name Marine
extends Bot
## Marine: no tiene fruta. Pelea con un sable de abordaje o con un fusil de cerrojo, que se sortea cada vez que vuelve, y no ataca a otros marines.
## De que nivel viene, y si es raso o mando, lo dice Escalafon.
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
const DESCOMPONE := 8.0                ## un golpe de tanto dano le quita la punteria
const RESUELLO := Vector2(1.1, 2.5)    ## segundos entre un ataque y el siguiente: mas que un rival con fruta, que ellos vienen de tres en tres
const RONDA := {"desde": 2.0, "hasta": 4.5}     ## metros a los que da vueltas el del sable mientras recobra el aliento
const CORPULENCIA := 0.24              ## para su puntuacion: menos de la mitad de vida y de pegada que un jugador que empieza
const MANEJA := 0.02                   ## y lo que sabe de su arma, de 0 a 1

var arma := Arma.SABLE
var mando := false                     ## no es un raso: sabe pelear (Escalafon)
# las armas las lleva Arsenal, como las de quien juega
var encarado: bool:                    ## el fusil en la cara
	get:
		return arsenal.encarado
	set(v):
		arsenal.encarado = v
var mira: MiraMarine:
	get:
		return arsenal.mira
var _sable: MeshInstance3D:
	get:
		return arsenal.sable
var _fusil: MeshInstance3D:
	get:
		return arsenal.fusil


func _init() -> void:
	super()
	arsenal = Arsenal.new(self)
	corpulencia = CORPULENCIA
	bando = BANDO
	salud = RASO
	cede = 0.0
	respiro = RESUELLO


func _ready() -> void:
	add_child(mira)
	super()


## Lleva siempre las dos armas y se ve una: asi cambiar no cuesta nada
func _carga_modelo() -> void:
	_piel = Uniforme.pintura()
	_piel.set_shader_parameter("color_zona", ROJO)
	_modelo = Uniforme.viste(_piel)
	_pinturas = [_piel]
	arsenal.cuelga(_modelo)


## Las tomas del personaje y, por encima, las de sus armas
func _prepara_animacion() -> void:
	arsenal.toma_bibliotecas(_modelo)
	super()
	arsenal.engancha(_arbol, true)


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
	arsenal.empunna(Arsenal.FUSIL if arma == Arma.FUSIL else Arsenal.SABLE)
	Escalafon.prepara(self)
	_piel.set_shader_parameter("color_zona", Escalafon.ORO if mando else ROJO)
	cambia_poderio()


## Lo que haya aprendido va con el arma que lleva, y las suyas de siempre siguen siendo las primeras: no cambia de postura
func _pon_posturas() -> void:
	var suyas: Array[Tecnica] = repertorio.fisico.slice(0, 2)
	for r: Script in [RamaEspadas, RamaFuego]:
		for id: String in r.TECNICAS:
			if talentos != null and talentos.tiene(id):
				var nueva: Tecnica = r.tecnica(id)
				if suyas.all(func(t: Tecnica) -> bool: return t.id != nueva.id):
					suyas.append(nueva)
	repertorio.fisico = suyas


## Lo que sabe es manejar su arma
func ficha() -> FichaPoder:
	var f := super()
	var suya := Autoria.FUEGO if arma == Arma.FUSIL else Autoria.ESPADAS
	f.ramas[suya] = maxf(MANEJA, f.ramas.get(suya, 0.0))
	return f


func color() -> Color:
	return AZUL


func rotulo() -> String:
	return "Fusil" if arma == Arma.FUSIL else "Sable"


## Lo que se lee encima de un mando: su grado. Los rasos no llevan nada
func cargo() -> String:
	return FichaPoder.grado(poderio()) if mando else ""


## Un golpe de verdad le quita la punteria; un rasguno, no
func _al_recibir(cantidad: float) -> void:
	if encarado and cantidad >= DESCOMPONE:
		for t in repertorio.fisico:
			if t is TecnicaFusil:
				(t as TecnicaFusil).falla(self)
	super(cantidad)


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
	arsenal.limpia()


## Copia quieta de todo lo que pueden ensenar, para compilar los sombreadores durante la carga
static func muestra(padre: Node3D) -> void:
	padre.add_child(Armeria.sable())
	var f := Armeria.fusil()
	f.get_node("Fogonazo").visible = true
	padre.add_child(f)
	MiraMarine.muestra(padre)
	Bala.muestra(padre)
	TecnicaSable.ensena(padre)
