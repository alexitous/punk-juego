class_name TecnicaEnvite
extends Tecnica
## Lo suyo del crupier: echa el dado grande (Envite) y sigue a lo suyo. Hasta que el dado cae no hay otro.

const CADA: Array[float] = [11.0, 9.0, 7.5]       ## segundos desde que se resuelve uno hasta el siguiente, en cada fase
const SALE := 0.24             ## del gesto a que lo suelta la mano
const LIBRE := 0.70

var envite: Envite

var _de: Crupier
var _t := 0.0
var _echado := false


func _init() -> void:
	super("envite", "Envite")
	rama = Autoria.FRUTA


func pulsa(quien: Luchador) -> void:
	if is_instance_valid(envite):
		return
	_de = quien as Crupier
	activa = true
	recarga = 60.0             # hasta que se resuelva
	_t = 0.0
	_echado = false
	_de.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if not _echado and _t >= SALE:
		_echado = true
		envite = Envite.echa(_de)
		envite.acaba.connect(_se_acaba)
	if _t >= LIBRE:
		activa = false


func _se_acaba() -> void:
	envite = null
	recarga = CADA[mini(_de.fase, CADA.size() - 1)]


## Lo cortan antes de soltarlo: no ha habido envite. El que ya baila, sigue
func deja() -> void:
	if activa and not _echado:
		recarga = 2.0
	activa = false


## Se acabo la pelea: el dado, fuera
func recoge() -> void:
	activa = false
	if is_instance_valid(envite):
		envite.recoge()
	envite = null
	recarga = 0.0


func paso() -> float:
	return 0.0
