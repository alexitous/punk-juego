class_name TecnicaAureola
extends Tecnica
## Disco con corona delante del personaje mientras se mantiene, 3 s como mucho. Para lo que llega de frente y lo devuelve en forma de rayo.

const DURA := 3.0
const ESPERA := 9.0
const MINIMA := 0.4            ## parte de la recarga que se paga aunque se suelte enseguida

var escudo: EclipseEscudo
var _t := 0.0
var _angulo := NAN


func _init() -> void:
	super("aureola", "Aureola")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	escudo = EclipseEscudo.crea(j)
	_angulo = escudo.angulo
	j.apunta = _angulo
	j.postura(true, 2.4, "empuja")
	j.camara.sacude(0.02, 0.2)


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	var j := quien as Jugador
	activa = false
	recarga = ESPERA * lerpf(MINIMA, 1.0, clampf(_t / DURA, 0.0, 1.0))
	if is_instance_valid(escudo):
		escudo.deshace()
	escudo = null
	j.postura(false)
	if j.apunta == _angulo:
		j.apunta = NAN


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= DURA or not is_instance_valid(escudo):
		suelta(quien)
		return
	_angulo = escudo.angulo
	(quien as Jugador).apunta = _angulo


func paso() -> float:
	return 0.62


func muestra(padre: Node3D) -> void:
	EclipseEscudo.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# media corona de frente y una flecha que rebota en ella
	var g := maxf(3.0, r * 0.15)
	var o := c + Vector2(-r * 0.62, 0.0)
	lienzo.draw_arc(o, r * 0.78, -1.25, 1.25, 24, col, g * 1.5, true)
	for i in 5:
		var a := -1.0 + 0.5 * i
		var l := 0.36 if i % 2 == 0 else 0.24
		if i == 2:
			continue
		lienzo.draw_colored_polygon(PackedVector2Array([o + Vector2.from_angle(a - 0.13) * r * 0.92, o + Vector2.from_angle(a) * r * (0.92 + l), o + Vector2.from_angle(a + 0.13) * r * 0.92]), col)
	var p := o + Vector2(r * 0.98, 0.0)
	lienzo.draw_polyline(PackedVector2Array([p + Vector2(r * 0.62, -r * 0.50), p, p + Vector2(r * 0.50, r * 0.40)]), col, g, true)
	var q := p + Vector2(r * 0.68, r * 0.54)
	lienzo.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-r * 0.40, -r * 0.06), q + Vector2(-r * 0.12, -r * 0.38)]), col)
	if activa:
		EclipseComun.queda(lienzo, c, r, col, 1.0 - _t / DURA)
	return true
