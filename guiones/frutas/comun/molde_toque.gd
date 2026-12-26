class_name MoldeToque
extends Tecnica
## Habilidad de un toque, o de toques seguidos (`en_serie`): hace el gesto mirando al rival, a los `sale` segundos sale lo que sea (`_sale`) y a los `libre` ya
## puede hacer otra cosa. Suelta la postura si cambia de fruta a medias.

var gesto := "lanza"
var ritmo := 1.0               ## del gesto
var sale := 0.13
var libre := 0.42
var anda := 0.5                ## parte de lo que anda mientras tanto
var alcance := 12.0
var rapidez := 14.0            ## de lo que lanza, para adelantarse al rival
var en_serie := false          ## pulsar antes de que acabe encadena el siguiente
var encadena := 0.6            ## segundos sin tocar tras los que la serie empieza de nuevo
var t := 0.0
var va_por := 0                ## los que lleva seguidos, desde 0
var hacia := Vector3.FORWARD
var _j: Jugador
var _salio := false
var _otro := false
var _pausa := 0.0


func puede() -> bool:
	return lista and recarga <= 0.0 and (en_serie or not activa)


func pulsa(quien: Luchador) -> void:
	if activa:
		_otro = true
	else:
		va_por = va_por + 1 if en_serie and _pausa > 0.0 else 0
		_empieza(quien as Jugador)


func _empieza(j: Jugador) -> void:
	_j = j
	activa = true
	t = 0.0
	_salio = false
	_otro = false
	recarga = espera
	_apunta(j)
	_al_empezar(j)
	if gesto != "":
		j.gesto(gesto, ritmo)


func _apunta(j: Jugador) -> void:
	hacia = Comun.hacia(j, alcance, rapidez)
	j.apunta = atan2(hacia.x, hacia.z)


func _al_empezar(_j_: Jugador) -> void:
	pass


## Ahora sale
func _sale(_j_: Jugador) -> void:
	pass


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		_pausa = maxf(0.0, _pausa - dt)
		return
	var j := quien as Jugador
	t += dt
	if not _salio:
		_apunta(j)
		if t >= sale:
			_salio = true
			if not j.preso:
				_sale(j)
	if t >= libre:
		if _otro and en_serie and j.puede_actuar():
			va_por += 1
			_empieza(j)
		else:
			_acaba(j)


func _acaba(j: Jugador) -> void:
	activa = false
	_pausa = encadena
	j.apunta = NAN
	if gesto != "":
		j.deja_gesto(gesto)


func deja() -> void:
	if activa and is_instance_valid(_j):
		_acaba(_j)
	activa = false


func paso() -> float:
	return anda
