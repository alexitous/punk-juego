class_name MoldeApunta
extends Tecnica
## Habilidad que se apunta manteniendo pulsado, con su aro en el suelo, y sale al soltar (`_lanza`). Un toque corto va derecho al rival.

const TOQUE := 0.22

var radio := 2.4               ## del aro
var alcance := 12.0
var color := Color(0.9, 0.6, 0.3)
var postura := "apunta"
var aleja := 2.2
var gesto := "tira"
var libre := 0.45              ## segundos tras soltar en que ya puede hacer otra cosa
var adelanta := 0.35           ## segundos que se adelanta al rival
var t := 0.0
var soltado := false
var _j: Jugador
var _apunte: Apunte
var _meta := Vector3.ZERO


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	soltado = false
	t = 0.0
	_apunte = Apunte.crea(j, radio, color, alcance)
	j.postura(true, aleja, postura)
	_al_apuntar(j)


func _al_apuntar(_j_: Jugador) -> void:
	pass


## Sale hacia ahi
func _lanza(_j_: Jugador, _donde: Vector3) -> void:
	pass


func suelta(quien: Luchador) -> void:
	if not activa or soltado:
		return
	var j := quien as Jugador
	_meta = j.global_position + Comun.frente(j) * 4.0
	if is_instance_valid(_apunte):
		_meta = _apunte.punto()
		_apunte.queue_free()
	_apunte = null
	var e := j.blanco(alcance)
	if e != null and t < TOQUE:
		_meta = Comun.llano(e.global_position)
	if e != null:
		_meta += Comun.llano(e.velocity).limit_length(5.0) * adelanta
	_meta.y = 0.0
	soltado = true
	t = 0.0
	recarga = espera
	j.postura(false)
	if gesto != "":
		j.gesto(gesto)
	_lanza(j, _meta)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	t += dt
	if not soltado and is_instance_valid(_apunte):
		_meta = _apunte.punto()
	var d := _meta - j.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		j.apunta = atan2(d.x, d.z)
	if soltado and t >= libre:
		_acaba(j)


func _acaba(j: Jugador) -> void:
	activa = false
	j.apunta = NAN
	if gesto != "":
		j.deja_gesto(gesto)


func deja() -> void:
	if is_instance_valid(_apunte):
		_apunte.queue_free()
	_apunte = null
	if activa and is_instance_valid(_j):
		_j.postura(false)
		_acaba(_j)
	activa = false


func paso() -> float:
	return 0.2 if soltado else 0.6
