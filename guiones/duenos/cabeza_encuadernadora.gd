class_name CabezaEncuadernadora
extends CabezaDueno
## La cabeza de la encuadernadora: la de cualquier dueno, pero el trile lo hace en cuanto lo tiene listo, porque es lo suyo, y mientras dura no decide nada.

const GUSTA := 2.4             ## lo que le apetece el trile en cuanto puede


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaTrile:
		return GUSTA if t.recarga <= 0.0 else 0.0
	return super(t, p, lejos)


## Dentro de la caja no hay nada que soltar ni a quien seguir
func _sigue(dt: float, lejos: float) -> void:
	if not _usa is TecnicaTrile:
		super(dt, lejos)
		return
	_t += dt
	_pon(Vector2.ZERO)
	if not _usa.activa:
		_acaba()


## Lo siguiente que hace, despues de ese rato
func al_trile(tras: float) -> void:
	var a: Luchador = presa if presa != null else humano
	for t in quien.repertorio.fruta:
		if t is TecnicaTrile and not t.activa and a != null:
			manda(t, a)
			_plazo += tras
			_pausa = tras
