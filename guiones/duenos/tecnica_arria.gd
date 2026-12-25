class_name TecnicaArria
extends Tecnica
## Lo suyo de la capitana de los cables: levanta el brazo y la grua baja una carga (Bulto) que va detras de quien pelea con ella. Ella no se queda mirando: sigue a lo suyo, con el sable.
## Quien se aparta en el ultimo momento, con ella al lado, se la echa encima. En la segunda fase bajan dos, una detras de otra; en la tercera, tres, y con mas prisa.

const VECES: Array[int] = [1, 2, 3]
const SIGUE: Array[float] = [2.6, 2.2, 1.9]          ## segundos que persigue cada una
const CADA: Array[float] = [8.0, 8.5, 8.5]           ## hasta la vez siguiente, desde que cae la ultima
const GESTO := 0.30            ## segundos con el brazo en alto: si la aturden entonces, la grua recoge...
const CORTADA := 2.5           ## ...y lo vuelve a intentar pronto
const ENTRE := 0.35            ## y de una a otra

var van := 0                   ## cargas de esta vez
var bulto: Bulto               ## la que esta bajando

var _de: Capitana
var _t := 0.0
var _faltan := 0
var _otra := 0.0


func _init() -> void:
	super("arria", "Arría")
	rama = Autoria.ESPADAS


func _va_por() -> int:
	return mini(_de.fase, VECES.size() - 1)


## Hay una carga en el aire, o va a haberla
func en_ello() -> bool:
	return activa or _faltan > 0 or is_instance_valid(bulto) and bulto.en_el_aire()


func pulsa(quien: Luchador) -> void:
	_de = quien as Capitana
	activa = true
	_t = 0.0
	van = 0
	_faltan = VECES[_va_por()]
	_otra = 0.0
	recarga = CADA[_va_por()]
	_de.postura(true, 0.0, "invoca")


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if activa:
		_t += dt
		if _t >= GESTO:
			activa = false
			_de.postura(false)
	if not en_ello():
		return
	recarga = CADA[_va_por()]
	if is_instance_valid(bulto) and bulto.en_el_aire():
		return
	_otra -= dt
	if _faltan > 0 and _otra <= 0.0:
		if _de.presa == null or not _de.presa.en_pie():
			_faltan = 0
			return
		_faltan -= 1
		van += 1
		_otra = ENTRE
		bulto = Bulto.baja(_de, _de.presa, SIGUE[_va_por()], _faltan == 0 and van > 1)
		bulto.parte = 1.0 if van == 1 else Bulto.OTRA_DA
		Sonido.toca("forja_cadena", bulto.global_position)
		if van > 1:
			_de.canta.emit("¡Otra!" if _faltan > 0 or van == 2 else "¡El piano!", _de.tinte(self), 1.0)


func deja() -> void:
	if activa and is_instance_valid(_de):
		_de.postura(false)
		recarga = CORTADA
	activa = false
	_faltan = 0
	if is_instance_valid(bulto):
		bulto.recoge()
	bulto = null


func paso() -> float:
	return 0.0


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["pisoton"], p, r, col)
