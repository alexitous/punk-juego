class_name CabezaSereno
extends CabezaDueno
## La cabeza del sereno: la de cualquier dueno, y la ronda en cuanto la tiene lista, que es lo suyo.

const GUSTA := 2.2


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaRonda:
		return GUSTA if t.recarga <= 0.0 else 0.0
	return super(t, p, lejos)


## Lo siguiente que hace, despues de ese rato
func a_la_ronda(tras: float) -> void:
	var a: Luchador = presa if presa != null else humano
	for t in quien.repertorio.fruta:
		if t is TecnicaRonda and not t.activa and a != null:
			manda(t, a)
			_plazo += tras
			_pausa = tras
