class_name Mar
extends Node3D
## El mar abierto entre islas: el agua, el barco, las islas en el horizonte, la carta y sus mandos. Lo pone y lo quita Viaje; mientras esta, no hay ninguna isla cargada.
## Sus metros son los del mundo: x al este y z al sur, con el origen en la isla de la que se sale (CartaDatos).
## PROVISIONAL: espera dos segundos y atraca en el destino. El de verdad lo hace la rama `mar` sin cambiar estas firmas.

signal llega(isla: String)          ## ha atracado ahi. Solo en islas hechas (Islas.hecha)

var jugador: Jugador
var camara: CamaraTercera
var entrada: EntradaTactil          ## el joystick: entrada.vector
var capa: CanvasLayer               ## donde van sus mandos y la carta
var desde := ""                     ## isla de la que ha salido
var destino := ""                   ## isla elegida en la carta; "", por libre

var _t := 0.0


## Sale del muelle de esa isla. hasta: rumbo ya elegido en la carta antes de embarcar
func zarpa(isla: String, hasta := "") -> void:
	desde = isla
	destino = hasta
	_t = 0.0


## Lo quita todo: el jugador, la camara y la pantalla se quedan como estaban en tierra
func acaba() -> void:
	queue_free()


## Lo que leen las pruebas: donde esta el barco, a cuanto va, hacia donde y lo que le falta
func estado() -> Dictionary:
	return {"desde": desde, "destino": destino}


## Una copia quieta de cada cosa con sombreador propio, para compilarlo en la carga
static func muestra(_padre: Node3D) -> void:
	pass


func _physics_process(dt: float) -> void:
	_t += dt
	if _t > 2.0 and Islas.hecha(destino):
		set_physics_process(false)
		llega.emit(destino)
