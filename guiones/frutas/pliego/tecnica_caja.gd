class_name TecnicaCaja
extends Tecnica
## Caja: mientras se mantiene, le cae encima una caja de carton y anda debajo, despacio y sin que los rivales lo vean.
## Si le dan un golpe, el carton se lleva la mitad, se aplasta y se acaba.

const MAXIMO := 8.0            ## segundos debajo
const PASO := 0.42
const RECARGA := Vector2(1.5, 5.0)      ## segun lo que la haya usado
const RECARGA_ROTA := 6.0
const AMORTIGUA := 0.5         ## parte del golpe que le llega a el
const ALEJA := 1.4             ## metros que se retira la camara, para que se vea caer

var caja: PliegoCaja
var _t := 0.0
var _soltado := false
var _puesto := false           ## hay estados suyos en el personaje
var _j: Jugador


func _init() -> void:
	super("caja", "Caja")


func pulsa(quien: Luchador) -> void:
	_j = quien as Jugador
	activa = true
	_t = 0.0
	_soltado = false
	caja = PliegoCaja.pon(_j)
	_j.en_aire(true, "agacha")
	_j.camara.aleja = ALEJA


func suelta(_quien: Luchador) -> void:
	_soltado = true


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if not _puesto and _t >= PliegoCaja.PLIEGA + PliegoCaja.CAE:
		_tapa()
	if _puesto and (_soltado or _t >= MAXIMO + PliegoCaja.PLIEGA + PliegoCaja.CAE):
		_acaba(false)


func _tapa() -> void:
	_puesto = true
	_j.oculto = true
	_j.encaja *= AMORTIGUA
	_j.esconde(true)
	_j.golpeado.connect(_al_golpe)
	_j.camara.sacude(0.022, 0.2)
	Efectos.chispas(_j.get_parent(), _j.global_position + Vector3.UP * 0.12, Vector3.UP, PliegoPapel.ESTRAZA, 10)


func _al_golpe(cantidad: float, _direccion: Vector3) -> void:
	if activa and cantidad > 0.0:
		_acaba(true)


func _acaba(rota: bool) -> void:
	espera = RECARGA_ROTA if rota else lerpf(RECARGA.x, RECARGA.y, clampf(_t / MAXIMO, 0.0, 1.0))
	recarga = espera
	if is_instance_valid(caja):
		if rota:
			caja.aplasta()
		else:
			caja.abre()
	if rota:
		_j.camara.sacude(0.04, 0.25)
	_limpia()


func _limpia() -> void:
	activa = false
	caja = null
	if not is_instance_valid(_j):
		return
	_j.en_aire(false)
	_j.camara.aleja = 0.0
	if _puesto:
		_puesto = false
		_j.oculto = false
		_j.encaja /= AMORTIGUA
		_j.esconde(false)
		if _j.golpeado.is_connected(_al_golpe):
			_j.golpeado.disconnect(_al_golpe)


func deja() -> void:
	if activa or _puesto:
		if is_instance_valid(caja):
			caja.abre()
		_limpia()


func paso() -> float:
	return PASO if _puesto else 0.0


func muestra(padre: Node3D) -> void:
	PliegoCaja.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# caja con las solapas abiertas y dos ojos en la ranura
	var fondo := Color(0.55, 0.17, 0.12) if col.v > 0.5 else Color(0.97, 0.92, 0.78)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.78, -0.40) * r, c + Vector2(0.78, -0.40) * r, c + Vector2(0.70, 0.86) * r, c + Vector2(-0.70, 0.86) * r]), col)
	for s: float in [-1.0, 1.0]:
		l.draw_colored_polygon(PackedVector2Array([c + Vector2(0.78 * s, -0.48) * r, c + Vector2(0.06 * s, -0.48) * r, c + Vector2(0.26 * s, -0.84) * r, c + Vector2(1.04 * s, -0.84) * r]), Color(col, col.a * 0.72))
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.50, -0.12) * r, c + Vector2(0.50, -0.12) * r, c + Vector2(0.50, 0.30) * r, c + Vector2(-0.50, 0.30) * r]), Color(fondo, col.a))
	for s: float in [-1.0, 1.0]:
		l.draw_circle(c + Vector2(0.21 * s, 0.09) * r, r * 0.145, col)
		l.draw_circle(c + Vector2(0.18 * s, 0.11) * r, r * 0.065, Color(fondo, col.a))
	return true
