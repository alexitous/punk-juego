class_name MoldeManten
extends Tecnica
## Habilidad que dura mientras el dedo esta puesto, con un tope. `_empieza`, `_mantiene` en cada paso y `_suelta` al acabar, sea como sea: por soltar, por tiempo,
## porque lo encierran, porque la pantalla pierde el foco o porque come otra fruta.

var dura := 3.0
var minimo := 0.0              ## segundos que dura aunque se suelte antes
var postura := ""
var aleja := 0.0
var anda := 0.4
var t := 0.0
var _pide := false
var _j: Jugador


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	_pide = false
	t = 0.0
	if postura != "":
		j.postura(true, aleja, postura)
	_empieza(j)


func _empieza(_j_: Jugador) -> void:
	pass


func _mantiene(_j_: Jugador, _dt: float) -> void:
	pass


## Se acaba. bien: false si lo han cortado o cambia de fruta, y entonces solo hay que recoger
func _suelta(_j_: Jugador, _bien: bool) -> void:
	pass


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	_pide = true
	if t >= minimo:
		acaba(quien as Jugador, true)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	t += dt
	if j.preso:
		acaba(j, false)
	elif t >= dura or (_pide and t >= minimo):
		acaba(j, true)
	else:
		_mantiene(j, dt)


func acaba(j: Jugador, bien: bool) -> void:
	if not activa:
		return
	activa = false
	recarga = espera
	if postura != "":
		j.postura(false)
	_suelta(j, bien)


func deja() -> void:
	if activa and is_instance_valid(_j):
		acaba(_j, false)
	activa = false


func paso() -> float:
	return anda


## Lo que le queda, alrededor del icono
func reloj(l: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if activa:
		l.draw_arc(c, r * 1.42, -PI / 2.0, -PI / 2.0 + TAU * clampf(1.0 - t / dura, 0.0, 1.0), 40, col, maxf(4.0, r * 0.14), true)
