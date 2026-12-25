class_name CabezaSastra
extends CabezaDueno
## La cabeza de la sastra: la de cualquier dueno, y el hilo largo en cuanto lo tiene listo. Mientras lo recoge no decide nada mas.

const GUSTA := 2.2


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaHebra:
		return GUSTA if t.recarga <= 0.0 else 0.0
	return super(t, p, lejos)


func _sigue(dt: float, lejos: float) -> void:
	if not _usa is TecnicaHebra:
		super(dt, lejos)
		return
	_t += dt
	_pon(Vector2.ZERO)
	if not _usa.activa:
		_acaba()


## Lo siguiente que hace, despues de ese rato
func al_hilo(tras: float) -> void:
	var a: Luchador = presa if presa != null else humano
	for t in quien.repertorio.fruta:
		if t is TecnicaHebra and not t.activa and a != null:
			manda(t, a)
			_plazo += tras
			_pausa = tras
