class_name Seleccion
extends Node3D
## Enemigo seleccionado. Se elige tocandolo; sin eleccion, vale el que quede mas centrado delante de la camara.

var quien: Luchador
var elegido: Luchador


## `p`: punto de la pantalla (en unidades de la interfaz) de un toque corto
func toca(_p: Vector2) -> void:
	pass


## El enemigo sobre el que caeria ahora una habilidad, o null
func objetivo(_alcance := 16.0) -> Luchador:
	return null
