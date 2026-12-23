class_name TecnicaTorre
extends Tecnica
## Torre: mientras se mantiene, esta subido a una torre donde no llegan los golpes de cerca y encaja la mitad de los demas.
## Al soltar baja de un salto y la torre embiste.

const ESPERA := 10.0
const DURA := 5.0              ## segundos arriba como mucho
const PARTE := 0.5             ## parte del dano que recibe arriba
const ALEJA := 3.4
const SALTA := 4.2             ## m/s hacia arriba al bajar
const ATRAS := 2.6             ## m/s hacia atras mientras cae
const CAE := 1.3               ## como mucho, segundos cayendo

var torre: GambitoTorre
var _guia: GambitoCasillas      ## la fila que va a barrer, mientras esta arriba
var _t := 0.0
var _bajando := false
var _pide := false
var _vy := 0.0
var _d := Vector3.FORWARD
var _j: Jugador


func _init() -> void:
	super("torre", "Torre")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	_bajando = false
	_pide = false
	_t = 0.0
	torre = GambitoTorre.alza(j, _hacia(j))
	_guia = GambitoCasillas.guia(j.get_parent(), 6)
	j.encaja = PARTE
	j.postura(true, ALEJA, "apunta")
	_mira(j)


func suelta(_quien: Luchador) -> void:
	if activa and not _bajando:
		_pide = true   # si aun esta creciendo, sale en cuanto termine


func _hacia(j: Jugador) -> Vector3:
	return GambitoMano.hacia(j, GambitoTorre.LARGO + 2.0, 16.0)


func _mira(j: Jugador) -> void:
	_d = _hacia(j)
	j.apunta = atan2(_d.x, _d.z)
	_guia.recoloca(torre.fila(_d).slice(1))


func _quita_guia() -> void:
	if is_instance_valid(_guia):
		_guia.queue_free()
	_guia = null


func mueve(quien: Luchador, _v: Vector3, dt: float) -> Vector3:
	if dt <= 0.0:   # con su tiempo parado
		return Vector3.ZERO
	var p := quien.global_position
	if _bajando:
		_vy -= Luchador.GRAVEDAD * dt
		var v := -_d * ATRAS * smoothstep(0.0, 0.12, _t)
		return Vector3(v.x, maxf(_vy, -p.y / dt), v.z)
	if not is_instance_valid(torre):
		return Vector3(0.0, -p.y / dt, 0.0)
	# clavado en medio de la torre, que lo sube
	var d := (torre.global_position - p).limit_length(8.0 * dt) / dt
	return Vector3(d.x, (torre.piso() - p.y) / dt, d.z)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if _bajando:
		if (_t > 0.15 and j.global_position.y < 0.03) or _t > CAE or j.preso:
			_acaba(j)
		return
	if is_instance_valid(torre):
		_mira(j)
	if j.preso:   # lo han encerrado: la torre se va y el se queda donde este
		_baja(j)
		_acaba(j)
	elif is_instance_valid(torre) and torre.arriba() and (_pide or _t >= DURA):
		_baja(j)


func _baja(j: Jugador) -> void:
	_bajando = true
	_t = 0.0
	_vy = SALTA
	recarga = ESPERA
	j.encaja = 1.0
	_quita_guia()
	j.postura(false)
	j.gesto("salto")
	if is_instance_valid(torre):
		torre.embiste(_d)
	torre = null


func _acaba(j: Jugador) -> void:
	activa = false
	j.apunta = NAN
	j.encaja = 1.0
	j.deja_gesto("salto")
	Efectos.humo(j.get_parent(), j.global_position + Vector3.UP * 0.05, Color(0.86, 0.80, 0.70), 5, 0.16, 2.0, 0.4, 0.3)


func deja() -> void:
	if not activa or not is_instance_valid(_j):
		return
	if is_instance_valid(torre):
		torre.quita()
	torre = null
	_quita_guia()
	_j.postura(false)
	_acaba(_j)


func paso() -> float:
	return 0.0


func muestra(padre: Node3D) -> void:
	padre.add_child(GambitoPieza.crea("torre", 0.0, true))


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	GambitoTalla.dibuja(lienzo, "torre", c + Vector2(0.0, r * 0.02), r * 1.02, col, GambitoMano.calado(activa))
	if activa and not _bajando:   # lo que le queda arriba
		lienzo.draw_arc(c, r * 1.42, -PI / 2.0, -PI / 2.0 + TAU * clampf(1.0 - _t / DURA, 0.0, 1.0), 40, col, maxf(4.0, r * 0.14), true)
	return true
