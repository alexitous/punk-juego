class_name TecnicaPerdigones
extends Tecnica
## Perdigonada: siete perdigones en abanico. Pegado a alguien le dan todos; de lejos, uno o ninguno.

const PERDIGONES := 7
const ABRE := 15.0             ## grados a cada lado
const ALCANCE := 7.0
const DANO := 4.0
const APUNTA := 0.22
const DURA := 0.55
const RECARGA := 5.0

var _t := 0.0
var _tirado := false


func _init() -> void:
	super("perdigones", "Perdigonada")
	rama = Autoria.FUEGO
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_tirado = false
	j.encara(ALCANCE)
	j.arsenal.encarado = true


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _tirado and _t >= APUNTA:
		_tirado = true
		_tira(j)
	if _t >= DURA:
		_acaba(j)


func _tira(j: Jugador) -> void:
	j.arsenal.fogonazo()
	j.gesto("fusil_dispara")
	j.camara.sacude(0.05, 0.2)
	j.empuje -= j.global_basis.z * 3.0
	var frente := j.global_basis.z
	for i in PERDIGONES:
		var g := deg_to_rad(lerpf(-ABRE, ABRE, float(i) / (PERDIGONES - 1)))
		var va := frente.rotated(Vector3.UP, g)
		# salen todos del pecho: desde la boca, que va por delante, a quien esta pegado le pasarian de largo
		Bala.dispara(j, j.pecho(), j.pecho() + va * 0.7, j.pecho() + va * ALCANCE + Vector3.DOWN * 0.25, DANO, _pon_perdigon)


static func _pon_perdigon(b: Bala) -> void:
	b.nombre = "perdigon"
	b.lejos = ALCANCE
	b.gorda = 0.8


func _acaba(j: Jugador) -> void:
	activa = false
	recarga = espera
	j.arsenal.encarado = false
	j.gesto("fusil_cerrojo")


func paso() -> float:
	return 0.3


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["perdigones"], c, r, col)
