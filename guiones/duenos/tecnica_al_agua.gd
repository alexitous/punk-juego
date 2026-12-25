class_name TecnicaAlAgua
extends Tecnica
## Lo suyo de la herrera: al rojo, va andando a templarse a una pila (Pila). Mientras lo canta ya se ve a cual, con una franja azul por el suelo. Desde la segunda fase gotea
## hierro por donde pasa (Ascua): detras de ella se quema uno. Si la aturden se para, y despues vuelve a empezar: sigue al rojo.

const ANDA: Array[float] = [3.0, 3.3, 4.0]      ## m/s, en cada fase
const LEJOS := 5.5             ## a la que tenga mas cerca que esto no va: no daria tiempo a nada
const LLEGA := 0.55            ## metros al centro de la pila
const COMO_MUCHO := 8.0        ## segundos. Si no ha llegado, se enfria sola por el camino
const GOTEA := 1

var pila: Pila

var _de: Herrera
var _t := 0.0
var _hasta := Vector3.ZERO     ## la siguiente esquina
var _mira_en := 0.0
var _gota := Vector3.INF       ## donde cayo la ultima


func _init() -> void:
	super("alagua", "Al agua")
	rama = Autoria.FRUTA


## A cual va. Se ve desde que lo canta
func elige(quien: Herrera) -> void:
	_de = quien
	_suelta_la_pila()
	pila = _de.pila_que_toca()
	if pila != null:
		pila.llama = true
		_de._carril.tiende(_de, pila.global_position, Herrera.AZUL)


func pulsa(quien: Luchador) -> void:
	if not is_instance_valid(pila) or not pila.llama:
		elige(quien as Herrera)
	if pila == null:
		return
	activa = true
	_t = 0.0
	_mira_en = 0.0
	_gota = _de.global_position


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


## Hacia donde tiene que andar
func hacia() -> Vector3:
	var d := _hasta - _de.global_position
	d.y = 0.0
	return d.normalized()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	if not _de.al_rojo() or not is_instance_valid(pila):
		deja()
		return
	_t += dt
	_mira_en -= dt
	if _mira_en <= 0.0:
		_mira_en = 0.25
		_hasta = Escenario.actual.camino(_de.global_position, pila.global_position) if Escenario.actual else pila.global_position
	var d := pila.global_position - _de.global_position
	if _de.fase >= GOTEA and _de.global_position.distance_to(_gota) > Ascua.CADA_CUANTO:
		_gota = _de.global_position
		Ascua.cae(_de, _gota)
	if Vector2(d.x, d.z).length() < LLEGA:
		var p := pila
		deja()
		_de.templa(p)
	elif _t > COMO_MUCHO:
		deja()
		_de.calor = 0.0


func _suelta_la_pila() -> void:
	if is_instance_valid(pila):
		pila.llama = false
	pila = null


func deja() -> void:
	activa = false
	_suelta_la_pila()
	if is_instance_valid(_de):
		_de._carril.quita()


## Pesada: lo que ande cualquiera a su nivel no cuenta
func paso() -> float:
	return ANDA[mini(_de.fase, 2)] / maxf(0.1, _de.trota()) if is_instance_valid(_de) else 0.0
