extends "res://pruebas/base_prueba.gd"
## Base de las pruebas de la fruta Pendulo: aparta a los enemigos del entrenamiento y pone otros donde hagan falta.


func _corre() -> void:
	pass


## Sin pantalla (godot --headless) se comprueba lo mismo, pero sin capturas
func _foto(nombre: String) -> void:
	if DisplayServer.get_name() != "headless":
		await super(nombre)


## Los dos enemigos del principio no estorban: lejos y parados
func _limpia() -> void:
	for e: Enemigo in juego.enemigos:
		e.despierto = true
		e.tempo = 0.0
		e.global_position = Vector3(300.0, 0.0, 300.0)
		e.reset_physics_interpolation()
	juego.camara.guinada = 0.0
	juego.jugador.rumbo = PI
	await _espera(2)


func _pulsa(i: int, cuadros := 3, dedo := 1) -> void:
	_toca(dedo, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(dedo, juego.botonera.centro(i), false)
	await _espera(1)


## Cuantos nodos de esa clase cuelgan del mundo
func _hay(clase: Variant) -> int:
	return juego.get_children().filter(func(n: Node) -> bool: return is_instance_of(n, clase) and not n.is_queued_for_deletion()).size()


func _camara(guinada: float, cabeceo: float, distancia: float) -> void:
	juego.camara.guinada = guinada
	juego.camara.cabeceo = cabeceo
	juego.camara.distancia = distancia


## Muro de prueba delante del enemigo, puesto por otro
class MuroPrueba extends Barrera:
	var z := -4.0

	func corta(a: Vector3, b: Vector3, radio_: float) -> Dictionary:
		if (a.z - z - radio_) * (b.z - z - radio_) > 0.0 or a.is_equal_approx(b):
			return {}
		return {"punto": a.lerp(b, clampf((a.z - z - radio_) / (a.z - b.z), 0.0, 1.0)), "normal": Vector3.BACK}


func _muro(z: float, de: Luchador) -> MuroPrueba:
	var m := MuroPrueba.new()
	m.z = z
	m.duenno = de
	juego.add_child(m)
	return m
