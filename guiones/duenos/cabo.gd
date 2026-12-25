class_name Cabo
extends Dueno
## El que manda en una isla sin tener fruta. Pelea con el sable y da ordenes con la tropa que haya alrededor, que las cumple. Cada orden se oye un momento antes de
## que nadie se mueva y tiene su color, como los ataques de los demas duenos: los fusiles tiran a la vez (y nunca sin orden), los sables cargan, llegan refuerzos o revientan los
## barrenos que tiene enterrados. Aturdido a media orden, no la da. Sus tajos no se cantan: son los de cualquiera. Cuando cae, los suyos se van.

const ORDENES := {
	"apunten": {"grito": "¡Apunten!", "tinte": 2, "postura": "apunta", "peso": 1.2},
	"carguen": {"grito": "¡Carguen!", "tinte": 3, "postura": "apunta", "peso": 1.1},
	"refuerzos": {"grito": "¡Refuerzos!", "tinte": 0, "postura": "invoca", "peso": 1.7},
	"barrenos": {"grito": "¡Barrenos!", "tinte": 1, "postura": "invoca", "peso": 1.5},
}
const AVISA: Array[float] = [1.0, 0.85, 0.7]      ## segundos desde que la da hasta que la cumplen, en cada fase
const CADA: Array[Vector2] = [Vector2(3.6, 5.0), Vector2(3.0, 4.4), Vector2(2.2, 3.4)]      ## entre dos ordenes
const CORTADA := 2.5           ## segundos que tarda en dar otra si le han cortado una
const CUANTOS: Array[int] = [3, 4, 6]             ## barrenos de una vez
const RISTRA := 0.12           ## segundos entre dos de ellos
const HASTA := 9.5             ## metros al centro de su pista hasta los que hay barrenos enterrados
const LLAMADAS := ["¡Alto! ¡Zona de obras!", "¡Aquí no pasa nadie!", "¡Esa luna ya tiene dueño!", "¡Largo de mi zanja!"]

var orden := ""                ## la que esta dando
var cortadas := 0              ## las que no ha llegado a dar (pruebas)
var solo_esta := ""            ## pruebas: no da otra

var _aviso := 0.0
var _toca := 3.0               ## segundos hasta la siguiente
var _ultima := ""
var _turno := 0


func _init() -> void:
	super()
	nombre = "El cabo"
	corto = "El cabo"
	primera = "sable"
	a_solas = false
	salud = 400.0
	pesa = {"sable": 0.9, "carga": 1.0, "barreno": 1.2}      # equilibrio_dueno: con su tropa, 35 s; quien no esquiva nada le gana ocho de cada diez veces a niveles 9 y 11
	arsenal = Arsenal.new(self)


func _ready() -> void:
	add_child(arsenal.mira)
	super()


# ---------------------------------------------------------------- el cuerpo: el de un marine con el panuelo dorado

func _carga_modelo() -> void:
	_piel = Uniforme.pintura("marine")
	_piel.set_shader_parameter("color_zona", Escalafon.ORO)
	_modelo = Uniforme.viste(_piel, "marine")
	_pinturas = [_piel]
	arsenal.cuelga(_modelo)


func _prepara_animacion() -> void:
	arsenal.toma_bibliotecas(_modelo)
	super()
	arsenal.engancha(_arbol, true)


func _equipa(_id: String) -> void:
	for t in repertorio.fisico:
		t.deja()
	var suyas: Array[Tecnica] = [TecnicaSable.new(), TecnicaCarga.new()]
	repertorio.fisico = suyas
	repertorio.fruta.clear()
	repertorio.id_fruta = ""
	repertorio.nombre_fruta = ""
	repertorio.modo = Repertorio.Modo.FISICO
	arsenal.empunna(Arsenal.SABLE)
	cambia_poderio()


## Con lo que aprende no cambia de postura: sigue con el sable en la mano
func _pon_posturas() -> void:
	pass


func _aprende(t: Talentos) -> void:
	t.sigue_plan(Escalafon._plan(RamaEspadas, false))      # sin sus tecnicas: la primera pone el sable a la altura de una fruta, y el no viene solo
	# ni temple: al azar, unas visitas esquivaba y otras no caia a la primera, y eso no se puede aprender a leer


func _nueva_cabeza() -> Cabeza:
	return CabezaCabo.new(self)


func color() -> Color:
	return Marine.AZUL


func _limpia() -> void:
	super()
	arsenal.limpia()


# ---------------------------------------------------------------- las ordenes

## Los suyos que andan por ahi, en pie o caidos
func tropa(en_pie_: bool) -> Array:
	return get_tree().get_nodes_in_group(GRUPO).filter(func(n: Node) -> bool: return n is Marine and (n as Marine).bando == bando and (n as Marine).en_pie() == en_pie_)


func _con(arma: Marine.Arma) -> Array:
	return tropa(true).filter(func(m: Marine) -> bool: return m.arma == arma)


## Los pone a sus ordenes. Tambien a los que lleguen despues
func _alista() -> void:
	for m: Marine in tropa(true):
		(m.cabeza as CabezaMarine).jefe = self


