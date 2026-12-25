class_name CabezaCrupier
extends CabezaDueno
## La cabeza del crupier: la de cualquier dueno, pero el envite lo hace en cuanto lo tiene listo, que es lo suyo. Mientras el dado baila sigue peleando: hay que elegir.

const GUSTA := 4.0


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaEnvite:
		return GUSTA if t.recarga <= 0.0 else 0.0
	return super(t, p, lejos) * (CORRIENTE if t.id == "naipes" else 1.0)


## El dado lo suelta y ya: no hay a quien seguir
func _sigue(dt: float, lejos: float) -> void:
	if not _usa is TecnicaEnvite:
		super(dt, lejos)
		return
	_t += dt
	_pon(Vector2.ZERO)
	if not _usa.activa:
		_acaba()
