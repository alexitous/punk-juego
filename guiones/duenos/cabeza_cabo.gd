class_name CabezaCabo
extends Cabeza
## La cabeza de un cabo: la de cualquier rival con un sable. Mientras da una orden (Cabo) se planta, mira a su presa y no ataca.

const RESUELLO := Vector2(0.8, 1.5)
const RONDA := {"desde": 2.2, "hasta": 5.0}      ## metros a los que da vueltas mientras recobra el aliento

var _cabo: Cabo


func _init(c: Cabo) -> void:
	super(c)
	_cabo = c
	cede = 0.0
	respiro = RESUELLO


func _piensa(dt: float) -> void:
	super(dt)
	if not quien.puede_actuar() or _cabo.orden != "":
		return
	var d := presa.global_position - quien.global_position if presa != null else Vector3.ZERO
	quien.postura(presa != null and Vector2(d.x, d.z).length() < CabezaMarine.GUARDIA and _usa == null, 0.0, "sable/sable_guardia")


func _ten_una_idea(lejos: float) -> void:
	super(lejos)
	if _idea == null:
		_plan = Tacticas.BASE.merged(RONDA, true)


func _a_punto(lejos: float) -> bool:
	return _cabo.orden == "" and super(lejos)


func _anda(lejos: float) -> void:
	if _cabo.orden != "":
		_pon(Vector2.ZERO)
	else:
		super(lejos)
