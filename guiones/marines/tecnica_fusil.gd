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
var _presto := 1.0               ## cuanto mas deprisa apunta quien ha aprendido a usarlo
var _paso := 0.0                 ## a que parte de su velocidad anda mientras apunta
var _quedan := 0                 ## tiros de una salva que faltan por salir
var _cada := 0.0
var _carga := [1.0, false]


func _init() -> void:
	super("fusil", "Fusil")
	rama = Autoria.FUEGO
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var m := quien as Jugador
	_blanco = m.blanco(ALCANCE)
	if _blanco == null and m is Bot:
		return
	activa = true
	_t = 0.0
	_tirado = false
	_quedan = 0
	_presto = m.presteza()
	if m.dotes != null:
		_presto *= maxf(0.4, 1.0 + m.dotes.t.v("apunta")) * (2.2 if m.dotes.ligero else 1.0)
		m.dotes.ligero = false
		_paso = float(RamaFuego.N["enmarcha_paso"]) if m.dotes.t.tiene("enmarcha") else 0.0
	# sin nadie delante, quien juega dispara hacia donde mira la camara
	_hacia = _blanco.pecho() if _blanco != null else m.pecho() + Vector3(-sin(m.camara.guinada), 0.0, -cos(m.camara.guinada)) * ALCANCE
	m.arsenal.encarado = true


## Soltar el boton no lo para; que lo aturdan, lo encierren o lo maten, si
func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_baja(quien as Jugador)


## Le han dado mientras apuntaba
func falla(m: Jugador) -> void:
	if activa and not _tirado:
		_baja(m)
		recarga = REPONE


func deja() -> void:
	activa = false
	_blanco = null


func _baja(m: Jugador) -> void:
	activa = false
	_blanco = null
	_casquillo = -1.0
	_quedan = 0
	m.arsenal.encarado = false
	m.apunta = NAN
	m.arsenal.mira.quita()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	var m := quien as Jugador
	if _casquillo >= 0.0 and dt > 0.0:
		_casquillo -= dt
		if _casquillo < 0.0:
			var r := m.arsenal.recamara()
			Efectos.chispas(m.get_parent(), r[0], r[1], Armeria.COLORES["laton"], 2)
	if not activa:
		return
	if not m.puede_actuar():
		if m.tempo > 0.0:
			_baja(m)
		return
	_t += dt * (_presto if not _tirado else 1.0)
	if not _tirado:
		if _t < APUNTA - FIJA:
			_sigue_a(m)
		var d := _hacia - m.global_position
		m.apunta = atan2(d.x, d.z)
		var fija := clampf((_t - APUNTA + FIJA) / 0.06, 0.0, 1.0)
		if not m is Bot or is_instance_valid(_blanco) and _blanco is Jugador and not _blanco is Bot:   # solo avisa a quien lo puede leer
			var de := m.arsenal.boca()
			m.arsenal.mira.pon(de, _hacia + (_hacia - de).normalized() * DE_MAS, smoothstep(0.12, 0.45, _t), fija)
		if _t >= APUNTA:
			_tira(m)
	elif _quedan > 0:
		_cada -= dt
		if _cada <= 0.0:
			_cada += float(RamaFuego.N["salva_cada"])
			_quedan -= 1
			_t = APUNTA
			_bala(m)
	elif _t >= APUNTA + AGUANTA:
		activa = false
		m.arsenal.encarado = false
		if not m is Marine:      # ellos siguen mirando a su presa mientras andan
			m.apunta = NAN
		m.gesto("fusil_cerrojo")
		_casquillo = PosesFusil.CASQUILLO


func _sigue_a(m: Jugador) -> void:
	if not is_instance_valid(_blanco) or not _blanco.en_pie() or _blanco.oculto:
		return      # lo ha perdido de vista: tira a donde estaba
	var falta := (APUNTA - _t) / _presto + m.pecho().distance_to(_blanco.pecho()) / Bala.RAPIDEZ
	var va := Vector3(_blanco.velocity.x, 0.0, _blanco.velocity.z) * _blanco.tempo
	_hacia = _blanco.pecho() + va * minf(falta, FIJA + 0.5) * ADELANTA


func _tira(m: Jugador) -> void:
	_tirado = true
	recarga = RECARGA
	m.arsenal.mira.quita()
	m.arsenal.fogonazo()
	m.gesto("fusil_dispara")
	m.camara.sacude(0.030, 0.16)
	m.empuje -= m.global_basis.z * 1.2
	_carga = [1.0, false]
	if m.dotes != null:
		_carga = m.dotes.carga_tiro()
		if m.dotes.t.tiene("salva"):
			_quedan = int(RamaFuego.N["salva_tiros"]) - 1
			_cada = RamaFuego.N["salva_cada"]
			_carga[0] *= float(RamaFuego.N["salva_parte"])
	_bala(m, true)


## Una bala, con lo que le hayan puesto sus talentos
func _bala(m: Jugador, primera := false) -> void:
	if not primera:
		m.arsenal.fogonazo()
		m.gesto("fusil_dispara")
		if is_instance_valid(_blanco) and _blanco.en_pie():
			_hacia = _blanco.pecho()
	var b := Bala.dispara(m, m.pecho(), m.arsenal.boca(), _hacia, DANO * float(_carga[0]), _pon_punta if m.dotes != null else Callable())
	if is_instance_valid(b) and _carga[1] and is_instance_valid(_blanco):
		b.persigue = _blanco


func _pon_punta(b: Bala) -> void:
	var t := (b.de as Jugador).dotes.t
	if t.tiene("perfora"):
		b.atraviesa = RamaFuego.N["perfora"]
	if t.tiene("rebota"):
		b.rebotes = RamaFuego.N["rebota_veces"]
	if t.tiene("canon"):
		b.gorda = 1.5


func paso() -> float:
	return _paso


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["fusil"], p, r, col)


func muestra(padre: Node3D) -> void:
	padre.add_child(Armeria.sable())
	var f := Armeria.fusil()
	f.get_node("Fogonazo").visible = true
	padre.add_child(f)
	MiraMarine.muestra(padre)
	Bala.muestra(padre)
