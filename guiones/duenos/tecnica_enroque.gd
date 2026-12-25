class_name TecnicaEnroque
extends Tecnica
## Lo suyo del capitan de la Aldaba: cambia de sitio con una de sus torres (Torreon). Se enciende aquella en la que va a salir, y en el suelo se pinta donde caera ella, que es donde esta
## el. Quien lo espere junto a la encendida lo pilla mareado, y se queda vendido. Si nadie lo espera, las torres que ha cambiado embisten, una detras de otra. En la segunda fase cambia dos
## veces seguidas; en la tercera, tres, y con una torre mas.

enum Fase { MARCA, BAJA, SUBE, MIRA, MANDA, ACABA }

const VECES: Array[int] = [1, 2, 3]                   ## cambios seguidos, en cada fase
const CADA: Array[float] = [7.0, 7.5, 7.5]            ## segundos hasta la vez siguiente
const MARCA: Array[float] = [0.80, 0.80, 0.80]        ## los que sigue encendida la primera despues de cantarlo: es el rato para llegar
const OTRA: Array[float] = [1.55, 1.45, 1.30]         ## los que se enciende cada una de las demas
const BAJA := 0.24
const SUBE := 0.26
const MIRA := 0.35             ## los que tarda en ver que no hay nadie
const MANDA := 0.60            ## los que se ve por donde va a embestir cada torre...
const SE_FIJA := 0.22          ## ...y los ultimos, en que ya no sigue a nadie
const ACABA := 0.45
const PILLA := 2.9             ## metros a los que hay que esperarlo
const CORRE := 4.2             ## m/s de quien menos corre: la que se enciende tiene que estarle a mano
const APARTE := 3.4            ## metros a los que tiene que estar la torre: con la de al lado no se notaria
const DANO := 15.0             ## de la torre que cae
const RADIO := 2.1
const EMPUJE := 8.0
const OTRA_VEZ := ["", "¡Y otro!", "¡Y otro más!"]

var fase := Fase.MARCA
var van := 0                   ## cambios de esta vez
var torre: Torreon             ## la encendida
var sale_en := Vector3.INF     ## donde va a salir, desde que se enciende hasta que ha salido

var _de: Alcaide
var _t := 0.0
var _dura := 0.0
var _desde := Vector3.ZERO     ## donde estaba el: ahi cae ella
var _hacia := Vector3.BACK
var _cambiadas: Array[Torreon] = []
var _peligro: GambitoCasillas
var _guia: GambitoCasillas


func _init() -> void:
	super("enroque", "Enroque")


func _va_por() -> int:
	return mini(_de.fase, VECES.size() - 1)


func _a(f: Fase, dura := 0.0) -> void:
	fase = f
	_t = 0.0
	_dura = dura


## Esta a la vista donde va a salir
func marcando() -> bool:
	return torre != null and torre.llama


# ---------------------------------------------------------------- elegir la torre

## Enciende en la que va a salir y pinta el suelo donde caera. dura: segundos hasta que cambie
func marca(quien: Alcaide, dura: float) -> void:
	_de = quien
	_apaga()
	torre = _escoge(dura)
	if torre == null:
		return
	torre.llama = true
	sale_en = torre.global_position
	_peligro = GambitoCasillas.crea(_de.get_parent(), [[GambitoMano.llano(_de.global_position), RADIO * 1.8, _de.rumbo, GambitoCasillas.GRANATE, 0.0, 999.0]])


## Una cualquiera de las que tiene a mano quien juega o, si no llega a ninguna, la mas cercana
func _escoge(dura: float) -> Torreon:
	var hay: Array[Torreon] = []
	for q in _de.torres:
		if q.en_pie() and not q in _cambiadas:
			hay.append(q)
	var lejos := hay.filter(func(q: Torreon) -> bool: return GambitoMano.llano(q.global_position - _de.global_position).length() > APARTE)
	if not lejos.is_empty():
		hay.assign(lejos)
	if hay.is_empty():
		return null
	if _de.presa == null:
		return hay.pick_random()
	var a := func(q: Torreon) -> float: return GambitoMano.llano(q.global_position - _de.presa.global_position).length()
	var llega := hay.filter(func(q: Torreon) -> bool: return a.call(q) < CORRE * dura + PILLA)
	if not llega.is_empty():
		return llega.pick_random()
	hay.sort_custom(func(x: Torreon, y: Torreon) -> bool: return a.call(x) < a.call(y))
	return hay[0]


func _apaga() -> void:
	if torre != null:
		torre.llama = false
	torre = null
	sale_en = Vector3.INF
	if is_instance_valid(_peligro):
		_peligro.recoge()
	_peligro = null
	_quita_guia()


func _quita_guia() -> void:
	if is_instance_valid(_guia):
		_guia.queue_free()
	_guia = null


# ---------------------------------------------------------------- enrocarse

