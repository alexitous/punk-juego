class_name Marine
extends Bot
## Marine: no tiene fruta. Pelea con un sable de abordaje o con un fusil de cerrojo, que se sortea cada vez que vuelve, y no ataca a otros marines.
## De que nivel viene, y si es raso o mando, lo dice Escalafon. La cabeza es la de cualquier bot (Cabeza) con lo que cambia al llevar cada arma
## (CabezaMarine); aqui, el cuerpo y las armas.

enum Arma { SABLE, FUSIL }

const BANDO := 2                       ## el de todos los marines
const RASO := 45.0                     ## su vida: menos de la mitad que un rival con fruta
const ROJO := Color(0.80, 0.16, 0.18)  ## panuelo, borla y cinta
const AZUL := Color(0.24, 0.34, 0.62)  ## su humo y su ficha
const OCRE := Color(0.58, 0.40, 0.18)  ## los de un contrabandista
const DESCOMPONE := 8.0                ## un golpe de tanto dano le quita la punteria
const CORPULENCIA := 0.24              ## para su puntuacion: menos de la mitad de vida y de pegada que un jugador que empieza
const MANEJA := 0.02                   ## y lo que sabe de su arma, de 0 a 1

var arma := Arma.SABLE
var ropa := "marine"                   ## de quien va vestido (Uniforme): la tropa de cada isla
var nombre := ""                       ## el del mando que manda en una isla (Islas: `cabo`); los demas llevan su grado
var mando := false                     ## no es un raso: sabe pelear (Escalafon)
var manda := false                     ## es quien manda en un barco (Islas.CUBIERTAS: `manda`): siempre un mando, vestido como diga `viste_manda`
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


func _ready() -> void:
	add_child(mira)
	super()


## Lleva siempre las dos armas y se ve una: asi cambiar no cuesta nada
func _carga_modelo() -> void:
	if manda:
		ropa = Islas.ficha(Escenario.actual.datos.id)["viste_manda"]
	_piel = Uniforme.pintura(ropa)
	_piel.set_shader_parameter("color_zona", _panuelo())
	_modelo = Uniforme.viste(_piel, ropa)
	_pinturas = [_piel]
	arsenal.cuelga(_modelo)


## El color del panuelo: dorado el de un mando
func _panuelo() -> Color:
	return Escalafon.ORO if mando else Uniforme.TINTE.get(ropa, ROJO)


## Las tomas del personaje y, por encima, las de sus armas
func _prepara_animacion() -> void:
	arsenal.toma_bibliotecas(_modelo)
	super()
	arsenal.engancha(_arbol, true)


# ---------------------------------------------------------------- el arma

## Al azar, pero que no vayan todos con la misma
func _sortea(_tenia: String) -> String:
	if Escenario.actual != null and Escenario.actual.datos != null:
		var de_aqui: String = Islas.ficha(Escenario.actual.datos.id).get("arma", "")
		if de_aqui != "":
			return de_aqui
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
	_piel.set_shader_parameter("color_zona", _panuelo())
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


## Con lo suyo en la mano, o guardado
func desenvaina(si: bool) -> void:
	arsenal.empunna((Arsenal.FUSIL if arma == Arma.FUSIL else Arsenal.SABLE) if si else Arsenal.NADA)


func color() -> Color:
	return OCRE if ropa == "contrabandista" else AZUL


func rotulo() -> String:
	return "Fusil" if arma == Arma.FUSIL else "Sable"


## Lo que se lee encima de un mando: su grado. Los rasos no llevan nada
func cargo() -> String:
	return "" if not mando else (nombre if nombre != "" else FichaPoder.grado(poderio()))


## Un golpe de verdad le quita la punteria; un rasguno, no
func _al_recibir(cantidad: float) -> void:
	if encarado and cantidad >= DESCOMPONE:
		for t in repertorio.fisico:
			if t is TecnicaFusil:
				(t as TecnicaFusil).falla(self)
	super(cantidad)


func _nueva_cabeza() -> Cabeza:
	return CabezaMarine.new(self)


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
