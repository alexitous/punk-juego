class_name Cuadrilla
extends RefCounted
## Unos cuantos que van juntos por la isla: se paran a charlar en corro, al rato se van a otro sitio y, si le dan a uno, se defienden todos los que anden cerca.
## Nunca empiezan ellos. El que cae no vuelve.

const AYUDA := 18.0                  ## metros a los que acuden a defender a uno de los suyos
const PARAN := Vector2(14.0, 45.0)   ## segundos que se quedan en cada sitio
const CORRO := 1.05                  ## metros del centro del corro a cada uno
const LEJOS := Vector2(9.0, 28.0)    ## metros de un sitio al siguiente
const HUECO := 1.7                   ## lo que tiene que haber libre alrededor
const SANAN := 0.05                  ## parte de la vida que recuperan cada segundo cuando ya se les ha pasado
const GESTOS := ["alza", "apunta", "alza"]

var suyos: Array[Bot] = []
var sitio := Vector3.ZERO

var _t := 0.0
var _gesto := 0.0
var _r: RandomNumberGenerator


func _init(donde: Vector3, r: RandomNumberGenerator) -> void:
	sitio = donde
	_r = r
	_t = r.randf_range(PARAN.x, PARAN.y)
	_gesto = r.randf_range(2.0, 6.0)


## Antes de ponerlo en la escena
func mete(b: Bot) -> void:
	suyos.append(b)
	b.cabeza.paz = true
	b.vuelve = false
	b.golpeado.connect(func(_cuanto: float, _hacia: Vector3) -> void: molesta(b, Autoria.busca(b)))


## Alguien se ha metido con ese
func molesta(a: Bot, quien: Luchador) -> void:
	if quien == null or quien.bando == a.bando:
		return
	for b in suyos:
		if b.en_pie() and (b == a or b.global_position.distance_to(a.global_position) < AYUDA):
			b.cabeza.enfada(quien)


func en_pie() -> Array[Bot]:
	return suyos.filter(func(b: Bot) -> bool: return b.en_pie())


## Donde estaban ya no se puede estar: a otro sitio, en cuanto no haya pelea
func se_muda() -> void:
	_t = 0.0


func enfadados() -> bool:
	return suyos.any(func(b: Bot) -> bool: return b.en_pie() and not b.tranquilo())


## Donde se pone cada uno y hacia donde mira. Uno solo, en medio y mirando a donde le da
func coloca() -> void:
	var l := en_pie()
	var a := _r.randf() * TAU
	for i in l.size():
		var c: Cabeza = l[i].cabeza
		if l.size() == 1:
			c.va_a = sitio
			c.mira_a = sitio + Vector3(sin(a), 0.0, cos(a)) * 6.0
		else:
			var b := a + TAU * i / l.size() + _r.randf_range(-0.25, 0.25)
			c.va_a = sitio + Vector3(sin(b), 0.0, cos(b)) * CORRO
			c.mira_a = sitio


## Un paso cada cierto rato (Poblacion). `quien`: quien juega
func paso(dt: float, donde: Callable, quien: Luchador) -> void:
	for b in suyos:
		if b.en_pie() and b.tranquilo():
			if b.preso or b._aturdido > 0.0:      # hay habilidades que no quitan vida, pero sientan igual
				molesta(b, quien)
			elif b.vida < b.vida_maxima:
				b.vida = minf(b.vida_maxima, b.vida + b.vida_maxima * SANAN * dt)
	if enfadados():
		_t = maxf(_t, 6.0)
		return
	_gesto -= dt
	if _gesto <= 0.0:
		_gesto = _r.randf_range(2.5, 8.0)
		var l := en_pie().filter(func(b: Bot) -> bool: return b.rapidez < 0.1 and not b._dormido)
		if l.size() > 1:
			(l[_r.randi() % l.size()] as Bot).gesto("alza")
	_t -= dt
	if _t <= 0.0:
		_t = _r.randf_range(PARAN.x, PARAN.y)
		var p: Vector3 = donde.call(sitio, LEJOS, HUECO)
		if p.is_finite():
			sitio = p
			coloca()


## Como si no hubiera pasado nada: cada uno en su sitio, entero (Poblacion.calma)
func calma() -> void:
	for b in en_pie():
		b.cabeza.perdona()
		b.vida = b.vida_maxima
		b.empuje = Vector3.ZERO
		if b.cabeza.va_a.is_finite():
			b.global_position = b.cabeza.va_a
			b.reset_physics_interpolation()
