class_name CabezaMinero
extends CabezaDueno
## La cabeza del capitan de la mina: la de cualquier dueno, pero lo suyo es embestir, y lo hace en cuanto ha descansado de la ultima vez y tiene sitio para coger carrerilla.

const GUSTA := 4.0
const CARRERILLA := 3.0        ## metros a su presa: de mas cerca no le renta


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaTopetazo:
		return GUSTA if t.recarga <= 0.0 and lejos > CARRERILLA else 0.0
	return super(t, p, lejos)


## Mientras embiste, los pies los lleva la tecnica
func _sigue(dt: float, lejos: float) -> void:
	if not _usa is TecnicaTopetazo:
		super(dt, lejos)
		return
	_t += dt
	_pon(Vector2.ZERO)
	if not _usa.activa:
		_acaba()
