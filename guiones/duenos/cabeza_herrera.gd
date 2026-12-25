class_name CabezaHerrera
extends CabezaDueno
## La cabeza de la herrera: la de cualquier dueno mientras esta fria. Al rojo solo tiene una idea: el agua.

func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	return 0.0 if t is TecnicaAlAgua else super(t, p, lejos)


## Deja lo que fuera a hacer y va a templarse
func al_agua() -> void:
	if _usa != null or _cantada is TecnicaAlAgua or _idea is TecnicaAlAgua:
		return
	var a: Luchador = presa if presa != null else humano
	if a == null:
		return
	if _cantada != null:
		_se_calla()
	for t in quien.repertorio.fruta:
		if t is TecnicaAlAgua and not t.activa:
			manda(t, a)


## De camino al agua anda ella: el joystick, hacia la pila
func _sigue(dt: float, lejos: float) -> void:
	if not _usa is TecnicaAlAgua:
		super(dt, lejos)
		return
	_t += dt
	if not _usa.activa:
		_acaba()
		return
	_pon_hacia((_usa as TecnicaAlAgua).hacia())


func _acaba() -> void:
	var t := _usa
	super()
	if t != null:
		(_dueno as Herrera).ha_atacado(t)