func _physics_process(dt: float) -> void:
	super(dt)
	if not espera and en_pie():
		_manda(dt * tempo)


func _manda(dt: float) -> void:
	var f := mini(fase, AVISA.size() - 1)
	if orden != "":
		if not puede_actuar():
			_corta_la_orden()
			return
		_aviso -= dt
		if _aviso <= 0.0:
			var cual := orden
			orden = ""
			postura(false)
			_toca = randf_range(CADA[f].x, CADA[f].y)
			_cumplen(cual)
		return
	_toca -= dt
	if _toca > 0.0 or not puede_actuar() or _usa != null or presa == null:
		return
	orden = _que_toca()
	if orden == "":
		_toca = 0.6
		return
	_ultima = orden
	_aviso = AVISA[f]
	cantados[orden] = cantados.get(orden, 0) + 1
	postura(true, 0.0, ORDENES[orden]["postura"])
	canta.emit(ORDENES[orden]["grito"], TINTES[ORDENES[orden]["tinte"]], _aviso + 0.3)


func _corta_la_orden() -> void:
	orden = ""
	cortadas += 1
	postura(false)
	_toca = CORTADA
	corta_la_frase()


## Solo da ordenes que alguien pueda cumplir, y no dos veces seguidas la misma si hay otra
func _que_toca() -> String:
	var pueden: Array[String] = []
	if not _con(Marine.Arma.FUSIL).is_empty():
		pueden.append("apunten")
	if not _con(Marine.Arma.SABLE).is_empty():
		pueden.append("carguen")
	if tropa(false).size() >= (2 if fase == 0 else 1):
		pueden.append("refuerzos")
	if fase > 0 or tropa(true).is_empty():
		pueden.append("barrenos")
	if solo_esta != "":
		return solo_esta if solo_esta in pueden else ""
	if pueden.size() > 1:
		pueden.erase(_ultima)
	var total := 0.0
	for o in pueden:
		total += float(ORDENES[o]["peso"])
	var x := randf() * total
	for o in pueden:
		x -= float(ORDENES[o]["peso"])
		if x <= 0.0:
			return o
	return ""


func _cumplen(cual: String) -> void:
	usadas[cual] = usadas.get(cual, 0) + 1
	match cual:
		"apunten":
			for m: Marine in _con(Marine.Arma.FUSIL):
				m.cabeza.manda(m.repertorio.fisico[0], presa)
		"carguen":
			for m: Marine in _con(Marine.Arma.SABLE):
				m.cabeza.manda(m.repertorio.fisico[1], presa)
		"refuerzos":
			for m: Marine in tropa(false):
				m.acude()
			_alista()
		"barrenos":
			_barrenos(presa.global_position)


## Uno, debajo de su presa; los demas, repartidos por la pista. Entre dos siempre queda por donde salir
func _barrenos(bajo: Vector3) -> void:
	var centro := pista if pista.is_finite() else global_position
	var puestos: Array[Vector3] = [Vector3(bajo.x, 0.0, bajo.z)]
	for k in 60:
		if puestos.size() >= CUANTOS[mini(fase, CUANTOS.size() - 1)]:
			break
		var p := centro + Vector3(HASTA * sqrt(randf()), 0.0, 0.0).rotated(Vector3.UP, randf() * TAU)
		if puestos.all(func(q: Vector3) -> bool: return q.distance_to(p) > Barreno.RADIO * 2.0 + 0.9) and (Escenario.actual == null or Escenario.actual.libre(p, 0.3)):
			puestos.append(p)
	for i in puestos.size():
		Barreno.pon(self, puestos[i], RISTRA * i)


# ---------------------------------------------------------------- lo que dice

func llama() -> void:
	dice(LLAMADAS[_turno % LLAMADAS.size()], 2.0)
	_turno += 1


func empieza() -> void:
	super()
	_toca = 3.0
	_alista.call_deferred()      # cuando esten todos
	dice("¡Escuadra, a formar!", 1.5)


func lo_deja() -> void:
	dice("¡Y no vuelvas por aquí!", 2.0)


func gana() -> void:
	dice("¡Resuelto! ¡Todos al tajo!", 2.4)


func _cambia(cual: int) -> void:
	if orden != "":
		_corta_la_orden()
	_toca = 1.8
	_ultima = "refuerzos" if cual == 1 else "barrenos"
	dice("¡Sacad la pólvora!" if cual == 1 else "¡A mí, todos!", 1.5)


func consejo(cual: int) -> String:
	return "Mira al suelo: donde se cierra un aro, revienta." if cual == 1 else ""


func a_su_sitio(donde: Vector3) -> void:
	orden = ""
	postura(false)
	super(donde)


func _se_cae(dt: float) -> void:
	var antes := _caido_t
	super(dt)
	if antes < 0.02 and _caido_t >= 0.02:
		orden = ""
		postura(false)
	if antes < 0.7 and _caido_t >= 0.7:
		canta.emit("¡Retirada...!", NEUTRO, 2.2)


## Lo que puede sacar, para compilar los sombreadores durante la carga
static func muestra(padre: Node3D) -> void:
	Barreno.muestra(padre)