func pulsa(quien: Luchador) -> void:
	_de = quien as Alcaide
	activa = true
	van = 0
	_cambiadas.clear()
	if not marcando():
		marca(_de, MARCA[_va_por()])
	_de.levanta(true)
	_a(Fase.MARCA, MARCA[_va_por()])


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		deja()


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	match fase:
		Fase.MARCA:
			if torre == null:
				deja()
			elif _t >= _dura:
				_cambia()
		Fase.BAJA:
			if _t >= BAJA:
				_sale()
		Fase.SUBE:
			if _t >= SUBE:
				_de.intocable = false
				_a(Fase.MIRA)
		Fase.MIRA:
			if _esperaba():
				_de.lo_pillan()
			elif _t >= MIRA:
				sale_en = Vector3.INF
				_otro_o_mandan()
		Fase.MANDA:
			_apunta()
		Fase.ACABA:
			if _t >= ACABA:
				deja()


func _cambia() -> void:
	van += 1
	_desde = GambitoMano.llano(_de.global_position)
	_de.intocable = true
	_de.se_hunde(true)
	torre.se_hunde()
	Sonido.toca("gambito_tablero", _de.global_position)
	_a(Fase.BAJA)


## El, donde estaba la torre; ella, encima de donde estaba el
func _sale() -> void:
	var ahi := torre.global_position
	torre.cae_en(_desde, _aplasta)
	_cambiadas.append(torre)
	torre = null
	if is_instance_valid(_peligro):
		_peligro.recoge(0.3)
	_peligro = null
	_de.aparece(ahi)
	Sonido.toca("gambito_mueve", ahi)
	_a(Fase.SUBE)


func _aplasta() -> void:
	GambitoCasillas.onda(_de.get_parent(), _desde, RADIO, _de.rumbo)
	var arriba := _desde + Vector3.UP * 4.0
	for e in GambitoMano.rivales(_de):
		var d := GambitoMano.llano(e.global_position - _desde)
		if e.intocable or d.length() > RADIO + e.radio or e.global_position.y > 2.0 or Barrera.detiene(_de.get_tree(), arriba, e.pecho(), 0.0, _de, 1.4) != null:
			continue
		_de.aplastados += 1
		Autoria.pon(_de, rama, id)
		e.recibe(DANO, d.normalized() if d.length() > 0.1 else Vector3.BACK, EMPUJE)
		Autoria.quita()
		Efectos.chispas(_de.get_parent(), e.pecho(), Vector3.UP, GambitoPieza.COLOR_GRANATE, 12)


## Quien pelea con el estaba esperandolo ahi
func _esperaba() -> bool:
	var e := _de.presa
	return e != null and e.en_pie() and GambitoMano.llano(e.global_position - _de.global_position).length() < PILLA


func _otro_o_mandan() -> void:
	if van < VECES[_va_por()] and _de.presa != null and _de.presa.en_pie():
		var dura := OTRA[_va_por()]
		marca(_de, dura)
		if torre != null:
			_de.canta.emit(OTRA_VEZ[mini(van, OTRA_VEZ.size() - 1)], _de.tinte(self), dura)
			_a(Fase.MARCA, dura)
			return
	_manda()


# ---------------------------------------------------------------- las torres embisten

func _manda() -> void:
	_quita_guia()
	while not _cambiadas.is_empty() and not _cambiadas[0].en_pie():
		_cambiadas.pop_front()
	if _cambiadas.is_empty() or _de.presa == null or not _de.presa.en_pie():
		_de.levanta(false)
		_a(Fase.ACABA)
		return
	_guia = GambitoCasillas.guia(_de.get_parent(), 6)
	_a(Fase.MANDA)


func _apunta() -> void:
	var q := _cambiadas[0]
	if _de.presa == null or not q.en_pie():
		_manda()
		return
	if _t < MANDA - SE_FIJA:
		var d := GambitoMano.llano(_de.presa.global_position - q.global_position)
		if d.length() > 0.1:
			_hacia = d.normalized()
		_de.apunta = atan2(_de.presa.global_position.x - _de.global_position.x, _de.presa.global_position.z - _de.global_position.z)
	var fila := []
	for i in 6:
		fila.append([q.global_position + _hacia * GambitoTorre.CASILLA * i, GambitoTorre.CASILLA, atan2(_hacia.x, _hacia.z)])
	_guia.recoloca(fila)
	if _t >= MANDA:
		_cambiadas.pop_front()
		_de.gesto("tira")
		q.embiste(_de, _hacia)
		_manda()


# ---------------------------------------------------------------- acabar

func deja() -> void:
	var medio := torre
	_apaga()
	if medio != null:
		medio.a_su_esquina()
	for q in _cambiadas:
		q.a_su_esquina()
	_cambiadas.clear()
	if not activa:
		return
	activa = false
	recarga = CADA[_va_por()]
	_de.apunta = NAN
	_de.intocable = false
	_de.se_hunde(false)
	_de.levanta(false)


func paso() -> float:
	return 0.0


func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return Vector3(0.0, v.y, 0.0)
