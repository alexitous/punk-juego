class_name TecnicaRonda
extends Tecnica
## La ronda del sereno: levanta el farol y barre con la luz de un lado a otro de su presa (Farol). Al que ve moverse, lo duerme y va a por el. Si no ve a nadie, baja el
## farol y se le escapa un bostezo: entonces esta vendido.

const BARRE := 1.45            ## radianes a cada lado de su presa: de donde sale y hasta donde llega
const GIRO: Array[float] = [0.85, 1.0, 0.80]      ## radianes por segundo, en cada fase
const VUELVE := 1              ## en esa fase, cuando ya ha pasado de largo se da la vuelta...
const PASA := 1.7              ## ...tan lejos, contando desde donde salio y en partes de BARRE
const DUERME := 3.2            ## segundos, antes de lo que aguante cada uno
const RECARGA := 8.0

var farol: Farol

var _de: Sereno
var _lado := 1.0
var _va := 0.0                 ## radianes que lleva
var _vuelto := false


func _init() -> void:
	super("ronda", "La ronda")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	_de = quien as Sereno
	activa = true
	_va = 0.0
	_vuelto = false
	_lado = 1.0 if randf() < 0.5 else -1.0
	var d := _de.presa.global_position - _de.global_position if _de.presa != null else _de.global_basis.z
	farol = Farol.enciende(_de, 2 if _de.fase >= 2 else 1, atan2(d.x, d.z) - BARRE * _lado)
	farol.ve.connect(_ve)
	_de.levanta(true)


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	if not is_instance_valid(farol):
		deja()
		return
	var paso_ := GIRO[mini(_de.fase, 2)] * dt * _de.tempo
	farol.rotation.y += paso_ * _lado
	_va += paso_
	_de.apunta = farol.rotation.y
	if _de.fase == VUELVE and not _vuelto and _va >= BARRE * PASA:
		_vuelto = true
		_lado = -_lado
		_va = BARRE * (2.0 - PASA)
	if _va >= BARRE * 2.0:
		deja()
		_de.bosteza()


func _ve(e: Luchador) -> void:
	deja()
	_de.lo_ha_visto(e)


func deja() -> void:
	if activa:
		recarga = RECARGA
	activa = false
	if is_instance_valid(farol):
		farol.queue_free()
	farol = null
	if is_instance_valid(_de):
		_de.apunta = NAN
		_de.levanta(false)


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)
