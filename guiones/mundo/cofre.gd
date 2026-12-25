class_name Cofre
extends Node3D
## El cofre de una isla. Al acercarse quien juega se abre solo y le da un punto de talento, una vez por partida; despues se queda abierto y vacio.
## Su sitio y hacia donde mira van en la ficha de la isla: Islas.HECHAS[...]["cofre"] y, si no es al sur, ["cofre_mira"].

const CERCA := 2.1             ## metros a los que se abre
const TARDA := 0.55            ## segundos que tarda la tapa
const ABIERTA := deg_to_rad(-112.0)
const LLAMA := 2.6             ## segundos entre dos saltitos de la tapa mientras nadie lo abre
const ANCHO := 0.94
const ALTO := 0.44
const FONDO := 0.60
const ORO := Color(0.98, 0.80, 0.30)

static var _caja: ArrayMesh
static var _tapa: ArrayMesh
static var _dentro: ArrayMesh

var isla := ""
var quien: Jugador
var abierto := false
var botin: Callable            ## el de un barco: lo abre quien lo pone (`abre`) y llama a esto en vez de dar un punto

var _bisagra := Node3D.new()
var _monton: MeshInstance3D
var _t := -1.0                 ## segundos desde que empezo a abrirse
var _reloj := 0.0
var _mirado := false


static func pon(padre: Node3D, cual: String, donde: Vector3, mira: float, j: Jugador) -> Cofre:
	var c := Cofre.new()
	c.isla = cual
	c.quien = j
	c.position = donde
	c.rotation.y = mira
	padre.add_child(c)
	return c


## De madera con flejes de laton, y dentro un monton que brilla
static func _forja() -> void:
	if _caja != null:
		return
	var f := Forjado.new()
	var y := ALTO * 0.5 + 0.03
	for s: float in [-1.0, 1.0]:      # hueco: cuatro tablas, forradas por dentro
		f.caja("madera", Vector3(ANCHO, ALTO, 0.05), Forjado.en(Vector3(0.0, y, s * (FONDO * 0.5 - 0.025))), 0.010)
		f.caja("madera", Vector3(0.05, ALTO, FONDO - 0.08), Forjado.en(Vector3(s * (ANCHO * 0.5 - 0.025), y, 0.0)), 0.010)
		f.caja("cuero", Vector3(ANCHO - 0.08, ALTO - 0.02, 0.02), Forjado.en(Vector3(0.0, y, s * (FONDO * 0.5 - 0.055))), 0.002)
		f.caja("cuero", Vector3(0.02, ALTO - 0.02, FONDO - 0.10), Forjado.en(Vector3(s * (ANCHO * 0.5 - 0.055), y, 0.0)), 0.002)
		f.caja("laton_osc", Vector3(ANCHO + 0.03, 0.05, 0.075), Forjado.en(Vector3(0.0, ALTO + 0.005, s * (FONDO * 0.5 - 0.025))), 0.010)
		f.caja("laton_osc", Vector3(0.075, 0.05, FONDO - 0.08), Forjado.en(Vector3(s * (ANCHO * 0.5 - 0.022), ALTO + 0.005, 0.0)), 0.010)
		f.caja("laton_osc", Vector3(0.05, 0.05, 0.26), Forjado.en(Vector3(s * (ANCHO * 0.5 + 0.045), ALTO * 0.62, 0.0)), 0.014)      # asas
		for x: float in [-0.36, 0.0, 0.36]:
			f.caja("laton", Vector3(0.085, ALTO - 0.03, 0.03), Forjado.en(Vector3(x, y - 0.01, s * (FONDO * 0.5 + 0.004))), 0.008)
	f.caja("madera_osc", Vector3(ANCHO + 0.05, 0.07, FONDO + 0.05), Forjado.en(Vector3(0.0, 0.035, 0.0)), 0.014)
	f.caja("cuero", Vector3(ANCHO - 0.10, 0.02, FONDO - 0.10), Forjado.en(Vector3(0.0, 0.085, 0.0)), 0.002)
	_caja = Armeria._una(f)
	var g := Forjado.new()
	var de_lado := func(x: float) -> Transform3D: return Forjado.en(Vector3(x, 0.0, FONDO * 0.5), Vector3(0.0, 90.0, 0.0))      # la silueta mira a un lado y se alarga a lo ancho
	g.placa("madera", _arco(FONDO * 0.5, 0.27), ANCHO, de_lado.call(0.0), 0.014)
	for x: float in [-0.36, 0.0, 0.36]:
		g.placa("laton", _arco(FONDO * 0.5 + 0.018, 0.29), 0.085, de_lado.call(x), 0.010)
	g.caja("cuero", Vector3(ANCHO - 0.10, 0.02, FONDO - 0.10), Forjado.en(Vector3(0.0, -0.006, FONDO * 0.5)), 0.002)
	g.caja("laton_osc", Vector3(0.17, 0.19, 0.05), Forjado.en(Vector3(0.0, -0.01, FONDO + 0.02)), 0.014)      # la cerradura, que cuelga de la tapa
	g.caja("pavon", Vector3(0.035, 0.07, 0.02), Forjado.en(Vector3(0.0, -0.02, FONDO + 0.045)), 0.004)
	_tapa = Armeria._una(g)
	var h := Forjado.new()
	var bola := SphereMesh.new()
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 14
	bola.rings = 7
	h.suma("laton", bola, Forjado.en(Vector3(0.0, ALTO - 0.10, 0.0), Vector3.ZERO, Vector3(ANCHO * 0.80, 0.26, FONDO * 0.72)))
	for i in 11:      # monedas de canto y tumbadas, siempre las mismas
		var a := 2.4 * i
		var r := 0.10 + 0.022 * i
		h.torno("laton", PackedVector2Array([Vector2(0.0, -0.010), Vector2(0.060, -0.010), Vector2(0.060, 0.010), Vector2(0.0, 0.010)]), Forjado.en(Vector3(cos(a) * r * 1.15, ALTO + 0.035 - r * 0.22, sin(a) * r * 0.62), Vector3(62.0 * sin(i * 1.7), 37.0 * i, 58.0 * cos(i * 2.3))), 12)
	_dentro = Armeria._una(h)


