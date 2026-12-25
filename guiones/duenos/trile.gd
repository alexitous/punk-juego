class_name Trile
extends Node3D
## El trile de la encuadernadora: le cae encima una caja de carton, y a su lado otras iguales. Se barajan delante de quien juega, se paran, y hay que romper la suya: sale
## aturdida. De las otras salta un recorte (Recorte). Si nadie elige a tiempo, se abren todas. Quien nota a los escondidos (talentos de Observacion) ve latir la buena.

signal acaba

enum Fase { CAE, MIRA, BARAJA, ELIGE, FIN }

const SEPARA := 1.95           ## metros de una caja a la siguiente
const CUANTAS: Array[int] = [3, 3, 4]             ## en cada fase de la pelea
const CAMBIOS: Array[int] = [2, 4, 5]             ## veces que se cambian dos de sitio...
const TARDA: Array[float] = [0.56, 0.45, 0.37]    ## ...y los segundos que tardan
const RESPIRA := 0.07          ## entre un cambio y otro
const MIRA := 0.55             ## segundos quietas antes de barajar: para fijarse en cual esta
const ELIGE := 4.2             ## y los que hay para romper una
const HONDO := 1.15            ## metros que se adelanta, como mucho, la que pasa por delante
const APARTA := Vector2(3.6, 9.5)      ## el aire que levantan al caer: hasta donde llega, y m/s que empuja
const SUBE := 0.50             ## radianes a los que se levanta la camara de quien juega: si no, el mismo tapa la del centro...
const ALEJA := 1.2             ## ...y metros que se retira, para que quepan
const CABEN := 12.0            ## metros al centro de la pista hasta los que se ponen

var ella: Encuadernadora
var fase := Fase.CAE
var cajas: Array[Caja] = []
var buena: Caja                ## donde esta ella
var cambios := 0               ## los que lleva (pruebas)

var _t := 0.0
var _va_por := 0               ## fase de la pelea al empezar
var _quedan := 0
var _par: Array[Caja] = []     ## las dos que se estan cambiando
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _lado := 1.0
var _frente := Vector3.BACK    ## hacia quien juega
var _mirada: Mirada


## Una de las cajas. No es nadie: de un golpe se rompe
class Caja extends Luchador:
	var trile: Trile
	var rumbo := 0.0
	var rapidez := 0.0
	var carton: Carton

	func _init() -> void:
		vida_maxima = 1.0
		vida = 1.0
		radio = 0.62
		alto = 1.12
		de_papel = true
		intocable = true
		sin_senas = true
		collision_layer = 2
		collision_mask = 0

	func _ready() -> void:
		var forma := CollisionShape3D.new()
		var capsula := CapsuleShape3D.new()
		capsula.radius = 0.55
		capsula.height = alto
		forma.shape = capsula
		forma.position.y = alto * 0.5
		add_child(forma)

	func _al_recibir(_cantidad: float) -> void:
		trile.rompe(self)

	## Rota o abierta no se borra enseguida: puede llevar clavado algo que aun la mire, como los remaches de Forja
	func se_va() -> void:
		vida = 0.0
		intocable = true
		sin_senas = true
		collision_layer = 0
		get_tree().create_timer(4.0).timeout.connect(queue_free)


## El carton de una de ellas
class Carton extends PliegoCaja:
	func _rumbo() -> float:
		return (quien as Caja).rumbo

	func _rapidez() -> float:
		return (quien as Caja).rapidez


## La camara de quien juega, mas alta mientras dura. Lo que mueva el dedo entretanto se respeta, y al acabar vuelve a lo suyo
class Mirada extends Node:
	var camara: CamaraTercera
	var _mio := 0.0            ## el cabeceo que le ha puesto esto
	var _suyo := 0.0           ## y el que tendria sin esto
	var _suelta := false
	var _t := 0.0

	func _ready() -> void:
		_mio = camara.cabeceo
		_suyo = camara.cabeceo

	func _process(dt: float) -> void:
		_suyo = clampf(_suyo + camara.cabeceo - _mio, CamaraTercera.CABECEO_MIN, CamaraTercera.CABECEO_MAX)
		camara.cabeceo = lerpf(camara.cabeceo, _suyo if _suelta else maxf(SUBE, _suyo), 1.0 - exp(-6.0 * dt))
		_mio = camara.cabeceo
		if not _suelta:
			camara.aleja = maxf(camara.aleja, ALEJA)
			return
		_t += dt
		if _t > 0.9:
			queue_free()

	func suelta() -> void:
		if not _suelta:
			_suelta = true
			camara.aleja = 0.0

	func _exit_tree() -> void:
		if is_instance_valid(camara):
			camara.cabeceo = _suyo
			if not _suelta:
				camara.aleja = 0.0


static func pon(de: Encuadernadora) -> Trile:
	var t := Trile.new()
	t.ella = de
	t._va_por = mini(de.fase, CUANTAS.size() - 1)
	de.get_parent().add_child(t)
	t._reparte()
	return t


