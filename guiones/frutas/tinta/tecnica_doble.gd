class_name TecnicaDoble
extends Tecnica
## Doble: deja una copia de tinta en su sitio y se desliza a otro lado sin que lo vean. Los enemigos atacan a la copia.

const DESLIZA := 3.0          ## metros
const TARDA := 0.26
const OCULTA := 1.2           ## segundos sin que lo vean, contando el deslizamiento
const RECARGA := 9.0

var _t := 0.0
var _dir := Vector3.BACK
var _rastro: TintaRastro


func _init() -> void:
	super("doble", "Doble")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	espera = RECARGA
	recarga = RECARGA
	_dir = Tintero.joystick(j)
	if _dir == Vector3.ZERO:   # quieto: hacia atras, sin dejar de mirar al frente
		_dir = -Vector3(sin(j.rumbo), 0.0, cos(j.rumbo))
		j.apunta = j.rumbo
	TintaDoble.deja(j)
	TintaVelo.pon(j, OCULTA)
	j.en_aire(true, "agacha")
	var padre := j.get_parent()
	TintaSalpica.lanza(padre, j.global_position + Vector3.UP * 0.7, Vector3.UP * 0.6, 4.2, 1.5, 1.2, 0.9, 0.7)
	_rastro = TintaRastro.crea(padre, j.global_position, _dir, 1.0, DESLIZA + 0.7, 0.55)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if is_instance_valid(_rastro):
		_rastro.avance = _hecho(_t) + 0.5
	if _t >= TARDA:
		activa = false
		j.apunta = NAN
		j.en_aire(false)
		if is_instance_valid(_rastro):
			_rastro.acaba()
		_rastro = null


## Metros recorridos a los t segundos: sale disparado y frena
func _hecho(t: float) -> float:
	var u := clampf(t / TARDA, 0.0, 1.0)
	return DESLIZA * (1.0 - (1.0 - u) * (1.0 - u))


func mueve(_quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var r := _dir * (_hecho(_t + dt) - _hecho(_t)) / dt
	return Vector3(r.x, v.y, r.z)


func muestra(padre: Node3D) -> void:
	TintaDoble.muestra(padre)
	TintaRastro.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# dos personas: la de atras, vacia; la de delante, chorreando
	var g := r * 0.10
	var a := c + Vector2(-r * 0.36, r * 0.02)
	lienzo.draw_arc(a + Vector2(0.0, -r * 0.56), r * 0.21, 0.0, TAU, 20, col, g, true)
	lienzo.draw_polyline(PackedVector2Array([a + Vector2(-r * 0.27, r * 0.62), a + Vector2(-r * 0.27, -r * 0.16), a + Vector2(-r * 0.16, -r * 0.27), a + Vector2(r * 0.12, -r * 0.27)]), col, g, true)
	var p := c + Vector2(r * 0.30, r * 0.02)
	lienzo.draw_circle(p + Vector2(0.0, -r * 0.52), r * 0.26, col)
	lienzo.draw_colored_polygon(PackedVector2Array([
		p + Vector2(-r * 0.32, r * 0.50), p + Vector2(-r * 0.32, -r * 0.10), p + Vector2(-r * 0.20, -r * 0.22), p + Vector2(r * 0.20, -r * 0.22), p + Vector2(r * 0.32, -r * 0.10),
		p + Vector2(r * 0.32, r * 0.66), p + Vector2(r * 0.18, r * 0.66), p + Vector2(r * 0.14, r * 0.42), p + Vector2(r * 0.02, r * 0.42), p + Vector2(-r * 0.03, r * 0.88), p + Vector2(-r * 0.15, r * 0.88), p + Vector2(-r * 0.19, r * 0.50)]), col)
	return true
