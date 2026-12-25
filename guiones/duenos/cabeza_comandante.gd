class_name CabezaComandante
extends CabezaDueno
## La cabeza de la comandante: canta lo suyo como cualquier dueno, pero los tajos de sable, no: son los de cualquiera, y van en cuanto tiene a alguien encima.

const GUSTA_LA_ONDA := 3.2
const SUYOS: Array[Vector2] = [Vector2(0.9, 1.5), Vector2(0.7, 1.2), Vector2(0.4, 0.8)]
const GUARDIA := 6.0           ## metros a los que levanta el sable


func _sin_cantar(t: Tecnica) -> bool:
	return t is TecnicaSable


func _respiros() -> Array[Vector2]:
	return SUYOS


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if t is TecnicaDeRodillas:
		return GUSTA_LA_ONDA if _dueno.fase >= 2 and t.recarga <= 0.0 else 0.0
	return super(t, p, lejos)


func _piensa(dt: float) -> void:
	super(dt)
	if not quien.puede_actuar() or _cantada != null or quien.repertorio.en_marcha() in quien.repertorio.fruta:
		return
	var d := presa.global_position - quien.global_position if presa != null else Vector3.INF
	quien.postura(Vector2(d.x, d.z).length() < GUARDIA and _usa == null, 0.0, "sable/sable_guardia")


## Se acaba de apartar de un golpe: si lo tiene a mano, un tajo de vuelta
func contesta(a: Luchador) -> void:
	if _cantada != null or a == null or a.bando == quien.bando or not a.en_pie():
		return
	if quien.global_position.distance_to(a.global_position) < 3.2:
		manda(quien.repertorio.fisico[0], a)
		_pausa = 0.28


## Lo siguiente que hace, despues de ese rato
func a_la_onda(tras: float) -> void:
	var a: Luchador = presa if presa != null else humano
	for t in quien.repertorio.fruta:
		if t is TecnicaDeRodillas and not t.activa and a != null:
			manda(t, a)
			_plazo += tras
			_pausa = tras