## En fila delante de quien juega, con ella en una cualquiera
func _reparte() -> void:
	var n := CUANTAS[_va_por]
	var a := Vector3(ella.global_position.x, 0.0, ella.global_position.z)
	var ante: Luchador = ella.presa if ella.presa != null else ella.humano
	if ante != null:
		var d := ante.global_position - a
		d.y = 0.0
		_frente = d.normalized() if d.length() > 0.1 else Vector3.BACK
	if ante is Jugador and not (ante as Jugador).camara is CamaraBot:
		_mirada = Mirada.new()
		_mirada.camara = (ante as Jugador).camara
		ante.add_child(_mirada)
	var sitios := []
	var cual := 0
	for giro: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, PI * 0.5]:
		var fila := _frente.cross(Vector3.UP).rotated(Vector3.UP, giro)
		var ks := range(n)
		ks.shuffle()
		for k: int in ks:
			var l := range(n).map(func(i: int) -> Vector3: return a + fila * SEPARA * (i - k))
			if sitios.is_empty():
				sitios = l
				cual = k
			if l.all(_cabe):
				sitios = l
				cual = k
				break
		if sitios.all(_cabe):
			break
	for i in n:
		var c := Caja.new()
		c.trile = self
		c.bando = ella.bando
		c.rumbo = atan2(_frente.x, _frente.z)
		c.position = sitios[i] if i == cual or Escenario.actual == null else Escenario.actual.sitio_libre(sitios[i], 0.7)
		get_parent().add_child(c)
		c.reset_physics_interpolation()
		c.carton = Carton.new()
		c.carton.sobre(c)
		cajas.append(c)
	buena = cajas[cual]


func _cabe(p: Vector3) -> bool:
	return (Escenario.actual == null or Escenario.actual.libre(p, 0.75)) and (not ella.pista.is_finite() or p.distance_to(ella.pista) < CABEN)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(ella) or not is_instance_valid(buena):
		recoge()
		return
	_t += dt
	match fase:
		Fase.CAE:
			if _t >= PliegoCaja.PLIEGA + PliegoCaja.CAE:
				_han_caido()
		Fase.MIRA:
			if _t >= MIRA:
				_quedan = CAMBIOS[_va_por]
				_otro_cambio()
		Fase.BARAJA:
			_cruza(clampf(_t / TARDA[_va_por], 0.0, 1.0), dt)
			if _t >= TARDA[_va_por] + RESPIRA:
				_quedan -= 1
				cambios += 1
				if _quedan > 0:
					_otro_cambio()
				else:
					_a_elegir()
		Fase.ELIGE:
			if _t >= ELIGE:
				_se_abren()
	if fase != Fase.FIN:
		ella.global_position = buena.global_position


func _pasa(a: Fase) -> void:
	fase = a
	_t = 0.0


func _han_caido() -> void:
	_pasa(Fase.MIRA)
	ella.se_esconde(true)
	var medio := Vector3.ZERO
	for c in cajas:
		medio += c.global_position / cajas.size()
	Efectos.aro(get_parent(), medio + Vector3.UP * 0.03, APARTA.x, PliegoPapel.ESTRAZA, 0.45)
	for e: Luchador in PliegoPapel.rivales(ella):      # a quien este en medio lo aparta el aire: que las vea
		var d := e.global_position - medio
		d.y = 0.0
		var lejos := d.length()
		if lejos < APARTA.x:
			e.empuje += (d / lejos if lejos > 0.1 else _frente) * APARTA.y * (1.0 - 0.6 * lejos / APARTA.x)


## Dos cualesquiera, pero no las mismas que acaban de cambiarse
func _otro_cambio() -> void:
	Sonido.toca("pliego_caja", cajas[0].global_position)
	_pasa(Fase.BARAJA)
	var antes := _par
	for vez in 12:
		var dos := cajas.duplicate()
		dos.shuffle()
		_par = [dos[0], dos[1]]
		if antes.is_empty() or not (_par[0] in antes and _par[1] in antes):
			break
	_desde = _par[0].global_position
	_hasta = _par[1].global_position
	_lado = 1.0 if randf() < 0.5 else -1.0


## Una pasa por delante y la otra por detras
func _cruza(u: float, dt: float) -> void:
	var a := smoothstep(0.0, 1.0, u) * PI
	var medio := (_desde + _hasta) * 0.5
	var h := (_hasta - _desde) * 0.5
	var hondo := _frente * minf(h.length(), HONDO) * _lado
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var p := medio + (-h * cos(a) + hondo * sin(a)) * s
		_par[i].rapidez = p.distance_to(_par[i].global_position) / maxf(dt, 0.001) if u < 1.0 else 0.0
		_par[i].global_position = p


func _a_elegir() -> void:
	_pasa(Fase.ELIGE)
	for c in cajas:
		c.intocable = false
		c.sin_senas = false
		c.carton.bota()


## Le han dado a esa
func rompe(c: Caja) -> void:
	if fase == Fase.FIN:
		return
	c.carton.aplasta()
	cajas.erase(c)
	if c == buena:
		_termina(true)
	else:
		ella.suelta_un_recorte(c.global_position)
		c.se_va()


## Nadie ha elegido, o no la suya: sale ella, y un recorte de cada una de las que quedan
func _se_abren() -> void:
	for c in cajas:
		if c != buena:
			c.carton.aplasta()
			ella.suelta_un_recorte(c.global_position)
	_termina(false)


func _termina(pillada: bool) -> void:
	fase = Fase.FIN
	ella.global_position = buena.global_position
	ella.se_esconde(false)
	ella.sale(pillada)
	_quita_las_cajas()


## Se acabo de repente: la pelea se ha terminado, o se la han llevado
func recoge() -> void:
	if fase == Fase.FIN:
		return
	fase = Fase.FIN
	if is_instance_valid(ella):
		ella.se_esconde(false)
	_quita_las_cajas()


func _quita_las_cajas() -> void:
	if is_instance_valid(buena) and not buena in cajas:
		buena.se_va()
	for c in cajas:
		if is_instance_valid(c):
			if is_instance_valid(c.carton):
				c.carton.abre()
			c.se_va()
	cajas.clear()
	if is_instance_valid(_mirada):
		_mirada.suelta()
	acaba.emit()
	queue_free()
