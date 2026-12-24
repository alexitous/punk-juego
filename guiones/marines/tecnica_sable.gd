class_name TecnicaSable
extends Tecnica
## Tajos de sable: hasta tres seguidos, y el ultimo cae desde arriba y empuja. Van mas despacio que los de una fruta: se ven venir.
## Los marines los dan siempre igual. Los de quien ha aprendido a usarlo cambian con sus talentos: ritmo, compas, desenvaine y media luna.

const ALCANCE := 1.80            ## metros, de centro a centro
const COSENO := 0.42             ## el de medio arco: barre 130 grados
const BUSCA := 3.2
const PODER := 1                 ## acero corriente: casi cualquier ataque de fruta puede con el
const PASO := 0.30
const SALE := 0.10               ## segundos antes del golpe en que la hoja ya puede chocar
const ESPERA := 1.2              ## al acabar la cadena
const ESPERA_PROPIA := 0.8       ## la de quien juega

## Como los de TecnicaFilo: segundos de la animacion en que da, en que se ve la estela, en que vale el siguiente toque y en que se corta
const TAJOS: Array[Dictionary] = [
	{"toma": "tajo1", "desde": 0.0, "ritmo": 0.70, "golpe": 0.228, "estela": [0.170, 0.305], "encadena": 0.350, "acaba": 0.43, "dano": 5.0, "empuje": 1.8, "lado": 0.8},
	{"toma": "tajo2", "desde": 0.0, "ritmo": 0.74, "golpe": 0.243, "estela": [0.192, 0.312], "encadena": 0.370, "acaba": 0.48, "dano": 5.0, "empuje": 1.8, "lado": -0.8},
	{"toma": "tajo3", "desde": 0.06, "ritmo": 1.15, "golpe": 0.660, "estela": [0.600, 0.750], "encadena": 9.0, "acaba": 1.02, "dano": 9.0, "empuje": 6.5, "lado": 0.2},
]

static var _caminos := {}

var tajos := TAJOS               ## los suyos: los de quien juega van al ritmo de sus talentos
var _ritmo := 0.0                ## el que llevan puesto
var _paso := 0
var _s := 0.0                    ## segundo de la animacion
var _cola := 0
var _a_compas := false           ## el ultimo toque ha caido justo cuando el tajo daba
var _dado := false
var _ficha: Choque.Ataque


func _init() -> void:
	super("sable", "Sable")
	rama = Autoria.ESPADAS
	espera = ESPERA


func puede() -> bool:
	return lista and recarga <= 0.0      # en medio de un tajo guarda el toque para el siguiente


func pulsa(quien: Luchador) -> void:
	if activa:
		_cola = mini(_cola + 1, TAJOS.size() - 1 - _paso)
		var fuera := (_s - float(tajos[_paso]["golpe"])) / float(tajos[_paso]["ritmo"])
		_a_compas = fuera > -float(RamaEspadas.N["compas_antes"]) and fuera < float(RamaEspadas.N["compas_despues"])
	else:
		_cola = 0
		_a_compas = false
		_empieza(quien as Jugador, 0)


## Por que tajo de la cadena va, desde el 0; -1 si no esta dando ninguno
func va_por() -> int:
	return _paso if activa else -1


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


## Quien ha aprendido a usar el sable lleva los tajos a su ritmo, con sus propios nodos del arbol de animaciones
func _afina(m: Jugador) -> void:
	if m is Marine:
		return
	var ritmo := m.dotes.ritmo_sable() if m.dotes != null else 1.0
	if ritmo == _ritmo:
		return
	_ritmo = ritmo
	tajos = []
	for d in TAJOS:
		var x := d.merged({"toma": "s_" + String(d["toma"]), "ritmo": float(d["ritmo"]) * ritmo}, true)
		tajos.append(x)
		m.arsenal.recorta(x)


## Otra tecnica ha puesto los mismos nodos a su ritmo
func olvida_ritmo() -> void:
	_ritmo = 0.0


func _empieza(m: Jugador, i: int) -> void:
	if activa:
		m.deja_gesto(tajos[_paso]["toma"])
	activa = true
	_paso = i
	_dado = false
	_afina(m)
	if m.dotes != null:
		_con_dotes(m, i)
	var d := tajos[i]
	_s = float(d["desde"]) - float(d["ritmo"]) / Engine.physics_ticks_per_second      # la animacion sale un paso despues
	_ficha = Choque.suelto(m, "sable", PODER, _anula.bind(m), Choque.GOLPE)
	m.encara(BUSCA)
	m.gesto(d["toma"])
	estela(m, d, self)


## A compas, de salida tras un rato envainado...
func _con_dotes(m: Jugador, i: int) -> void:
	m.dotes.a_compas = i > 0 and _a_compas and m.dotes.t.v("compas") > 0.0
	m.dotes.de_salida = i == 0 and m.dotes.t.tiene("desenvaine") and m.dotes.sin_sable >= float(RamaEspadas.N["desenvaine_espera"])
	m.dotes.sin_sable = 0.0
	if m.dotes.a_compas:
		Efectos.chispas(m.get_parent(), m.pecho() + m.global_basis.z * 0.9, Vector3.UP, RamaEspadas.ACTIVA, 5)
	if m.dotes.de_salida:
		m.encara(5.0)
		var b := m.blanco(6.0)
		var lejos := m.global_position.distance_to(b.global_position) - 1.2 if b != null else float(RamaEspadas.N["desenvaine_salto"])
		m.empuje += Vector3(sin(m._encarar), 0.0, cos(m._encarar)) * sqrt(32.0 * clampf(lejos, 0.0, RamaEspadas.N["desenvaine_salto"]))
		Efectos.aro(m.get_parent(), m.global_position, 1.3, RamaEspadas.COLOR, 0.35)


