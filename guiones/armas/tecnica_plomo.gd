class_name TecnicaPlomo
extends Tecnica
## Tormenta de plomo: durante dos segundos el cerrojo no para y las balas salen una detras de otra.

const DURA := 2.0
const CADA := 0.17
const DANO := 4.5
const ABRE := 4.0              ## grados que se desvia cada bala
const ALCANCE := 16.0
const RECARGA := 15.0

var _t := 0.0
var _falta := 0.0


func _init() -> void:
	super("plomo", "Tormenta")
	rama = Autoria.FUEGO
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_falta = 0.28              # lo que tarda en llevarselo a la cara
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
	var b := j.blanco(ALCANCE)
	var frente := Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada))
	var hacia := b.pecho() if b != null else j.pecho() + frente * ALCANCE
	j.apunta = atan2(hacia.x - j.global_position.x, hacia.z - j.global_position.z)
	_falta -= dt
	if _falta <= 0.0:
		_falta += CADA
		j.arsenal.fogonazo()
		j.gesto("fusil_dispara")
		j.camara.sacude(0.018, 0.1)
		var va := (hacia - j.pecho()).rotated(Vector3.UP, deg_to_rad(randf_range(-ABRE, ABRE)))
		Bala.dispara(j, j.pecho(), j.arsenal.boca(), j.pecho() + va, DANO, _pon_nombre)
	if _t >= DURA:
		_acaba(j)


static func _pon_nombre(b: Bala) -> void:
	b.nombre = "perdigon"


func _acaba(j: Jugador) -> void:
	activa = false
	recarga = espera
	j.apunta = NAN
	j.arsenal.encarado = false
	j.gesto("fusil_cerrojo")


func deja() -> void:
	activa = false


func paso() -> float:
	return 0.35


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["lluvia_plomo"], c, r, col)
