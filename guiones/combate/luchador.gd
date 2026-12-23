class_name Luchador
extends CharacterBody3D
## Cualquier personaje que pelea: vida, dano recibido y empujones.

const GRUPO := "luchadores"
const GRAVEDAD := 18.0

var vida_maxima := 100.0
var vida := 100.0
var bando := 0                 ## los del mismo bando no se hacen dano
var radio := 0.34
var alto := 1.83
var empuje := Vector3.ZERO     ## velocidad anadida por los golpes; se frena sola
var marcador: Marcador         ## donde se escriben los numeros de dano
var techo := INF               ## altura libre sobre un preso: si no cabe de pie, se agacha
var preso := false:            ## encerrado por una habilidad: ni anda, ni ataca, ni lo mueven
	set(v):
		if v != preso:
			preso = v
			_al_encerrar()


func _enter_tree() -> void:
	add_to_group(GRUPO)


func pecho() -> Vector3:
	return global_position + Vector3.UP * alto * 0.68


func en_pie() -> bool:
	return vida > 0.0


func recibe(cantidad: float, direccion: Vector3, fuerza := 3.0) -> void:
	if not en_pie():
		return
	vida = maxf(0.0, vida - cantidad)
	direccion.y = 0.0
	empuje += direccion.normalized() * fuerza
	if marcador:
		marcador.texto(global_position + Vector3.UP * (alto + 0.15), "-%d" % roundi(cantidad), Color(0.93, 0.27, 0.2))
	_al_recibir(cantidad)


func _al_recibir(_cantidad: float) -> void:
	pass


## Acaba de quedar preso, o de salir
func _al_encerrar() -> void:
	pass


## La barrera lo aparta: `direccion` hacia fuera
func apartado(_barrera: Barrera, _direccion: Vector3, _de_golpe: bool) -> void:
	pass


func _frena_empuje(dt: float) -> void:
	empuje = empuje.move_toward(Vector3.ZERO, 16.0 * dt)
