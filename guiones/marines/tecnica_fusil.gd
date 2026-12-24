class_name TecnicaFusil
extends Tecnica
## Tiro de fusil: se planta, se lo lleva a la cara y sigue a su presa; al final deja de seguirla y dispara a donde iba a estar. Una linea lo avisa.
## Despues acciona el cerrojo, y hasta que no acaba no puede volver a tirar.

const ALCANCE := 18.0
const APUNTA := 0.95             ## segundos con el fusil en la cara antes del tiro: es lo que hay para apartarse
const FIJA := 0.32               ## de ellos, los ultimos ya no sigue a nadie
const ADELANTA := 0.95           ## parte del movimiento de la presa que tiene en cuenta: quien sigue recto la recibe; quien cambia de rumbo, se libra
const DANO := 12.0
const AGUANTA := 0.24            ## lo que tarda en bajar el fusil tras el tiro
const RECARGA := 1.9             ## desde el tiro hasta el siguiente: el cerrojo dura 1,25
const DE_MAS := 0.2              ## metros que la linea pasa de largo: mas, y al venir hacia la camara tapa la pantalla
const REPONE := 0.7              ## si le quitan la punteria, segundos hasta que puede volver a encararse

var _t := 0.0
var _tirado := false
var _hacia := Vector3.ZERO       ## a donde va a ir la bala
var _blanco: Luchador
var _casquillo := -1.0           ## segundos hasta que salta


func _init() -> void:
	super("fusil", "Fusil")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var m := quien as Marine
	_blanco = m.blanco(ALCANCE)
	if _blanco == null:
		return
	activa = true
	_t = 0.0
	_tirado = false
	_hacia = _blanco.pecho()
	m.encarado = true


## Soltar el boton no lo para; que lo aturdan, lo encierren o lo maten, si
func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_baja(quien as Marine)


## Le han dado mientras apuntaba
func falla(m: Marine) -> void:
	if activa and not _tirado:
		_baja(m)
		recarga = REPONE


func deja() -> void:
	activa = false
	_blanco = null


func _baja(m: Marine) -> void:
	activa = false
	_blanco = null
	_casquillo = -1.0
	m.encarado = false
	m.apunta = NAN
	m.mira.quita()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var m := quien as Marine
	if _casquillo >= 0.0 and dt > 0.0:
		_casquillo -= dt
		if _casquillo < 0.0:
			var r := m.recamara()
			Efectos.chispas(m.get_parent(), r[0], r[1], Armeria.COLORES["laton"], 2)
	if not activa:
		return
	if not m.puede_actuar():
		if m.tempo > 0.0:
			_baja(m)
		return
	_t += dt
	if not _tirado:
		if _t < APUNTA - FIJA:
			_sigue_a(m)
		var d := _hacia - m.global_position
		m.apunta = atan2(d.x, d.z)
		var fija := clampf((_t - APUNTA + FIJA) / 0.06, 0.0, 1.0)
		if is_instance_valid(_blanco) and _blanco is Jugador and not _blanco is Bot:   # solo avisa a quien lo puede leer
			var de := m.boca()
			m.mira.pon(de, _hacia + (_hacia - de).normalized() * DE_MAS, smoothstep(0.12, 0.45, _t), fija)
		if _t >= APUNTA:
			_tira(m)
	elif _t >= APUNTA + AGUANTA:
		activa = false
		m.encarado = false
		m.gesto("fusil_cerrojo")
		_casquillo = PosesFusil.CASQUILLO


func _sigue_a(m: Marine) -> void:
	if not is_instance_valid(_blanco) or not _blanco.en_pie() or _blanco.oculto:
		return      # lo ha perdido de vista: tira a donde estaba
	var falta := APUNTA - _t + m.pecho().distance_to(_blanco.pecho()) / Bala.RAPIDEZ
	var va := Vector3(_blanco.velocity.x, 0.0, _blanco.velocity.z) * _blanco.tempo
	_hacia = _blanco.pecho() + va * minf(falta, FIJA + 0.5) * ADELANTA


func _tira(m: Marine) -> void:
	_tirado = true
	recarga = RECARGA
	m.mira.quita()
	m.fogonazo()
	m.gesto("fusil_dispara")
	m.camara.sacude(0.030, 0.16)
	m.empuje -= m.global_basis.z * 1.2
	Bala.dispara(m, m.pecho(), m.boca(), _hacia, DANO)


func paso() -> float:
	return 0.0
