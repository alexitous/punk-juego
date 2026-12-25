class_name TecnicaTopetazo
extends Tecnica
## Lo suyo del capitan de la mina: se cubre de cristal, baja la cabeza y sale disparado por el carril que ha marcado mientras lo cantaba. Da a quien siga en el. Si antes topa con una
## columna (Malaquita) o con su propio menhir se estampa, y ahi se acaba. En la segunda fase son dos seguidas y en la tercera tres: entre una y otra se vuelve y marca otro carril.

enum Fase { COGE, CORRE, RESBALA, MARCA, ACABA }

const VECES: Array[int] = [1, 2, 3]                   ## embestidas seguidas, en cada fase
const RAPIDEZ: Array[float] = [18.0, 20.0, 23.0]      ## m/s
const CADA: Array[float] = [7.0, 7.5, 7.5]            ## segundos hasta la vez siguiente
const MARCA: Array[float] = [0.85, 0.85, 0.75]        ## los que marca el carril de la segunda y de la tercera
const COGE := 0.25             ## y los que tarda en salir la primera, despues de cantarla
const RESBALA := 0.28
const ACABA := 0.50
const METROS := 14.0           ## lo que corre como mucho...
const BORDE := 10.5            ## ...y a cuantos del centro de su pista se para
const ANCHO := 1.05            ## a los que da, sin contar lo que abulte el otro
const CENTRO := 0.25           ## lo que abulta el para estamparse: de refilon no cuenta
const DANO := 17.0
const OTRA_DA := 0.6           ## parte del dano que hacen la segunda y la tercera: quien se queda quieto se las lleva todas
const EMPUJE := 10.0
const PODER := 8
const OTRA := ["", "¡Otra!", "¡Y otra!"]

var fase := Fase.COGE
var van := 0                   ## embestidas de esta vez

var _de: Minero
var _t := 0.0
var _dura := 0.0
var _ido := 0.0
var _hacia := Vector3.BACK
var _dados: Array[Luchador] = []
var _ficha: Choque.Ataque


func _init() -> void:
	super("topetazo", "Topetazo")


func pulsa(quien: Luchador) -> void:
	_de = quien as Minero
	activa = true
	van = 0
	_de.se_acoraza()
	_a(Fase.COGE)
	_dura = COGE


func _a(f: Fase) -> void:
	fase = f
	_t = 0.0


func _va_por() -> int:
	return mini(_de.fase, VECES.size() - 1)


func corriendo() -> bool:
	return activa and fase == Fase.CORRE


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	match fase:
		Fase.COGE, Fase.MARCA:
			var h := _de.carril.hacia
			if h != Vector3.ZERO:
				_de.apunta = atan2(h.x, h.z)
			if _t >= _dura:
				_sale()
		Fase.CORRE:
			_corre(dt)
		Fase.RESBALA:
			if _t >= RESBALA:
				_otra_o_nada()
		Fase.ACABA:
			if _t >= ACABA:
				deja()


func _sale() -> void:
	_hacia = _de.carril.hacia if _de.carril.hacia != Vector3.ZERO else Vector3(sin(_de.rumbo), 0.0, cos(_de.rumbo))
	_de.carril.quita()
	_de.apunta = atan2(_hacia.x, _hacia.z)
	_de.coraza.queda = GeodaCoraza.DURA
	van += 1
	_ido = 0.0
	_dados.clear()
	_a(Fase.CORRE)
	_ficha = Choque.suelto(_de, id, PODER, _choca, Choque.GOLPE)
	Efectos.humo(_de.get_parent(), _de.global_position + Vector3.UP * 0.12, Color(0.80, 0.74, 0.66), 10, 0.26, 2.4, 0.5, 0.6)


func _corre(dt: float) -> void:
	var rapidez := RAPIDEZ[_va_por()]
	var pecho := _de.global_position + Vector3.UP
	var q := _de.topa(pecho, pecho + _hacia * (rapidez * dt + 0.35), _ficha)
	if q != null:
		_ficha.vivo = false
		_de.se_estampa(q, _hacia)
		return
	_ido += rapidez * dt
	_de.rapidez = rapidez      # que las piernas corran lo que corre el
	_de._sentido = _hacia
	_ficha.arco(_de.global_position, _hacia, ANCHO, -1.0)
	if _ficha.ahora():
		_barre()
	if activa and (_ido >= METROS or _de.en_el_borde(_hacia) or _de.is_on_wall() and _ido > 1.0):
		_ficha.vivo = false
		_a(Fase.RESBALA)


## Otro ataque puede mas
func _choca(punto: Vector3, _por: Choque.Ataque) -> void:
	deja()
	Choque.recula(_de, punto)


func _barre() -> void:
	for e: Luchador in PliegoPapel.rivales(_de):
		if e in _dados or e.intocable or absf(e.global_position.y - _de.global_position.y) > 1.6:
			continue
		var d := e.global_position - _de.global_position
		if Vector2(d.x, d.z).length() < ANCHO + e.radio and Barrera.detiene(_de.get_tree(), _de.pecho(), e.pecho(), 0.0, _de, 1.0, _ficha) == null:
			_dados.append(e)
			_de.topetazos += 1
			var lado := _hacia.cross(Vector3.UP)
			Autoria.pon(_de, rama, id)
			e.recibe(DANO * (1.0 if van == 1 else OTRA_DA), _hacia + lado * (0.6 if d.dot(lado) > 0.0 else -0.6), EMPUJE)      # lo aparta de su camino
			Autoria.quita()
			Efectos.chispas(_de.get_parent(), e.pecho(), Vector3.UP, GeodaCristal.COLOR_CLARA, 14)


func _otra_o_nada() -> void:
	_de.rapidez = 0.0
	if van >= VECES[_va_por()] or _de.presa == null or not _de.presa.en_pie():
		_de.se_yergue()
		_a(Fase.ACABA)
		return
	_dura = MARCA[_va_por()]
	_de.canta.emit(OTRA[mini(van, OTRA.size() - 1)], _de.tinte(self), _dura)
	_de.carril.sigue(_de, _de.presa, _dura, METROS)
	_a(Fase.MARCA)


func deja() -> void:
	if _ficha != null:
		_ficha.vivo = false
	if not activa:
		return
	activa = false
	recarga = CADA[_va_por()]
	_de.rapidez = 0.0
	_de.apunta = NAN
	_de.carril.quita()
	_de.se_yergue()
	_de.sin_coraza(false)


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	var va := 0.0
	if fase == Fase.CORRE:
		va = RAPIDEZ[_va_por()]
	elif fase == Fase.RESBALA:
		va = RAPIDEZ[_va_por()] * pow(1.0 - clampf(_t / RESBALA, 0.0, 1.0), 2.0)
	return Vector3(0.0, v.y, 0.0) + _hacia * va
