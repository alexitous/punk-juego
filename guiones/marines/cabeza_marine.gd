class_name CabezaMarine
extends Cabeza
## La cabeza de un marine raso: la de cualquier rival, con lo que cambia segun el arma que lleve. El del fusil guarda la distancia y no le quita ojo a su
## presa; el del sable da vueltas mientras recobra el aliento.

const GUARDIA := 5.0                   ## metros a los que levanta el sable
const VIGILA := 16.0                   ## metros a los que el del fusil ya no le quita ojo a su presa
const CALMA := 0.62                    ## como de deprisa anda el del fusil mientras no tenga que correr (parte del joystick)
const ENCIMA := 2.6                    ## metros a los que ya piensa en el culatazo
const RESUELLO := Vector2(1.1, 2.5)    ## segundos entre un ataque y el siguiente: mas que un rival con fruta, que ellos vienen de tres en tres
const RONDA := {"desde": 2.0, "hasta": 4.5}     ## metros a los que da vueltas el del sable mientras recobra el aliento

var jefe: Dueno:                       ## el cabo que los manda en una pelea (Cabo). Con el en pie, nadie dispara hasta que lo dice
	get:
		return jefe if is_instance_valid(jefe) and jefe.en_pie() and not jefe.espera else null
var _marine: Marine


func _init(m: Marine) -> void:
	super(m)
	_marine = m
	cede = 0.0
	respiro = RESUELLO


func _con_fusil() -> bool:
	return _marine.arma == Marine.Arma.FUSIL


func _piensa(dt: float) -> void:
	super(dt)
	if not quien.puede_actuar():
		return
	if paz and presa == null:      # va a lo suyo, con el arma guardada
		quien.postura(false)
		return
	var d := presa.global_position - quien.global_position if presa != null else Vector3.ZERO
	d.y = 0.0
	if _con_fusil():
		if _usa == null:   # anda hacia donde haga falta sin darle la espalda
			quien.apunta = atan2(d.x, d.z) if presa != null and _a_la_vista and d.length() < VIGILA else NAN
	else:
		quien.postura(presa != null and d.length() < GUARDIA and _usa == null, 0.0, "sable/sable_guardia")


## Mientras no tenga nada listo, cada uno guarda la distancia que le conviene a su arma
func _ten_una_idea(lejos: float) -> void:
	super(lejos)
	if _idea == null:
		_plan = Tacticas.de("fusil") if _con_fusil() else Tacticas.BASE.merged(RONDA, true)


## Con el fusil no va a buscar el cuerpo a cuerpo; pero si se le echan encima, primero el culatazo
func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	if _con_fusil() and (t is TecnicaCulatazo) != (lejos < ENCIMA and _culatazo_listo()):
		return 0.0
	if t is TecnicaFusil and jefe != null:
		return 0.0
	return super(t, p, lejos)


func _culatazo_listo() -> bool:
	return quien.repertorio.fisico[1].recarga <= 0.0


func _anda(lejos: float) -> void:
	if _con_fusil() and _idea is TecnicaFusil and lejos < ENCIMA and _culatazo_listo():      # iba a disparar y se le han echado encima
		_ten_una_idea(lejos)
	super(lejos)
	if _con_fusil() and lejos < VIGILA:
		_pon(_palanca().limit_length(CALMA))


## En paz lleva el arma guardada; al enfadarse, la saca
func _de_humor(enfadado: bool) -> void:
	_marine.desenvaina(enfadado)
