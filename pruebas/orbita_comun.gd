extends "res://pruebas/base_prueba.gd"
## Lo que comparten las pruebas de la fruta Orbita.


## Deja al jugador solo, mirando hacia -Z, con la fruta puesta
func _prepara() -> void:
	var j: Jugador = juego.jugador
	await _come("orbita")
	_aparta()
	# si el primero de la lista duerme, el juego los despierta a todos: este se queda lejos, despierto y parado
	_enemigo(Enemigo.Tipo.PEGADOR, Vector3(0, 0, 90)).tempo = 0.0
	j.rumbo = PI
	juego.camara.guinada = 0.0
	await _espera(40)


## Quita a todos los munecos
func _aparta() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()


func _hay(clase: Variant) -> int:
	return juego.get_children().filter(func(n: Node) -> bool: return is_instance_of(n, clase) and not n.is_queued_for_deletion()).size()


func _lunas() -> LunasOrbita:
	for n in juego.jugador.get_children():
		if n is LunasOrbita and not n.is_queued_for_deletion():
			return n
	return null


func _pulsa(i: int, cuadros := 3) -> void:
	_toca(1, juego.botonera.centro(i), true)
	await _espera(cuadros)
	_toca(1, juego.botonera.centro(i), false)


func _camara(guinada: float, cabeceo: float, distancia := 3.6) -> void:
	juego.camara.guinada = guinada
	juego.camara.cabeceo = cabeceo
	juego.camara.distancia = distancia


## Enemigo que no hace nada, pero al que si mueven los golpes
func _saco(donde: Vector3) -> Enemigo:
	return _enemigo(Enemigo.Tipo.PEGADOR, donde, false)


## Pared de vidrio de `de`, atravesada a esa altura de Z
func _muro(z: float, de: Luchador, x := 0.0) -> Domo:
	var d := Domo.new()
	d.duenno = de
	juego.add_child(d)
	return d


func _libre() -> bool:
	var j: Jugador = juego.jugador
	return is_nan(j.apunta) and j._postura_meta == 0.0 and j._aire_meta == 0.0 and j.camara.aleja == 0.0 and j.repertorio.en_marcha() == null