func _anula(punto: Vector3, _por: Choque.Ataque, m: Jugador) -> void:
	_dado = true
	_cola = 0
	Choque.recula(m, punto)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var m := quien as Jugador
	var d := tajos[_paso]
	var antes := _s
	_s += dt * float(d["ritmo"])
	var golpe: float = d["golpe"]
	if not _dado and _s >= golpe - SALE:
		if antes < golpe - SALE:
			m.empuje += m.global_basis.z * 2.6      # un paso con cada tajo
		_ficha.arco(m.global_position, m.global_basis.z, ALCANCE + 0.2, COSENO)
	if not _dado and _s >= golpe:
		_dado = true
		if _ficha.ahora():
			_ficha.vivo = false
			m.camara.sacude(0.012, 0.15)
			pega(m, ALCANCE, COSENO, d["dano"], d["empuje"], _ficha, Callable(), float(d["lado"]))
			if _paso == 2 and m.dotes != null and m.dotes.t.tiene("medialuna"):
				MediaLuna.lanza(m, float(d["dano"]) * float(RamaEspadas.N["medialuna_parte"]), RamaEspadas.N["medialuna_lejos"], 0.8, RamaEspadas.N["medialuna_poder"], "medialuna")
	if _cola > 0 and _s >= d["encadena"]:
		_cola -= 1
		_empieza(m, _paso + 1)
	elif _s >= d["acaba"]:
		_acaba(m)


func _acaba(m: Jugador) -> void:
	activa = false
	_cola = 0
	m.deja_gesto(tajos[_paso]["toma"])
	espera = ESPERA if m is Marine else ESPERA_PROPIA
	recarga = espera if _paso == TAJOS.size() - 1 else 0.35


func paso() -> float:
	return PASO


## Hiere a los que haya delante, salvo a los que tapa una pared o una barrera. Lo usan todos sus golpes
static func pega(m: Jugador, alcance: float, coseno: float, dano: float, fuerza: float, ficha: Choque.Ataque, y_ademas := Callable(), lado := 0.0) -> int:
	var dados := 0
	for e in Cuchillas.al_alcance(m, alcance + 0.1, coseno):
		if Barrera.detiene(m.get_tree(), m.pecho(), e.pecho(), 0.0, m, 1.0, ficha) != null:
			continue
		var hacia := e.global_position - m.global_position
		hacia.y = 0.0
		hacia = hacia.normalized() if hacia.length() > 0.05 else m.global_basis.z
		e.recibe(dano, hacia + m.global_basis.x * lado, fuerza)
		Efectos.chispas(m.get_parent(), e.pecho() - hacia * e.radio * 0.8, (Vector3.UP * 0.4 - hacia).normalized(), Color(1.0, 0.93, 0.72), 9)
		if y_ademas.is_valid():
			y_ademas.call(e)
		dados += 1
	return dados


# ---------------------------------------------------------------- la estela

## El camino de la hoja en esa toma: sale de las curvas de los huesos, como la del Filo
static func camino(m: Jugador, d: Dictionary) -> Dictionary:
	var toma := ((m._arbol.tree_root as AnimationNodeBlendTree).get_node(d["toma"]) as AnimationNodeAnimation).animation
	if not _caminos.has(toma):
		var repro: AnimationPlayer = m._modelo.find_children("*", "AnimationPlayer", true, false)[0]
		_caminos[toma] = {"malla": TecnicaFilo._pincelada(Hoja.new(m, repro.get_animation(toma), "hand_r"), d)}
	return _caminos[toma]


static func estela(m: Jugador, d: Dictionary, de: Tecnica) -> void:
	var e := Estela.new()
	e.quien = m
	e.tecnica = de
	e.dato = d
	e.camino = camino(m, d)
	m.get_parent().add_child(e)


## Un punto de la hoja en cada momento. Las medidas llegan en largos de la cuchilla de Forja
class Hoja:
	extends TecnicaFilo.Brazo

	func punta(t: float, y := Cuchillas.LARGO) -> Vector3:
		var u := y / Cuchillas.LARGO
		return en(t) * (Arsenal.en_mano() * Vector3(Armeria._eje(minf(u, 1.0)), Armeria.GUARDA + Armeria.HOJA * u, 0.0))


## La pincelada del Filo, de acero en vez de al rojo
class Estela:
	extends TecnicaFilo.Estela

	var tecnica: Tecnica

	## Si lo matan o lo aturden a medio tajo, la animacion no llega nunca al final: la estela se apaga por su cuenta, o se quedaria colgada en el aire
	func _process(dt: float) -> void:
		if _fin < 0.0 and (not is_instance_valid(quien) or not tecnica.activa):
			if not visible or not is_instance_valid(quien):
				queue_free()
				return
			_fin = 0.0
		super(dt)

	func _ready() -> void:
		super()
		for c: Array in [["tinta", Color(0.10, 0.13, 0.24)], ["rojo", Color(0.30, 0.42, 0.70)], ["naranja", Color(0.66, 0.79, 0.95)], ["amarillo", Color(0.97, 0.99, 1.0)]]:
			_pintura.set_shader_parameter(c[0], c[1])


## Durante la carga no hay ningun marine todavia: vale cualquier malla con la misma pintura
static func ensena(padre: Node3D) -> void:
	for n in padre.get_tree().get_nodes_in_group(Luchador.GRUPO):
		if n is Jugador:
			var e := Estela.new()
			e.camino = TecnicaFilo.camino(n, 0)
			padre.add_child(e)
			e.set_process(false)
			e.visible = true
			return


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["sable"], p, r, col)


func muestra(padre: Node3D) -> void:
	ensena(padre)
	MediaLuna.muestra(padre)
