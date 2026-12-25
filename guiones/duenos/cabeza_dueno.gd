class_name CabezaDueno
extends Cabeza
## La cabeza de un dueno: la de cualquier rival, pero solo usa la fruta y canta cada ataque antes de hacerlo. Una vez cantado lo hace, este donde este su presa:
## apartarse sirve. Si lo aturden mientras lo canta, se queda sin hacerlo.

const AVISA: Array[float] = [0.85, 0.75, 0.60]      ## segundos desde que lo canta hasta que lo hace, en cada fase
const RESPIROS: Array[Vector2] = [Vector2(1.1, 1.7), Vector2(0.8, 1.3), Vector2(0.4, 0.8)]      ## y los que descansa despues: el momento de pegarle
const CORRIENTE := 0.55        ## lo que le apetece el ataque de siempre, la primera de su fruta: que se vean las demas

var _dueno: Dueno
var _cantada: Tecnica          ## la que ha dicho y aun no ha hecho
var _aviso := 0.0


func _init(d: Dueno) -> void:
	super(d)
	_dueno = d
	cede = 0.0


func _fase(de: Array) -> Variant:
	return de[mini(_dueno.fase, de.size() - 1)]


func _piensa(dt: float) -> void:
	respiro = _fase(_respiros())
	_aviso -= dt
	if _cantada != null and (not quien.puede_actuar() or _idea != _cantada):
		_se_calla()
	super(dt)


func _respiros() -> Array[Vector2]:
	return RESPIROS


## Lo que hace sin decir nada: los tajos de quien lleva sable, que son los de cualquiera
func _sin_cantar(_t_: Tecnica) -> bool:
	return false


## Deja lo que iba a hacer y descansa ese rato: va a decir otra cosa, y un ataque sin aviso seria trampa
func se_lo_piensa(rato: float) -> void:
	if _cantada != null:
		_se_calla()
	_idea = null
	_pausa = maxf(_pausa, rato)


func _se_calla() -> void:
	_cantada = null
	_dueno.corta_la_frase()


func olvida() -> void:
	super()
	if _cantada != null:
		_se_calla()


## Primero lo canta; cuando ha pasado el aviso, va
func _a_punto(lejos: float) -> bool:
	if _cantada != null:
		return _aviso <= 0.0
	if super(lejos):
		if _sin_cantar(_idea):
			return true
		_cantada = _idea
		_aviso = _fase(AVISA)
		_plazo = _aviso + 1.0      # que no cambie de idea mientras lo dice
		_dueno.anuncia(_idea, _aviso)
	return false


func _empieza(lejos: float) -> void:
	_cantada = null
	super(lejos)


## Mientras lo canta no se mueve de donde esta. Y fuera de su pista, vuelve a ella: que vaya quien juega
func _anda(lejos: float) -> void:
	var casa := _dueno.a_casa()
	if _cantada != null:
		_pon(Vector2.ZERO)
	elif casa != Vector3.ZERO:
		_pon_hacia(casa)
	else:
		super(lejos)


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	var cual := quien.repertorio.fruta.find(t)
	return 0.0 if cual < 0 and not _sin_cantar(t) else super(t, p, lejos) * (CORRIENTE if cual == 0 else 1.0)