## Media luna de la tapa, vista de lado: plana por abajo
static func _arco(medio: float, sube: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 11:
		var a := PI * i / 10.0
		p.append(Vector2(cos(a) * medio, sin(a) * sube))
	return p


func _ready() -> void:
	_forja()
	add_child(Armeria._nodo(_caja, Armeria.pintura()))
	_monton = Armeria._nodo(_dentro, Armeria.fuego())
	add_child(_monton)
	_bisagra.position = Vector3(0.0, ALTO + 0.03, -FONDO * 0.5)
	add_child(_bisagra)
	_bisagra.add_child(Armeria._nodo(_tapa, Armeria.pintura()))
	_reloj = randf() * LLAMA
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Escenario.CAPA_PAREDES
	var forma := CollisionShape3D.new()
	var q := BoxShape3D.new()
	q.size = Vector3(ANCHO, 0.8, FONDO)
	forma.shape = q
	forma.position.y = 0.4
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _process(dt: float) -> void:
	if quien == null or quien.progreso == null:
		return
	if not _mirado:      # la partida se lee despues de poner la isla
		_mirado = true
		if not botin.is_valid() and quien.progreso.cofres.has(isla):
			abierto = true
			_monton.visible = false
			_bisagra.rotation.x = ABIERTA
			set_process(false)
			return
	if _t >= 0.0:
		_t += dt
		var u := minf(1.0, _t / TARDA)
		_bisagra.rotation.x = ABIERTA * (1.0 - pow(1.0 - u, 3.0)) * (1.0 + 0.10 * sin(u * PI))
		if _t > 1.6:
			_monton.scale = Vector3.ONE * maxf(0.01, 1.0 - (_t - 1.6) / 0.35)      # se lo lleva
			if _t > 1.95:
				_monton.visible = false
				set_process(false)
		return
	_reloj += dt
	var salta := fmod(_reloj, LLAMA)
	_bisagra.rotation.x = -0.13 * absf(sin(salta / 0.42 * TAU)) * (1.0 - salta / 0.42) if salta < 0.42 else 0.0
	if not botin.is_valid() and quien.en_pie() and not quien.preso and not quien.de_viaje and Vector2(quien.global_position.x - global_position.x, quien.global_position.z - global_position.z).length() < CERCA:
		_abre()


func _abre() -> void:
	abierto = true
	_t = 0.0
	Sonido.toca("cofre", global_position)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.03, 2.2, ORO, 0.6, 0.26)
	Efectos.chispas(get_parent(), global_position + Vector3.UP * (ALTO + 0.15), Vector3.UP, ORO, 30)
	quien.camara.sacude(0.03, 0.2)
	if botin.is_valid():
		botin.call()
	else:
		quien.progreso.abre_cofre(isla)


func abre() -> void:
	if not abierto:
		_abre()


## Copia quieta, para que su sombreador este hecho antes de llegar
static func muestra(padre: Node3D) -> void:
	_forja()
	padre.add_child(Armeria._nodo(_caja, Armeria.pintura()))
	padre.add_child(Armeria._nodo(_dentro, Armeria.fuego()))
