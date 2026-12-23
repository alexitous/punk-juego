class_name Tecnica
extends RefCounted
## Un ataque o habilidad. La interfaz y el jugador solo conocen esto: da igual si es fisica, de temple o de fruta.

var id := ""
var nombre := ""
var lista := true        ## false: hueco reservado; sale bloqueado en la interfaz
var espera := 0.0        ## segundos de recarga
var recarga := 0.0
var activa := false      ## mientras esta activa no se puede lanzar ninguna otra


func _init(id_ := "", nombre_ := "", lista_ := true) -> void:
	id = id_
	nombre = nombre_
	lista = lista_


func puede() -> bool:
	return lista and not activa and recarga <= 0.0


func pulsa(_quien: Luchador) -> void:
	pass


func suelta(_quien: Luchador) -> void:
	pass


## Se llama en cada paso de fisica, este activa o no
func sigue(_quien: Luchador, dt: float) -> void:
	recarga = maxf(0.0, recarga - dt)


## Multiplica la velocidad del personaje mientras esta activa
func paso() -> float:
	return 1.0
