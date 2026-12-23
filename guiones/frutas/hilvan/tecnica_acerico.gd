class_name TecnicaAcerico
extends Tecnica
## Acerico: se mantiene para apuntar y al soltar cae un alfiletero gigante que dispara dieciseis alfileres a ras de suelo.

const ESPERA := 9.0
const ALCANCE := 13.0
const RADIO := 2.4             ## del aro de punteria: donde los alfileres van mas juntos
const MINIMO := 0.18           ## segundos apuntando, como poco
const SUELTA := 0.34           ## lo que tarda en bajar los brazos
const PASO := 0.55
const ALEJA := 1.6

var aro: Apunte
var _t := 0.0
var _soltado := false
var _tras := -1.0


func _init() -> void:
	super("acerico", "Acerico")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_tras = -1.0
	_soltado = false
	aro = Apunte.crea(j, RADIO, HilvanPiezas.ROJO, ALCANCE)
	j.postura(true, ALEJA, "alza")


func suelta(_quien: Luchador) -> void:
	_soltado = true


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if _tras >= 0.0:
		_tras += dt
		if _tras >= SUELTA:
			_acaba(j)
		return
	var d := aro.global_position - j.global_position
	if Vector2(d.x, d.z).length() > 0.3:
		j.apunta = atan2(d.x, d.z)
	if _soltado and _t >= MINIMO:
		_tras = 0.0
		recarga = ESPERA
		HilvanAlfiletero.lanza(j, aro.punto())
		aro.queue_free()
		aro = null
		j.gesto("lanza")
		j.camara.sacude(0.012, 0.15)


func _acaba(j: Jugador) -> void:
	activa = false
	j.apunta = NAN
	j.postura(false)


func deja() -> void:
	if is_instance_valid(aro):
		aro.queue_free()


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	HilvanAlfiletero.muestra(padre)


## Un cojin de gajos con alfileres clavados
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.12)
	var o := c + Vector2(0.0, r * 0.32)
	var p := PackedVector2Array()
	for i in 29:
		var a := TAU * i / 28.0
		p.append(o + Vector2(cos(a) * 0.92, sin(a) * 0.58) * r)
	lienzo.draw_colored_polygon(p, Color(col, col.a * 0.60))
	lienzo.draw_polyline(p, col, g, true)
	for s: float in [-0.42, 0.0, 0.42]:
		var l := PackedVector2Array()
		for i in 9:
			var v := lerpf(-1.0, 1.0, i / 8.0)
			l.append(o + Vector2(s * sqrt(1.0 - v * v), v * 0.58) * r)
		lienzo.draw_polyline(l, col, g * 0.8, true)
	for a: float in [-2.25, -1.57, -0.89]:
		var d := Vector2.from_angle(a)
		lienzo.draw_line(o + d * r * 0.48, o + d * r * 1.12, col, g, true)
		lienzo.draw_circle(o + d * r * 1.18, r * 0.17, col)
	return true
