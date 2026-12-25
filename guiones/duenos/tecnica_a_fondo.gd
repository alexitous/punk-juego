class_name TecnicaAFondo
extends Tecnica
## La estocada larga de la comandante: sale disparada por el carril que ha marcado mientras lo cantaba, siempre derecha, y se lleva por delante a quien siga en el.

const METROS := 9.0
const RAPIDEZ := 27.0          ## m/s
const SALTA := 0.22            ## segundos desde que empieza hasta que sale
const ACABA := 0.55            ## y lo que tarda en erguirse despues
const ANCHO := 1.25            ## metros a los que da
const DANO := 15.0
const EMPUJE := 8.0
const PODER := 4
const RECARGA := 3.4

var _t := 0.0
var _ido := 0.0
var _hacia := Vector3.BACK
var _dados: Array[Luchador] = []
var _ficha: Choque.Ataque


func _init() -> void:
	super("afondo", "A fondo")
	rama = Autoria.ESPADAS
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var m := quien as Comandante
	activa = true
	_t = 0.0
	_ido = 0.0
	_dados.clear()
	_hacia = m._carril.hacia if m._carril.hacia != Vector3.ZERO else m.global_basis.z
	m.apunta = atan2(_hacia.x, _hacia.z)
	m.gesto("carga")
	_ficha = Choque.suelto(m, "afondo", PODER, _choca.bind(m), Choque.GOLPE)
	TecnicaSable.estela(m, TecnicaCarga.TOMA, self)


## Otro ataque puede mas: se queda clavada donde esta
func _choca(punto: Vector3, _por: Choque.Ataque, m: Comandante) -> void:
	_ido = METROS
	Choque.recula(m, punto)


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Comandante)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var m := quien as Comandante
	_t += dt
	if _t >= SALTA and _ido < METROS:
		if _ido == 0.0:
			Efectos.humo(m.get_parent(), m.global_position + Vector3.UP * 0.12, Color(0.86, 0.82, 0.76), 8, 0.20, 1.8, 0.5, 0.5)
		_ido += RAPIDEZ * dt
		_ficha.arco(m.global_position, _hacia, ANCHO, -1.0)
		if _ficha.ahora():
			_barre(m)
		if m.is_on_wall() and _ido > 1.0:
			_ido = METROS
	if _t >= SALTA + METROS / RAPIDEZ + ACABA:
		_acaba(m)


func _barre(m: Comandante) -> void:
	for e: Luchador in PliegoPapel.rivales(m):
		if e in _dados or e.intocable or absf(e.global_position.y - m.global_position.y) > 1.6:
			continue
		var d := e.global_position - m.global_position
		if Vector2(d.x, d.z).length() < ANCHO + e.radio and Barrera.detiene(m.get_tree(), m.pecho(), e.pecho(), 0.0, m, 1.0, _ficha) == null:
			_dados.append(e)
			Autoria.pon(m, rama, id)
			e.recibe(DANO, _hacia + m.global_basis.x * 0.4, EMPUJE)
			Autoria.quita()
			Efectos.chispas(m.get_parent(), e.pecho(), Vector3.UP, Color(1.0, 0.93, 0.72), 12)


func _acaba(m: Comandante) -> void:
	activa = false
	recarga = RECARGA
	if _ficha != null:
		_ficha.vivo = false
	m.apunta = NAN
	m.deja_gesto("carga")
	m._carril.quita()


func deja() -> void:
	if activa and _ficha != null:
		_ficha.vivo = false
	activa = false


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0) + (_hacia * RAPIDEZ if _t >= SALTA and _ido < METROS else Vector3.ZERO)


func icono(l: CanvasItem, p: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, ["embestida"], p, r, col)
