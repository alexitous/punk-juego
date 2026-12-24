class_name SeleccionBot
extends Seleccion
## Lo que un bot tiene elegido. Sin marca en el suelo ni toques: lo elige su cabeza.


func _ready() -> void:
	_flecha.free()
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	set_process_unhandled_key_input(false)


func objetivo(alcance := ALCANCE) -> Luchador:
	return elegido if elegido != null and elegido.en_pie() and _lejos(elegido) <= alcance else null
