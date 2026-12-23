class_name AzarTecnica
extends Tecnica
## Lo que comparten las cinco habilidades de Azar: volverse hacia donde se lanza, retirar la camara y soltarlo despues pase lo que pase.

var _de: Jugador
var _angulo := NAN
var _mira := 0.0             ## segundos que sigue vuelto
var _aleja := 0.0            ## metros que ha retirado la camara
var _ve := 0.0               ## y segundos que la deja asi


func _vuelve(j: Jugador, d: Vector3, dura := 0.45) -> void:
	_de = j
	_angulo = atan2(d.x, d.z)
	_mira = dura
	j.apunta = _angulo


## Salvo que otra habilidad ya lo tenga vuelto hacia otro sitio
func _deja_de_mirar() -> void:
	_mira = 0.0
	if is_instance_valid(_de) and is_equal_approx(_de.apunta, _angulo):
		_de.apunta = NAN
	_angulo = NAN


func _retira(j: Jugador, metros: float, dura: float) -> void:
	_de = j
	_aleja = metros
	_ve = dura
	j.camara.aleja = metros


func _acerca() -> void:
	_ve = 0.0
	if is_instance_valid(_de) and is_equal_approx(_de.camara.aleja, _aleja):
		_de.camara.aleja = 0.0


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if _mira > 0.0:
		_mira -= dt
		if _mira <= 0.0:
			_deja_de_mirar()
	if _ve > 0.0:
		_ve -= dt
		if _ve <= 0.0:
			_acerca()


func deja() -> void:
	_deja_de_mirar()
	if _ve > 0.0:
		_acerca()
