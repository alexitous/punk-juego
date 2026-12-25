class_name CabezaAlcaide
extends CabezaDueno
## La cabeza del capitan de la Aldaba: la de cualquier dueno, pero lo suyo es enrocarse, y lo hace en cuanto ha descansado de la ultima vez y tiene una torre en pie.

const GUSTA := 4.0


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaEnroque:
		return GUSTA if t.recarga <= 0.0 and (_dueno as Alcaide).hay_torre() else 0.0
	return super(t, p, lejos)


## Mientras se enroca, los pies los lleva la tecnica
func _sigue(dt: float, lejos: float) -> void:
	if not _usa is TecnicaEnroque:
		super(dt, lejos)
		return
	_t += dt
	_pon(Vector2.ZERO)
	if not _usa.activa:
		_acaba()
