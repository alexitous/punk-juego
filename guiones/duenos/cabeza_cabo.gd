class_name CabezaCabo
extends Cabeza
## La cabeza de un cabo: la de cualquier rival con un sable. Con gente en pie se queda detras de ella y no ataca, si no se le echan encima. Mientras da una orden
## (Cabo) se planta y mira a su presa.

const RESUELLO := Vector2(0.8, 1.5)
const RONDA := {"desde": 2.2, "hasta": 5.0}      ## metros a los que da vueltas mientras recobra el aliento...
const DETRAS := {"desde": 6.5, "hasta": 9.5}     ## ...y mientras pelean los suyos
const ENCIMA := 3.6            ## metros a los que se defiende aunque los tenga
const BASTAN := 2              ## los que tiene que haber en pie para que no baje el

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


func detras() -> bool:
	return _cabo.tropa(true).size() >= BASTAN


func _ten_una_idea(lejos: float) -> void:
	super(lejos)
	if _idea == null:
		_plan = Tacticas.BASE.merged(DETRAS if detras() else RONDA, true)


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	return 0.0 if lejos > ENCIMA and detras() else super(t, p, lejos)


func _a_punto(lejos: float) -> bool:
	return _cabo.orden == "" and super(lejos)


func _anda(lejos: float) -> void:
	var casa := _cabo.a_casa()
	if _cabo.orden != "":
		_pon(Vector2.ZERO)
	elif casa != Vector3.ZERO:
		_pon_hacia(casa)
	else:
		super(lejos)
