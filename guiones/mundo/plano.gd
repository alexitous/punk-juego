class_name Plano
extends Node
## Un momento en que el juego ensena algo de la isla (la linterna del faro, la cadena que se hunde) desde una camara aparte, que se arrima y se va de lado despacio.
## Mientras se mira no se toca nada ni lo hiere nadie. Avisa al acabar y se va solo.

signal acaba

const RODEA := 0.09            ## radianes por segundo que se va de lado
const ARRIMA := 0.9            ## y metros por segundo que se acerca

var juego: Node3D              ## principal.gd
var ojo := Camera3D.new()

var _mira := Vector3.ZERO
var _desde := Vector3.ZERO     ## respecto a lo que mira
var _dura := 4.0
var _ancho := 0.0              ## metros que tienen que caber de lado a lado: en vertical se aleja lo que haga falta
var _t := 0.0


## Mira ese punto desde ahi, durante esos segundos
static func pon(juego_: Node3D, mira: Vector3, desde: Vector3, dura: float, ancho := 0.0) -> Plano:
	var p := Plano.new()
	p.juego = juego_
	p._mira = mira
	p._desde = desde - mira
	p._dura = dura
	p._ancho = ancho
	juego_.add_child(p)
	return p


func _ready() -> void:
	var viaje: Viaje = juego.viaje
	viaje.ocupado = true
	viaje.suelta_los_dedos()
	juego.seleccion.elige(null)
	juego.jugador.a_salvo = maxf(juego.jugador.a_salvo, _dura + 1.0)
	viaje._mandos(false)
	juego.entrada.visible = false
	juego.barra_dueno.visible = false      # lo ultimo que haya dicho quien manda no va encima de lo que se ensena
	ojo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ojo.fov = juego.camara.lente.fov
	ojo.far = juego.camara.lente.far
	ojo.cull_mask = juego.camara.lente.cull_mask
	add_child(ojo)
	_coloca()
	ojo.make_current()


func _coloca() -> void:
	var v := get_viewport().get_visible_rect().size
	var cabe := _ancho * 0.5 / (tan(deg_to_rad(ojo.fov * 0.5)) * v.x / maxf(1.0, v.y))
	if _ancho > 0.0:      # y que siga cabiendo cuando se haya arrimado
		cabe += ARRIMA * _dura
	var desde := _desde * maxf(1.0, cabe / _desde.length())
	var plano := Vector3(desde.x, 0.0, desde.z)
	ojo.look_at_from_position(_mira + plano.normalized().rotated(Vector3.UP, RODEA * _t) * maxf(2.0, plano.length() - ARRIMA * _t) + Vector3.UP * desde.y, _mira)


func _process(dt: float) -> void:
	_t += dt
	if _t < _dura:
		_coloca()
		return
	set_process(false)
	juego.camara.lente.make_current()
	juego.entrada.visible = true
	juego.barra_dueno.visible = true
	juego.viaje._mandos(true)
	juego.viaje.ocupado = false
	queue_free()
	acaba.emit()
